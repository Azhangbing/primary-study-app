import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../../widgets/vertical_calc_box.dart';
import '../practice/practice_session_page.dart';

class _LessonStep {
  const _LessonStep.block({
    required this.label,
    required this.title,
    required this.foxSay,
    required this.subject,
    required this.block,
    this.summary = '',
  }) : question = null;

  const _LessonStep.quiz({
    required this.label,
    required this.title,
    required this.foxSay,
    required this.subject,
    required this.question,
  })  : block = null,
        summary = '';

  final String label;
  final String title;
  final String foxSay;
  final String subject;
  final String summary;
  final Map<String, dynamic>? block;
  final QuestionItem? question;

  bool get isQuiz => question != null;
}

class LessonDetailPage extends StatefulWidget {
  const LessonDetailPage({
    super.key,
    required this.node,
  });

  final CurriculumNode node;

  @override
  State<LessonDetailPage> createState() => _LessonDetailPageState();
}

class _LessonDetailPageState extends State<LessonDetailPage> {
  List<KnowledgePoint> _kps = const [];
  List<QuestionItem> _lessonQuestions = const [];
  List<_LessonStep> _steps = const [];
  final List<PracticeAttempt> _quizAttempts = [];

  int _stepIndex = 0;
  bool _fullNoteMode = false;
  bool _completed = false;
  bool _loading = true;
  String _pickedOption = '';
  bool _quizChecked = false;
  bool _quizCorrect = false;
  int _streakAfter = 0;
  final DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.node.nodeType == 'lesson') {
      await LocalDb.instance.markLessonViewed(
        nodeId: widget.node.id,
        subject: widget.node.subject,
      );
    }
    final kps = widget.node.nodeType == 'unit'
        ? await LocalDb.instance.getKnowledgePointsByUnit(widget.node.id)
        : await LocalDb.instance.getKnowledgePointsByNode(widget.node.id);
    final qs = await LocalDb.instance.getQuestionsSmart(
      grade: widget.node.grade,
      semester: widget.node.semester,
      subject: widget.node.subject,
      unitOrNodeId: widget.node.id,
      curatedFirst: true,
    );

    final steps = <_LessonStep>[];
    for (final kp in kps) {
      for (var i = 0; i < kp.blocks.length; i++) {
        final b = kp.blocks[i];
        final type = '${b['type'] ?? ''}';
        String foxTip;
        switch (type) {
          case 'concept':
            foxTip = '跟着我理清核心概念，考试遇到就能一眼看懂！';
            break;
          case 'tip':
            foxTip = '把这条技巧记牢，做题又快又准！';
            break;
          case 'pitfall':
            foxTip = '这里是最容易丢分的地方，千万要看仔细！';
            break;
          case 'vocab':
            foxTip = '点一点右边的喇叭，听标准读音记词义！';
            break;
          case 'poem':
            foxTip = '大声读两遍，体会诗句的画面和情感！';
            break;
          case 'example':
            foxTip = '跟着步骤拆解例题，试着自己先想答案！';
            break;
          default:
            foxTip = '认真看图解，把知识点记住！';
        }
        steps.add(
          _LessonStep.block(
            label: '知识点 ${steps.length + 1}',
            title: kp.title,
            summary: i == 0 ? kp.summary : '',
            foxSay: foxTip,
            subject: kp.subject,
            block: b,
          ),
        );
      }
    }

    // 结尾附加 1 道精选题做随堂检测（优先单选/判断）
    final quickChoices = qs
        .where((q) => q.qType == 'single_choice' || q.qType == 'true_false')
        .toList();
    if (quickChoices.isNotEmpty) {
      final pick = quickChoices.first;
      steps.add(
        _LessonStep.quiz(
          label: '随堂检测 · 精选题',
          title: '巩固本课核心考点',
          foxSay: '来试试这道精选题，答对就能点亮本课星星！',
          subject: widget.node.subject,
          question: pick,
        ),
      );
    }

    if (mounted) {
      setState(() {
        _kps = kps;
        _lessonQuestions = qs;
        _steps = steps;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _completeLesson() async {
    if (widget.node.nodeType == 'lesson') {
      await LocalDb.instance.markLessonCompleted(
        nodeId: widget.node.id,
        subject: widget.node.subject,
        stars: 2,
      );
    }
    if (_quizAttempts.isNotEmpty) {
      final okCount = _quizAttempts.where((a) => a.isCorrect).length;
      final session = PracticeSession(
        id: 'lesson_${DateTime.now().microsecondsSinceEpoch}',
        mode: 'lesson_check',
        grade: widget.node.grade,
        semester: widget.node.semester,
        subject: widget.node.subject,
        title: '${widget.node.title} · 随堂检测',
        totalCount: _quizAttempts.length,
        correctCount: okCount,
        durationSec: DateTime.now().difference(_startedAt).inSeconds,
        startedAt: _startedAt,
        finishedAt: DateTime.now(),
      );
      await LocalDb.instance.savePracticeResult(
        session: session,
        attempts: _quizAttempts,
      );
    }
    final reward = await RewardService.instance.recordLearningAction(
      starsEarned: 2,
    );
    if (mounted) {
      setState(() {
        _completed = true;
        _streakAfter = reward.streak;
      });
    }
  }

  void _pickQuizAnswer(QuestionItem q, String choice) {
    final ok = q.checkAnswer(choice);
    setState(() {
      _pickedOption = choice;
      _quizChecked = true;
      _quizCorrect = ok;
    });
    // 只记录第一次答错或首次作答，确保错题能进入错题本
    if (_quizAttempts.every((a) => a.questionId != q.id || a.isCorrect != ok)) {
      if (!_quizAttempts.any((a) => a.questionId == q.id)) {
        _quizAttempts.add(
          PracticeAttempt(
            id: 'att_${DateTime.now().microsecondsSinceEpoch}',
            sessionId: 'lesson_${_startedAt.microsecondsSinceEpoch}',
            questionId: q.id,
            subject: q.subject,
            grade: q.grade,
            userAnswer: choice,
            isCorrect: ok,
            selfGraded: false,
            snapshot: q,
            answeredAt: DateTime.now(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(widget.node.subject);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.node.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_kps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.node.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FoxMascot(mood: FoxMood.idle, size: 72),
                const SizedBox(height: 12),
                const Text(
                  '本课精讲正在补充中',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (_lessonQuestions.isNotEmpty)
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PracticeSessionPage(
                            title: '${widget.node.title} · 同步练习',
                            mode: 'lesson',
                            grade: widget.node.grade,
                            semester: widget.node.semester,
                            subject: widget.node.subject,
                            questions: _lessonQuestions,
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(backgroundColor: style.primary),
                    child: Text('先练本课 ${_lessonQuestions.length} 题'),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (_completed) {
      return _buildCompletionScreen(style);
    }

    if (_fullNoteMode || _steps.isEmpty) {
      return _buildFullNoteScreen(style);
    }

    return _buildStepPlayerScreen(style);
  }

  Widget _buildCompletionScreen(SubjectStyle style) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 124,
                height: 124,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFE7D5AB), Color(0xFFCFA54C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(
                  child: FoxMascot(mood: FoxMood.happy, size: 92),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '太棒了！本课学习完成',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: style.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.node.title} · 已记录掌握进度',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppColors.paperCard(
                        color: AppColors.goldSoft,
                        border: Border.all(color: AppColors.goldBorder),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            '获得奖励',
                            style: TextStyle(fontSize: 12, color: AppColors.warn),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '+2 星',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.warn,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppColors.paperCard(
                        color: AppColors.streakSoft,
                        border: Border.all(color: AppColors.streakBorder),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            '连续学习',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.streak,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_streakAfter 天',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.streak,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '返回课程目录',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '去刷本课对应专项',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepPlayerScreen(SubjectStyle style) {
    final step = _steps[_stepIndex];
    final pct = (_stepIndex + 1) / _steps.length;
    final isQuiz = step.isQuiz;
    final FoxMood mood = isQuiz && _quizChecked
        ? (_quizCorrect ? FoxMood.happy : FoxMood.encourage)
        : FoxMood.idle;
    final String bubbleText = isQuiz && _quizChecked
        ? (_quizCorrect
            ? '回答正确！思路很清晰，继续保持～'
            : '没关系，看看下面的解析提示再试一次！')
        : step.foxSay;
    final Color bubbleBg = isQuiz && _quizChecked
        ? (_quizCorrect ? AppColors.sageSoft : AppColors.badSoft)
        : AppColors.goldSoft;
    final Color bubbleBorder = isQuiz && _quizChecked
        ? (_quizCorrect ? AppColors.sageBorder : AppColors.badBorder)
        : AppColors.goldBorder;
    final Color bubbleFg = isQuiz && _quizChecked
        ? (_quizCorrect ? AppColors.sage : AppColors.bad)
        : AppColors.warn;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        title: Row(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size(52, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
              child: const Text('返回', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation(style.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            TextButton(
              onPressed: () => setState(() => _fullNoteMode = true),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: style.primary,
                minimumSize: const Size(52, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
              child: const Text('全文', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          Row(
            children: [
              FoxMascot(mood: mood, size: 50),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: bubbleBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: bubbleBorder),
                  ),
                  child: Text(
                    bubbleText,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: bubbleFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppColors.paperCard(radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: style.softBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        step.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: style.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_stepIndex + 1} / ${_steps.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  step.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (step.summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    step.summary,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (!isQuiz && step.block != null)
                  _buildBlock(context, step.block!, step.subject)
                else if (isQuiz && step.question != null)
                  _buildInlineQuiz(step.question!, style),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: isQuiz && !_quizCorrect
                  ? null
                  : () {
                      TtsService.instance.stop();
                      if (_stepIndex + 1 < _steps.length) {
                        setState(() {
                          _stepIndex++;
                          _pickedOption = '';
                          _quizChecked = false;
                          _quizCorrect = false;
                        });
                      } else {
                        _completeLesson();
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: isQuiz && _quizCorrect
                    ? AppColors.sage
                    : style.primary,
                disabledBackgroundColor: AppColors.surfaceAlt,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                isQuiz
                    ? (_quizCorrect ? '完成本课 · 点亮星星' : '选对答案后再继续')
                    : (_stepIndex + 1 < _steps.length
                        ? '明白了，下一步 →'
                        : '完成本课 · 点亮星星'),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInlineQuiz(QuestionItem q, SubjectStyle style) {
    final opts = q.qType == 'true_false'
        ? const [
            QuestionOption(key: 'T', text: '正确'),
            QuestionOption(key: 'F', text: '错误'),
          ]
        : q.options;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.stem,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        for (final o in opts) ...[
          Builder(
            builder: (_) {
              final chosen = _pickedOption == o.key;
              final ok = o.key.toUpperCase() == q.answer.toUpperCase();
              Color bg = AppColors.surface;
              Color bd = AppColors.border;
              Color fg = AppColors.textPrimary;
              if (chosen && ok) {
                bg = AppColors.sageSoft;
                bd = AppColors.sage;
                fg = AppColors.sage;
              } else if (chosen && !ok) {
                bg = AppColors.badSoft;
                bd = AppColors.bad;
                fg = AppColors.bad;
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _pickQuizAnswer(q, o.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: bd, width: chosen ? 1.8 : 1.1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: chosen
                                ? Colors.white.withValues(alpha: 0.75)
                                : style.softBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              o.key,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: chosen ? fg : style.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            o.text,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        if (_quizChecked) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _quizCorrect ? AppColors.sageSoft : AppColors.badSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _quizCorrect
                    ? AppColors.sageBorder
                    : AppColors.badBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _quizCorrect ? '回答正确 · 解析' : '已收入错题本 · 解析',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _quizCorrect ? AppColors.sage : AppColors.bad,
                  ),
                ),
                const SizedBox(height: 4),
                for (final s in q.explanationSteps)
                  Text(
                    '• $s',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (q.explanationSteps.isEmpty && q.keyPoint.isNotEmpty)
                  Text(
                    q.keyPoint,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (q.examPoint.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '考点：${q.examPoint}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.indigo,
                    ),
                  ),
                ],
                if (q.solveMethod.isNotEmpty)
                  Text(
                    '方法：${q.solveMethod}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.sage,
                      height: 1.4,
                    ),
                  ),
                if (q.verticalCalc.isNotEmpty)
                  VerticalCalcBox(verticalText: q.verticalCalc),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFullNoteScreen(SubjectStyle style) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        title: Row(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size(52, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
              child: const Text('返回', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${widget.node.title} · 全文笔记',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
            if (_steps.isNotEmpty)
              FilledButton(
                onPressed: () => setState(() => _fullNoteMode = false),
                style: FilledButton.styleFrom(
                  backgroundColor: style.primary,
                  minimumSize: const Size(64, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '分步精读',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GradeSubjectBadge(
              grade: widget.node.grade,
              semester: widget.node.semester,
              subject: widget.node.subject,
            ),
          ),
          for (final kp in _kps)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: AppColors.paperCard(radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          kp.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: style.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '朗读摘要',
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: style.primary,
                        ),
                        onPressed: () => TtsService.instance.speak(
                          '${kp.title}。${kp.summary}',
                          subject: kp.subject,
                        ),
                      ),
                    ],
                  ),
                  if (kp.summary.isNotEmpty) ...[
                    Text(
                      kp.summary,
                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                    ),
                    const SizedBox(height: 10),
                  ],
                  for (final block in kp.blocks)
                    _buildBlock(context, block, kp.subject),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: _lessonQuestions.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PracticeSessionPage(
                          title: '${widget.node.title} · 同步练习',
                          mode: 'lesson',
                          grade: widget.node.grade,
                          semester: widget.node.semester,
                          subject: widget.node.subject,
                          questions: _lessonQuestions,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text('练一练本课题目（${_lessonQuestions.length} 道）'),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    Map<String, dynamic> block,
    String subject,
  ) {
    final style = SubjectStyle.of(subject);
    final type = '${block['type'] ?? ''}';

    switch (type) {
      case 'concept':
        return _BoxBlock(
          color: style.softBg,
          borderColor: style.border,
          icon: Icons.lightbulb_outline_rounded,
          iconColor: style.primary,
          title: '${block['title'] ?? '核心概念'}',
          child: Text(
            '${block['text'] ?? ''}',
            style: const TextStyle(fontSize: 13.5, height: 1.6),
          ),
        );
      case 'tip':
        return _BoxBlock(
          color: AppColors.sageSoft,
          borderColor: AppColors.sageBorder,
          icon: Icons.auto_awesome_rounded,
          iconColor: AppColors.sage,
          title: '记忆技巧',
          child: Text(
            '${block['text'] ?? ''}',
            style: const TextStyle(fontSize: 13.5, height: 1.6),
          ),
        );
      case 'pitfall':
        return _BoxBlock(
          color: AppColors.goldSoft,
          borderColor: AppColors.goldBorder,
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warn,
          title: '易错提醒',
          child: Text(
            '${block['text'] ?? ''}',
            style: const TextStyle(fontSize: 13.5, height: 1.6),
          ),
        );
      case 'example':
        final steps =
            (block['steps'] as List? ?? const []).map((e) => '$e').toList();
        return _BoxBlock(
          color: AppColors.indigoSoft,
          borderColor: const Color(0xFFCEC2DE),
          icon: Icons.fact_check_outlined,
          iconColor: AppColors.indigo,
          title: '典型例题',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${block['stem'] ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5),
              ),
              const SizedBox(height: 6),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '${i + 1}. ${steps[i]}',
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
              if (block['answer'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  '答案：${block['answer']}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: style.primary,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        );
      case 'vocab':
        final items = (block['items'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        return _BoxBlock(
          color: AppColors.surface,
          borderColor: AppColors.border,
          icon: Icons.translate_rounded,
          iconColor: style.primary,
          title: subject == 'english' ? '核心词汇（点击喇叭听读音）' : '重点词语',
          child: Column(
            children: [
              for (final item in items)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${item['word']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                if (item['phonetic'] != null)
                                  Text(
                                    '${item['phonetic']}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                            if (item['meaning'] != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '${item['meaning']}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            if (item['example'] != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '${item['example']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: style.softBg,
                        ),
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 18,
                          color: style.primary,
                        ),
                        onPressed: () => TtsService.instance.speak(
                          '${item['word']}',
                          subject: subject,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      case 'poem':
        final lines =
            (block['lines'] as List? ?? const []).map((e) => '$e').toList();
        return _BoxBlock(
          color: AppColors.goldSoft,
          borderColor: AppColors.goldBorder,
          icon: Icons.menu_book_rounded,
          iconColor: AppColors.warn,
          title: '${block['title'] ?? ''}  ${block['author'] ?? ''}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in lines)
                Text(line, style: const TextStyle(fontSize: 15, height: 1.7)),
              if (block['note'] != null) ...[
                const Divider(height: 14, color: AppColors.goldBorder),
                Text(
                  '注释与主旨：${block['note']}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.warn),
                ),
              ],
            ],
          ),
        );
      case 'svg':
        final svg = '${block['svg'] ?? ''}';
        return _BoxBlock(
          color: AppColors.surface,
          borderColor: AppColors.border,
          icon: Icons.category_outlined,
          iconColor: style.primary,
          title: '${block['title'] ?? '图解'}',
          child: Center(
            child: svg.isEmpty
                ? const SizedBox.shrink()
                : SvgPicture.string(svg, width: 300, fit: BoxFit.contain),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _BoxBlock extends StatelessWidget {
  const _BoxBlock({
    required this.color,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
  });

  final Color color;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
