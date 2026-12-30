import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/app_prefs_service.dart';
import '../../core/services/reward_service.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../../widgets/vertical_calc_box.dart';
import '../practice/practice_session_page.dart';

class _LessonStep {
  const _LessonStep.block({
    required this.indexNum,
    required this.label,
    required this.title,
    required this.foxSay,
    required this.subject,
    required this.block,
    this.summary = '',
  }) : question = null;

  const _LessonStep.quiz({
    required this.indexNum,
    required this.label,
    required this.title,
    required this.foxSay,
    required this.subject,
    required this.question,
  })  : block = null,
        summary = '';

  final int indexNum;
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
    this.unitTitle,
  });

  final CurriculumNode node;
  final String? unitTitle;

  @override
  State<LessonDetailPage> createState() => _LessonDetailPageState();
}

class _LessonDetailPageState extends State<LessonDetailPage> {
  static const Color _paper = AppColors.surface;
  static const Color _hairline = Color(0xFFDDD7C8);
  static const Color _softRule = Color(0xFFE7E2D4);

  List<KnowledgePoint> _kps = const [];
  List<QuestionItem> _lessonQuestions = const [];
  List<_LessonStep> _steps = const [];
  QuestionItem? _quickQuiz;
  final List<PracticeAttempt> _quizAttempts = [];

  int _stepIndex = 0;
  // 方案 A：默认采用纸质教辅 / 电子书「连续长卷」阅读排版
  bool _fullNoteMode = true;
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
    AppPrefsService.instance.ensureLoaded();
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
        steps.add(
          _LessonStep.block(
            indexNum: steps.length + 1,
            label: _blockSectionTitle(b, kp.subject),
            title: kp.title,
            summary: i == 0 ? kp.summary : '',
            foxSay: _foxTipForType(type),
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
    QuestionItem? quickQuiz;
    if (quickChoices.isNotEmpty) {
      quickQuiz = quickChoices.first;
      steps.add(
        _LessonStep.quiz(
          indexNum: steps.length + 1,
          label: '随堂检测',
          title: '巩固本课核心考点',
          foxSay: '来做一道精选题，检验一下本课掌握情况吧！',
          subject: widget.node.subject,
          question: quickQuiz,
        ),
      );
    }

    if (mounted) {
      setState(() {
        _kps = kps;
        _lessonQuestions = qs;
        _quickQuiz = quickQuiz;
        _steps = steps;
        _loading = false;
      });
    }
  }

  String _foxTipForType(String type) {
    switch (type) {
      case 'concept':
        return '先理清核心概念和脉络，考试遇到就能一眼看懂。';
      case 'tip':
        return '把这条记忆口诀读两遍，做题又快又准。';
      case 'pitfall':
        return '这里是最容易丢分的地方，留心看清细节。';
      case 'vocab':
        return '轻点右侧小喇叭，听标准读音记词义与用法。';
      case 'poem':
        return '放慢速度朗读两遍，体会诗句的画面与情感。';
      case 'example':
        return '遮住答案先自己想一步，再核对拆解过程。';
      case 'svg':
        return '结合图解看清位置与数量关系，理解更牢固。';
      default:
        return '逐条梳理要点，把本课知识点记扎实。';
    }
  }

  String _blockSectionTitle(Map<String, dynamic> block, String subject) {
    final type = '${block['type'] ?? ''}';
    final rawTitle = '${block['title'] ?? ''}'.trim();
    switch (type) {
      case 'concept':
        return rawTitle.isNotEmpty ? rawTitle : '核心概念';
      case 'tip':
        return rawTitle.isNotEmpty ? rawTitle : '记忆口诀';
      case 'pitfall':
        return rawTitle.isNotEmpty ? rawTitle : '易错提醒';
      case 'example':
        return rawTitle.isNotEmpty ? rawTitle : '典型例题';
      case 'vocab':
        return subject == 'english' ? '核心词汇' : '重点词语';
      case 'poem':
        return rawTitle.isNotEmpty ? rawTitle : '古诗诵读';
      case 'svg':
        return rawTitle.isNotEmpty ? rawTitle : '图解示意';
      default:
        return rawTitle.isNotEmpty ? rawTitle : '知识点';
    }
  }

  String _fmtIndex(int n) => '$n'.padLeft(2, '0');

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
    // 只记录首次作答，确保错题可收入错题本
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

  void _openPractice() {
    TtsService.instance.stop();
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
  }

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(widget.node.subject);

    if (_loading) {
      return Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          title: Text(widget.node.title),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_kps.isEmpty) {
      return Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          title: Text(widget.node.title),
        ),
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
                const SizedBox(height: 14),
                if (_lessonQuestions.isNotEmpty)
                  FilledButton(
                    onPressed: _openPractice,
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

  Widget _buildPaperTopBar({
    required Widget middle,
    required Widget trailing,
  }) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(50),
      child: Container(
        decoration: const BoxDecoration(
          color: _paper,
          border: Border(bottom: BorderSide(color: _softRule, width: 0.9)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).pop(false),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: AppColors.textPrimary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '目录',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: middle),
                  const SizedBox(width: 10),
                  trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletionScreen(SubjectStyle style) {
    return Scaffold(
      backgroundColor: _paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 118,
                height: 118,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFE7D5AB), Color(0xFFCFA54C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(
                  child: FoxMascot(mood: FoxMood.happy, size: 88),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                '太棒了，本课已学完',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: style.primary,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.node.title} · 已点亮掌握记录',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: const BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: _hairline, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            '获得奖励',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '+2 星',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.warn,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 34, color: _hairline),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            '连续学习',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_streakAfter 天',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.streak,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                    foregroundColor: style.primary,
                    side: BorderSide(color: style.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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

  // ── 方案 A 核心：纸质教辅 / 电子书「连续长卷」 ──
  Widget _buildFullNoteScreen(SubjectStyle style) {
    final unitLabel = (widget.unitTitle != null && widget.unitTitle!.isNotEmpty)
        ? widget.unitTitle!
        : style.editionLabel;
    final primaryKp = _kps.first;
    final totalBlocks = _kps.fold<int>(0, (s, k) => s + k.blocks.length);
    var sectionCounter = 0;

    return Scaffold(
      backgroundColor: _paper,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: _buildPaperTopBar(
          middle: Text(
            widget.node.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListenableBuilder(
                listenable: AppPrefsService.instance,
                builder: (_, __) {
                  final big = AppPrefsService.instance.largeFont;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => AppPrefsService.instance.setLargeFont(!big),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: big ? style.primary : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        big ? '大字' : 'A+',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: big ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (_steps.isNotEmpty) ...[
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _fullNoteMode = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.softBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '分步精读',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: style.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: AppPrefsService.instance,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(
                AppPrefsService.instance.readingScale,
              ),
            ),
            child: child!,
          );
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 36),
          children: [
          // 1. 顶部通栏彩色章节头（无圆角漂浮卡片感，如教辅篇章扉页）
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: style.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: const Border(
                bottom: BorderSide(color: AppColors.gold, width: 2.5),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -28,
                  top: -28,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                Positioned(
                  right: 34,
                  bottom: -26,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${GradeSubjectBadge.gradeShort(widget.node.grade, widget.node.semester)} · ${style.label}  |  $unitLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.node.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.25,
                          letterSpacing: 0.2,
                        ),
                      ),
                      if (_kps.length == 1 && primaryKp.title.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          primaryKp.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '共 $totalBlocks 个精讲模块 · ${_lessonQuestions.length} 道配套练习',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => TtsService.instance.speak(
                              '${widget.node.title}。${primaryKp.title}。${primaryKp.summary}',
                              subject: primaryKp.subject,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  width: 0.8,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    '朗读摘要',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. 连续纸面正文（无外层白卡阴影，无圆角彩框）
          for (var kIdx = 0; kIdx < _kps.length; kIdx++) ...[
            Builder(
              builder: (_) {
                final kp = _kps[kIdx];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 若为单元级汇总多课，展示清爽小篇头
                      if (_kps.length > 1) ...[
                        if (kIdx > 0) ...[
                          const SizedBox(height: 18),
                          const Divider(height: 1, color: _hairline),
                        ],
                        Padding(
                          padding: const EdgeInsets.only(top: 22, bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  kp.title,
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w900,
                                    color: style.primary,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: '朗读本节摘要',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.volume_up_rounded,
                                  size: 19,
                                  color: style.primary,
                                ),
                                onPressed: () => TtsService.instance.speak(
                                  '${kp.title}。${kp.summary}',
                                  subject: kp.subject,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // 导读文字（舒展留白 + 底部细分隔线）
                      if (kp.summary.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.only(
                            top: _kps.length > 1 ? 2 : 20,
                            bottom: 16,
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '导读  ',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: style.primary,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                TextSpan(
                                  text: kp.summary,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    height: 1.72,
                                    color: Color(0xFF33394A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: _hairline),
                      ],
                      // 各序号小节
                      for (final block in kp.blocks) ...[
                        Builder(
                          builder: (_) {
                            sectionCounter++;
                            final num = sectionCounter;
                            return _buildEditorialSection(
                              num: num,
                              block: block,
                              subject: kp.subject,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],

          // 3. 长卷末尾：随堂检测（同样去卡片化，细线分隔选项）
          if (_quickQuiz != null) ...[
            Builder(
              builder: (_) {
                sectionCounter++;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 22),
                      _buildSectionHeader(
                        number: _fmtIndex(sectionCounter),
                        title: '随堂检测',
                        accentColor: style.primary,
                        meta: '选一选 · 检验本课掌握',
                      ),
                      const SizedBox(height: 12),
                      _buildFoxLine(
                        style: style,
                        quizMode: true,
                        defaultTip: '读完笔记来小试牛刀，答错会自动收进错题本。',
                      ),
                      const SizedBox(height: 14),
                      _buildInlineQuiz(_quickQuiz!, style),
                    ],
                  ),
                );
              },
            ),
          ],

          // 4. 纸书章末结语线
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
            child: Row(
              children: [
                const Expanded(child: Divider(color: _softRule, height: 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '本课精讲完毕 · 共 $totalBlocks 个要点',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF7B7D84),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: _softRule, height: 1)),
              ],
            ),
          ),
        ],
      ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: _paper,
          border: Border(top: BorderSide(color: _hairline, width: 0.9)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: _lessonQuestions.isEmpty
                ? SizedBox(
                    height: 46,
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _completeLesson,
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
                      label: const Text(
                        '学完打卡 · 点亮 +2 星',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: style.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  )
                : Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _completeLesson,
                        icon: Icon(
                          _quizChecked && _quizCorrect
                              ? Icons.star_rounded
                              : Icons.check_rounded,
                          size: 17,
                          color: _quizChecked && _quizCorrect
                              ? AppColors.warn
                              : style.primary,
                        ),
                        label: const Text(
                          '学完打卡',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: style.primary,
                          side: BorderSide(color: style.border, width: 1.1),
                          minimumSize: const Size(112, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _openPractice,
                          icon: const Icon(Icons.edit_note_rounded, size: 19),
                          label: Text(
                            '练本课题目（${_lessonQuestions.length} 道）',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: style.primary,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ── 分步精读模式：同样去卡片化，保持统一纸书质感 ──
  Widget _buildStepPlayerScreen(SubjectStyle style) {
    final step = _steps[_stepIndex];
    final pct = (_stepIndex + 1) / _steps.length;
    final isQuiz = step.isQuiz;

    return Scaffold(
      backgroundColor: _paper,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: _buildPaperTopBar(
          middle: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 5,
                    backgroundColor: _softRule,
                    valueColor: AlwaysStoppedAnimation(style.primary),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_stepIndex + 1}/${_steps.length}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          trailing: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _fullNoteMode = true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: style.softBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '全文长卷',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: style.primary,
                ),
              ),
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: AppPrefsService.instance,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(
                AppPrefsService.instance.readingScale,
              ),
            ),
            child: child!,
          );
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
          _buildFoxLine(
            style: style,
            quizMode: isQuiz,
            defaultTip: step.foxSay,
          ),
          const SizedBox(height: 18),
          Text(
            widget.node.title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          if (step.summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              step.summary,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.65,
                color: Color(0xFF434959),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (!isQuiz && step.block != null) ...[
            _buildSectionHeader(
              number: _fmtIndex(step.indexNum),
              title: step.label,
              accentColor: _accentForBlock(step.block!, style),
              meta: _metaForBlock(step.block!, step.subject),
            ),
            const SizedBox(height: 14),
            _buildBlockBody(step.block!, step.subject),
          ] else if (isQuiz && step.question != null) ...[
            _buildSectionHeader(
              number: _fmtIndex(step.indexNum),
              title: '随堂检测',
              accentColor: style.primary,
              meta: '巩固本课核心考点',
            ),
            const SizedBox(height: 14),
            _buildInlineQuiz(step.question!, style),
          ],
        ],
      ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: _paper,
          border: Border(top: BorderSide(color: _hairline, width: 0.9)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                if (_stepIndex > 0) ...[
                  TextButton(
                    onPressed: () {
                      TtsService.instance.stop();
                      setState(() {
                        _stepIndex--;
                        _pickedOption = '';
                        _quizChecked = false;
                        _quizCorrect = false;
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      minimumSize: const Size(68, 46),
                    ),
                    child: const Text(
                      '上一步',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: SizedBox(
                    height: 46,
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
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        isQuiz
                            ? (_quizCorrect ? '完成本课 · 点亮 +2 星' : '选对答案后再继续')
                            : (_stepIndex + 1 < _steps.length
                                ? '明白了，下一步 →'
                                : '完成本课 · 点亮 +2 星'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFoxLine({
    required SubjectStyle style,
    required bool quizMode,
    required String defaultTip,
  }) {
    final FoxMood mood = quizMode && _quizChecked
        ? (_quizCorrect ? FoxMood.happy : FoxMood.encourage)
        : FoxMood.idle;
    final String text = quizMode && _quizChecked
        ? (_quizCorrect
            ? '回答正确！思路很清晰，可以点亮本课星星了。'
            : '没关系，对照下面的解析提示再试一次。')
        : defaultTip;
    final Color barColor = quizMode && _quizChecked
        ? (_quizCorrect ? AppColors.sage : AppColors.bad)
        : AppColors.gold;
    final Color textColor = quizMode && _quizChecked
        ? (_quizCorrect ? AppColors.sage : AppColors.bad)
        : const Color(0xFF5D461C);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FoxMascot(mood: mood, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.only(left: 11, top: 4, bottom: 4),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: barColor, width: 2.5)),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.8,
                fontWeight: FontWeight.w600,
                height: 1.48,
                color: textColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _accentForBlock(Map<String, dynamic> block, SubjectStyle style) {
    switch ('${block['type'] ?? ''}') {
      case 'tip':
        return AppColors.sage;
      case 'pitfall':
        return AppColors.warn;
      case 'example':
        return AppColors.indigo;
      case 'poem':
        return const Color(0xFF9F7218);
      default:
        return style.primary;
    }
  }

  String _metaForBlock(Map<String, dynamic> block, String subject) {
    switch ('${block['type'] ?? ''}') {
      case 'vocab':
        return subject == 'english' ? '点喇叭听发音' : '读音 · 释义';
      case 'poem':
        return '${block['author'] ?? ''}'.trim();
      case 'tip':
        return '速记';
      case 'pitfall':
        return '高频易错';
      case 'example':
        return '精讲拆解';
      case 'svg':
        return '示意图';
      default:
        final title = '${block['title'] ?? ''}';
        return title.contains('清单') ? '考试要点' : '';
    }
  }

  Widget _buildSectionHeader({
    required String number,
    required String title,
    required Color accentColor,
    String meta = '',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: accentColor,
                letterSpacing: 0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                meta,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7B7D84),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(width: 28, height: 2, color: accentColor),
            const Expanded(
              child: Divider(height: 1, thickness: 0.9, color: _softRule),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditorialSection({
    required int num,
    required Map<String, dynamic> block,
    required String subject,
  }) {
    final style = SubjectStyle.of(subject);
    final accent = _accentForBlock(block, style);
    final title = _blockSectionTitle(block, subject);
    final meta = _metaForBlock(block, subject);

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            number: _fmtIndex(num),
            title: title,
            accentColor: accent,
            meta: meta,
          ),
          const SizedBox(height: 12),
          _buildBlockBody(block, subject),
        ],
      ),
    );
  }

  Widget _buildCallout({
    required Color barColor,
    required Color tintColor,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: tintColor,
        border: Border(left: BorderSide(color: barColor, width: 3)),
      ),
      child: child,
    );
  }

  Widget _buildBlockBody(Map<String, dynamic> block, String subject) {
    final style = SubjectStyle.of(subject);
    final type = '${block['type'] ?? ''}';

    switch (type) {
      case 'concept':
        final text = '${block['text'] ?? ''}'.trim();
        final title = '${block['title'] ?? ''}';
        final lines = text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final isChecklist =
            title.contains('清单') || lines.any((l) => l.startsWith('•'));
        if (isChecklist && lines.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0)
                  const Divider(height: 14, thickness: 0.7, color: _softRule),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 8, right: 10),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: style.primary,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        lines[i].replaceFirst(RegExp(r'^[•\-]\s*'), ''),
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.72,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        }
        return _buildCallout(
          barColor: style.primary,
          tintColor: style.softBg.withValues(alpha: 0.32),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.75,
              color: AppColors.textPrimary,
            ),
          ),
        );

      case 'tip':
        return _buildCallout(
          barColor: AppColors.sage,
          tintColor: const Color(0xFFEEF4F0),
          child: Text(
            '${block['text'] ?? ''}',
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.75,
              color: Color(0xFF1D352B),
            ),
          ),
        );

      case 'pitfall':
        return _buildCallout(
          barColor: AppColors.warn,
          tintColor: const Color(0xFFF6EFE0),
          child: Text(
            '${block['text'] ?? ''}',
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.75,
              color: Color(0xFF3E2B0C),
            ),
          ),
        );

      case 'example':
        final steps =
            (block['steps'] as List? ?? const []).map((e) => '$e').toList();
        return _buildCallout(
          barColor: AppColors.indigo,
          tintColor: const Color(0xFFF2EFF7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${block['stem'] ?? ''}',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.65,
                  color: AppColors.textPrimary,
                ),
              ),
              if (steps.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    thickness: 0.8,
                    color: Color(0xFFDCD5E8),
                  ),
                ),
                for (var i = 0; i < steps.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i + 1 < steps.length ? 6 : 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 22,
                          child: Text(
                            '${i + 1}.',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.indigo,
                              height: 1.65,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            steps[i],
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.65,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (block['answer'] != null &&
                  '${block['answer']}'.trim().isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 9),
                  child: Divider(
                    height: 1,
                    thickness: 0.8,
                    color: Color(0xFFDCD5E8),
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '答案  ',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: style.primary,
                        ),
                      ),
                      TextSpan(
                        text: '${block['answer']}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: style.primary,
                          height: 1.5,
                        ),
                      ),
                    ],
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
        return Column(
          children: [
            // 无框表格表头
            const Padding(
              padding: EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: Text(
                      '词 · 读音',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7B7D84),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '释义与例句',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7B7D84),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  SizedBox(width: 34),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: _hairline),
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, thickness: 0.7, color: _softRule),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 112,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${items[i]['word'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              height: 1.32,
                            ),
                          ),
                          if (items[i]['phonetic'] != null &&
                              '${items[i]['phonetic']}'.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${items[i]['phonetic']}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF6B707F),
                                  height: 1.35,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (items[i]['meaning'] != null &&
                              '${items[i]['meaning']}'.trim().isNotEmpty)
                            Text(
                              '${items[i]['meaning']}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textPrimary,
                                height: 1.5,
                              ),
                            ),
                          if (items[i]['example'] != null &&
                              '${items[i]['example']}'.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                '${items[i]['example']}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.48,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: '朗读',
                      icon: Icon(
                        Icons.volume_up_rounded,
                        size: 18,
                        color: style.primary,
                      ),
                      onPressed: () => TtsService.instance.speak(
                        '${items[i]['word'] ?? ''}',
                        subject: subject,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 1, thickness: 0.9, color: _hairline),
          ],
        );

      case 'poem':
        final lines =
            (block['lines'] as List? ?? const []).map((e) => '$e').toList();
        return _buildCallout(
          barColor: const Color(0xFFB6892C),
          tintColor: const Color(0xFFF6F1E4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            height: 1.85,
                            letterSpacing: 0.8,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (block['note'] != null &&
                  '${block['note']}'.trim().isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 9),
                  child: Divider(
                    height: 1,
                    thickness: 0.8,
                    color: Color(0xFFDFD2B0),
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: '注释与主旨  ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.warn,
                        ),
                      ),
                      TextSpan(
                        text: '${block['note']}',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.65,
                          color: Color(0xFF5D4214),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );

      case 'svg':
        final svg = '${block['svg'] ?? ''}';
        return svg.isEmpty
            ? const SizedBox.shrink()
            : Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: _softRule, width: 0.9),
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: SvgPicture.string(svg, fit: BoxFit.contain),
                  ),
                ),
              );

      default:
        return const SizedBox.shrink();
    }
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
            height: 1.6,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, thickness: 0.9, color: _hairline),
        for (var i = 0; i < opts.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 0.7, color: _softRule),
          Builder(
            builder: (_) {
              final o = opts[i];
              final chosen = _pickedOption == o.key;
              final ok = o.key.toUpperCase() == q.answer.toUpperCase();
              Color bg = Colors.transparent;
              Color barColor = Colors.transparent;
              Color fg = AppColors.textPrimary;
              Color badgeBg = style.softBg;
              Color badgeFg = style.primary;

              if (chosen && ok) {
                bg = const Color(0xFFE7F2EC);
                barColor = AppColors.sage;
                fg = AppColors.sage;
                badgeBg = AppColors.sage;
                badgeFg = Colors.white;
              } else if (chosen && !ok) {
                bg = const Color(0xFFF6E6E8);
                barColor = AppColors.bad;
                fg = AppColors.bad;
                badgeBg = AppColors.bad;
                badgeFg = Colors.white;
              }

              return InkWell(
                onTap: () => _pickQuizAnswer(q, o.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    border: Border(
                      left: BorderSide(color: barColor, width: 3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Center(
                          child: Text(
                            o.key,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          o.text,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                chosen ? FontWeight.w700 : FontWeight.w500,
                            height: 1.48,
                            color: fg,
                          ),
                        ),
                      ),
                      if (chosen)
                        Icon(
                          ok
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 18,
                          color: fg,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
        const Divider(height: 1, thickness: 0.9, color: _hairline),
        if (_quizChecked) ...[
          const SizedBox(height: 14),
          _buildCallout(
            barColor: _quizCorrect ? AppColors.sage : AppColors.bad,
            tintColor: _quizCorrect
                ? const Color(0xFFEEF4F0)
                : const Color(0xFFF6E9EB),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _quizCorrect ? '回答正确 · 详细解析' : '已收入错题本 · 详细解析',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _quizCorrect ? AppColors.sage : AppColors.bad,
                  ),
                ),
                const SizedBox(height: 6),
                for (final s in q.explanationSteps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '• $s',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                if (q.explanationSteps.isEmpty && q.keyPoint.isNotEmpty)
                  Text(
                    q.keyPoint,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppColors.textPrimary,
                    ),
                  ),
                if (q.examPoint.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '考点：${q.examPoint}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.indigo,
                    ),
                  ),
                ],
                if (q.solveMethod.isNotEmpty)
                  Text(
                    '方法：${q.solveMethod}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.sage,
                      height: 1.5,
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
}
