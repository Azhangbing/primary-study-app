import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/reward_service.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../../widgets/scratchpad_sheet.dart';
import '../../widgets/vertical_calc_box.dart';

class PracticeSessionPage extends StatefulWidget {
  const PracticeSessionPage({
    super.key,
    required this.title,
    required this.mode,
    required this.grade,
    required this.semester,
    required this.subject,
    required this.questions,
  });

  final String title;
  final String mode;
  final int grade;
  final String semester;
  final String subject;
  final List<QuestionItem> questions;

  @override
  State<PracticeSessionPage> createState() => _PracticeSessionPageState();
}

class _PracticeSessionPageState extends State<PracticeSessionPage> {
  final TextEditingController _fillController = TextEditingController();
  final ScratchpadController _scratchController = ScratchpadController();
  final DateTime _startedAt = DateTime.now();
  final String _sessionId = 'sess_${DateTime.now().microsecondsSinceEpoch}';

  int _index = 0;
  String _selectedOption = '';
  bool _submitted = false;
  bool _isCorrect = false;
  bool _selfGraded = false;
  bool _finished = false;
  bool _scratchOpen = false;
  bool _scratchExpanded = false;
  final List<PracticeAttempt> _attempts = [];

  QuestionItem get _current => widget.questions[_index];

  @override
  void dispose() {
    _fillController.dispose();
    _scratchController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _submitObjective(
    String answer, {
    bool selfGraded = false,
    bool? forceCorrect,
  }) {
    if (_submitted) return;
    final ok = forceCorrect ?? _current.checkAnswer(answer);
    setState(() {
      _selectedOption = answer;
      _submitted = true;
      _isCorrect = ok;
      _selfGraded = selfGraded;
    });
    _attempts.add(
      PracticeAttempt(
        id: 'att_${DateTime.now().microsecondsSinceEpoch}_$_index',
        sessionId: _sessionId,
        questionId: _current.id,
        subject: _current.subject,
        grade: _current.grade,
        userAnswer: answer,
        isCorrect: ok,
        selfGraded: selfGraded,
        snapshot: _current,
        answeredAt: DateTime.now(),
      ),
    );
  }

  Future<void> _next() async {
    await TtsService.instance.stop();
    if (_index + 1 < widget.questions.length) {
      setState(() {
        _index++;
        _selectedOption = '';
        _fillController.clear();
        _scratchController.clear();
        _scratchOpen = false;
        _scratchExpanded = false;
        _submitted = false;
        _isCorrect = false;
        _selfGraded = false;
      });
    } else {
      final now = DateTime.now();
      final correctCount = _attempts.where((a) => a.isCorrect).length;
      final session = PracticeSession(
        id: _sessionId,
        mode: widget.mode,
        grade: widget.grade,
        semester: widget.semester,
        subject: widget.subject,
        title: widget.title,
        totalCount: _attempts.length,
        correctCount: correctCount,
        durationSec: now.difference(_startedAt).inSeconds,
        startedAt: _startedAt,
        finishedAt: now,
      );
      await LocalDb.instance.savePracticeResult(
        session: session,
        attempts: _attempts,
      );
      await RewardService.instance.addStars(correctCount);
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(child: Text('当前筛选条件下暂无题目')),
      );
    }

    if (_finished) {
      final correctCount = _attempts.where((a) => a.isCorrect).length;
      final acc = (correctCount / _attempts.length * 100).round();
      final wrongCount = _attempts.length - correctCount;
      final elapsed = DateTime.now().difference(_startedAt).inSeconds;
      final style = SubjectStyle.of(widget.subject);

      return Scaffold(
        appBar: AppBar(title: const Text('练习完成')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: AppColors.paperShadow(opacity: 0.08),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: (acc >= 80 ? Colors.amber : style.primary)
                          .withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      acc >= 80
                          ? Icons.emoji_events_rounded
                          : Icons.thumb_up_rounded,
                      size: 56,
                      color: acc >= 80 ? Colors.amber.shade700 : style.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GradeSubjectBadge(
                    grade: widget.grade,
                    semester: widget.semester,
                    subject: widget.subject,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$correctCount / ${_attempts.length}',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '正确率 $acc% · 用时 ${elapsed}s',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    wrongCount == 0
                        ? '太厉害了！全部答对，继续保持！'
                        : '本次有 $wrongCount 道题已自动收入“错题本”，方便后面巩固复习。',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: style.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '完成并返回',
                        style: TextStyle(fontWeight: FontWeight.w700),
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

    final q = _current;
    final style = SubjectStyle.of(q.subject);
    final progress = (_index + 1) / widget.questions.length;
    final showScratchBtn = q.subject == 'math';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 16)),
        actions: [
          if (showScratchBtn)
            ValueListenableBuilder<int>(
              valueListenable: _scratchController.metaNotifier,
              builder: (_, __, ___) {
                final hasDraft = _scratchController.hasContent;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () =>
                          setState(() => _scratchOpen = !_scratchOpen),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _scratchOpen ? style.primary : style.softBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _scratchOpen ? style.primary : style.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color:
                                  _scratchOpen ? Colors.white : style.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '草稿纸',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _scratchOpen
                                    ? Colors.white
                                    : style.primary,
                              ),
                            ),
                            if (hasDraft && !_scratchOpen) ...[
                              const SizedBox(width: 4),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.gold,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(5),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: style.softBg,
            color: style.primary,
          ),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              _scratchOpen
                  ? MediaQuery.sizeOf(context).height *
                      (_scratchExpanded ? 0.80 : 0.60)
                  : 108,
            ),
            children: [
          Row(
            children: [
              GradeSubjectBadge(
                grade: q.grade,
                semester: q.semester,
                subject: q.subject,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Text(
                  '${q.topic} · ${_qTypeLabel(q.qType)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${_index + 1} / ${widget.questions.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: style.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.paperShadow(opacity: 0.05),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        q.stem,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w600,
                          height: 1.55,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '朗读题目',
                      style: IconButton.styleFrom(
                        backgroundColor: style.softBg,
                        foregroundColor: style.primary,
                      ),
                      icon: const Icon(Icons.volume_up_rounded, size: 20),
                      onPressed: () => TtsService.instance.speak(
                        q.audioText ?? q.stem,
                        subject: q.subject,
                      ),
                    ),
                  ],
                ),
                if (q.sourceTag.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    q.sourceTag,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                    ),
                  ),
                ],
                if (q.svgMarkup != null && q.svgMarkup!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: SvgPicture.string(
                      q.svgMarkup!,
                      width: 310,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildAnswerArea(context, q, style),
          if (_submitted) ...[
            const SizedBox(height: 18),
            _buildExplanationPanel(context, q),
          ],
        ],
          ),
          if (showScratchBtn && _scratchOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ScratchpadOverlay(
                controller: _scratchController,
                expanded: _scratchExpanded,
                onToggleExpanded: () =>
                    setState(() => _scratchExpanded = !_scratchExpanded),
                onClose: () => setState(() => _scratchOpen = false),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _submitted && !_scratchOpen
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _next,
                  icon: Icon(
                    _index + 1 < widget.questions.length
                        ? Icons.arrow_forward_rounded
                        : Icons.done_all_rounded,
                  ),
                  label: Text(
                    _index + 1 < widget.questions.length
                        ? '下一题（${_index + 2}/${widget.questions.length}）'
                        : '查看成绩并保存记录',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.primary,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  String _qTypeLabel(String t) {
    switch (t) {
      case 'single_choice':
        return '单选题';
      case 'true_false':
        return '判断题';
      case 'fill_blank':
        return '填空题';
      case 'short_answer':
        return '简答/应用题';
      default:
        return t;
    }
  }

  Widget _buildAnswerArea(
    BuildContext context,
    QuestionItem q,
    SubjectStyle style,
  ) {
    if (q.qType == 'single_choice') {
      return Column(
        children: [
          for (final opt in q.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionTile(
                optionKey: opt.key,
                text: opt.text,
                submitted: _submitted,
                isSelected: _selectedOption == opt.key,
                isCorrectAnswer: q.answer == opt.key,
                accentColor: style.primary,
                onTap: () => _submitObjective(opt.key),
              ),
            ),
        ],
      );
    }

    if (q.qType == 'true_false') {
      return Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _OptionTile(
                optionKey: 'T',
                text: '正确（√）',
                submitted: _submitted,
                isSelected: _selectedOption == 'T',
                isCorrectAnswer: q.answer == 'T',
                accentColor: style.primary,
                onTap: () => _submitObjective('T'),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: _OptionTile(
                optionKey: 'F',
                text: '错误（×）',
                submitted: _submitted,
                isSelected: _selectedOption == 'F',
                isCorrectAnswer: q.answer == 'F',
                accentColor: style.primary,
                onTap: () => _submitObjective('F'),
              ),
            ),
          ),
        ],
      );
    }

    if (q.qType == 'fill_blank') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _fillController,
            enabled: !_submitted,
            decoration: InputDecoration(
              labelText: '请输入答案',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.divider),
              ),
            ),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) _submitObjective(val.trim());
            },
          ),
          const SizedBox(height: 10),
          if (!_submitted)
            FilledButton(
              onPressed: () {
                final v = _fillController.text.trim();
                if (v.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请先输入答案再提交哦')),
                  );
                  return;
                }
                _submitObjective(v);
              },
              style: FilledButton.styleFrom(
                backgroundColor: style.primary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                '提交答案',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_submitted) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppColors.paperShadow(opacity: 0.04),
            ),
            child: const Text(
              '本题为主观表达/应用题，请先在草稿纸上或口头作答，再对照参考答案自评。',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _submitObjective(
                    '（需巩固）',
                    selfGraded: true,
                    forceCorrect: false,
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('还不会，记错题'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _submitObjective(
                    '（已掌握）',
                    selfGraded: true,
                    forceCorrect: true,
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('我会做'),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.primary,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildExplanationPanel(BuildContext context, QuestionItem q) {
    final bg = _isCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final accent =
        _isCorrect ? const Color(0xFF059669) : const Color(0xFFDC2626);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                _selfGraded
                    ? (_isCorrect ? '已标记为掌握' : '已加入错题本')
                    : (_isCorrect ? '回答正确，真棒！' : '回答有误，已收入错题本'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '参考答案：${q.qType == 'true_false' ? (q.answer == 'T' ? '正确（√）' : '错误（×）') : q.answer}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
              color: AppColors.textPrimary,
            ),
          ),
          if (q.examPoint.isNotEmpty || q.solveMethod.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (q.examPoint.isNotEmpty)
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: '考点：',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.indigo,
                              fontSize: 12.5,
                            ),
                          ),
                          TextSpan(
                            text: q.examPoint,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (q.examPoint.isNotEmpty && q.solveMethod.isNotEmpty)
                    const SizedBox(height: 4),
                  if (q.solveMethod.isNotEmpty)
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: '解题方法：',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.sage,
                              fontSize: 12.5,
                            ),
                          ),
                          TextSpan(
                            text: q.solveMethod,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (q.verticalCalc.isNotEmpty)
            VerticalCalcBox(verticalText: q.verticalCalc),
          if (q.explanationSteps.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              '解析步骤：',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < q.explanationSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${i + 1}. ${q.explanationSteps[i]}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
          ],
          if (q.keyPoint.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '考点提示：${q.keyPoint}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.optionKey,
    required this.text,
    required this.submitted,
    required this.isSelected,
    required this.isCorrectAnswer,
    required this.accentColor,
    required this.onTap,
  });

  final String optionKey;
  final String text;
  final bool submitted;
  final bool isSelected;
  final bool isCorrectAnswer;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color border = AppColors.divider;
    Color bg = Colors.white;
    Color badgeBg = const Color(0xFFF1F5F9);
    Color badgeText = AppColors.textPrimary;

    if (submitted) {
      if (isCorrectAnswer) {
        border = const Color(0xFF059669);
        bg = const Color(0xFFECFDF5);
        badgeBg = const Color(0xFF059669);
        badgeText = Colors.white;
      } else if (isSelected) {
        border = const Color(0xFFDC2626);
        bg = const Color(0xFFFEF2F2);
        badgeBg = const Color(0xFFDC2626);
        badgeText = Colors.white;
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: submitted ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: border,
              width: submitted && (isCorrectAnswer || isSelected) ? 1.8 : 1,
            ),
            boxShadow: submitted ? null : AppColors.paperShadow(opacity: 0.03),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: badgeBg,
                child: Text(
                  optionKey,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: badgeText,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 15.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
