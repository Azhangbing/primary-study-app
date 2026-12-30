import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/app_prefs_service.dart';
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
    this.blindListening = false,
  });

  final String title;
  final String mode;
  final int grade;
  final String semester;
  final String subject;
  final List<QuestionItem> questions;

  /// 英语盲听模式：作答前隐藏题干文字，优先听录音辨析，交卷后展示完整原文与解析
  final bool blindListening;

  @override
  State<PracticeSessionPage> createState() => _PracticeSessionPageState();
}

class _PracticeSessionPageState extends State<PracticeSessionPage> {
  static const Color _paper = AppColors.surface;
  static const Color _hairline = Color(0xFFDDD7C8);
  static const Color _softRule = Color(0xFFE7E2D4);

  final TextEditingController _fillController = TextEditingController();
  final ScratchpadController _scratchController = ScratchpadController();
  final DateTime _startedAt = DateTime.now();
  final String _sessionId = 'sess_${DateTime.now().microsecondsSinceEpoch}';

  int _index = 0;
  final Map<int, PracticeAttempt> _attemptMap = {};
  bool _finished = false;
  bool _scratchOpen = false;
  bool _scratchExpanded = false;
  bool _peekTranscript = false;

  QuestionItem get _current => widget.questions[_index];
  PracticeAttempt? get _currentAttempt => _attemptMap[_index];
  bool get _submitted => _currentAttempt != null;
  bool get _isCorrect => _currentAttempt?.isCorrect ?? false;
  bool get _selfGraded => _currentAttempt?.selfGraded ?? false;
  String get _selectedOption => _currentAttempt?.userAnswer ?? '';

  List<PracticeAttempt> get _orderedAttempts {
    final keys = _attemptMap.keys.toList()..sort();
    return [for (final k in keys) _attemptMap[k]!];
  }

  @override
  void initState() {
    super.initState();
    AppPrefsService.instance.ensureLoaded();
    if (widget.blindListening && widget.questions.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeakCurrent());
    }
  }

  @override
  void dispose() {
    _fillController.dispose();
    _scratchController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _autoSpeakCurrent() {
    if (!mounted || widget.questions.isEmpty) return;
    final q = _current;
    final text = q.audioText ?? q.stem;
    if (text.trim().isNotEmpty) {
      TtsService.instance.speak(text, subject: q.subject);
    }
  }

  void _submitObjective(
    String answer, {
    bool selfGraded = false,
    bool? forceCorrect,
  }) {
    if (_submitted) return;
    final ok = forceCorrect ?? _current.checkAnswer(answer);
    setState(() {
      _attemptMap[_index] = PracticeAttempt(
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
      );
    });
  }

  void _goToIndex(int nextIdx) {
    TtsService.instance.stop();
    setState(() {
      _index = nextIdx;
      _scratchController.clear();
      _scratchOpen = false;
      _scratchExpanded = false;
      _peekTranscript = false;
      final existing = _attemptMap[nextIdx];
      _fillController.text = existing != null &&
              widget.questions[nextIdx].qType == 'fill_blank'
          ? existing.userAnswer
          : '';
    });
    if (widget.blindListening && !_attemptMap.containsKey(nextIdx)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeakCurrent());
    }
  }

  Future<void> _next() async {
    await TtsService.instance.stop();
    if (_index + 1 < widget.questions.length) {
      _goToIndex(_index + 1);
    } else {
      final now = DateTime.now();
      final attempts = _orderedAttempts;
      final correctCount = attempts.where((a) => a.isCorrect).length;
      final session = PracticeSession(
        id: _sessionId,
        mode: widget.mode,
        grade: widget.grade,
        semester: widget.semester,
        subject: widget.subject,
        title: widget.title,
        totalCount: attempts.length,
        correctCount: correctCount,
        durationSec: now.difference(_startedAt).inSeconds,
        startedAt: _startedAt,
        finishedAt: now,
      );
      await LocalDb.instance.savePracticeResult(
        session: session,
        attempts: attempts,
      );
      await RewardService.instance.addStars(correctCount);
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  Future<bool> _confirmExitIfNeeded() async {
    if (_finished || _attemptMap.isEmpty) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _paper,
        title: const Text(
          '练习尚未完成',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: Text(
          '当前已作答 ${_attemptMap.length} / ${widget.questions.length} 题，现在退出将不会保存本组记录，确定要离开吗？',
          style: const TextStyle(fontSize: 13.5, height: 1.55),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('继续答题'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
            child: const Text('退出练习'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  String _formatAnswer(QuestionItem q, String raw) {
    if (q.qType == 'true_false') {
      if (raw.toUpperCase() == 'T') return '正确（√）';
      if (raw.toUpperCase() == 'F') return '错误（×）';
    }
    return raw;
  }

  bool _isNumericMathFill(QuestionItem q) {
    if (q.subject != 'math' || q.qType != 'fill_blank') return false;
    return RegExp(r'^[\d.,\-°]+$').hasMatch(q.answer.trim());
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(backgroundColor: _paper, title: Text(widget.title)),
        body: const Center(child: Text('当前筛选条件下暂无题目')),
      );
    }

    if (_finished) {
      return _buildCompletionScreen();
    }

    final q = _current;
    final style = SubjectStyle.of(q.subject);
    final progress = (_index + 1) / widget.questions.length;
    final showScratchBtn = q.subject == 'math';
    final isBlindActive = widget.blindListening &&
        !_submitted &&
        (q.audioText ?? '').trim().isNotEmpty;

    return PopScope(
      canPop: _attemptMap.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmExitIfNeeded();
        if (ok && context.mounted) {
          Navigator.of(context).pop(false);
        }
      },
      child: Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          title: Text(
            widget.title,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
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
                              color:
                                  _scratchOpen ? style.primary : style.border,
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
            if (q.subject == 'english')
              ListenableBuilder(
                listenable: AppPrefsService.instance,
                builder: (_, __) {
                  final slow = AppPrefsService.instance.slowEnglish;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () =>
                            AppPrefsService.instance.setSlowEnglish(!slow),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: slow ? style.primary : style.softBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            slow ? '0.75× 慢速' : '1.0× 标准',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: slow ? Colors.white : style.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: _softRule,
              color: style.primary,
            ),
          ),
        ),
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                _scratchOpen
                    ? MediaQuery.sizeOf(context).height *
                        (_scratchExpanded ? 0.80 : 0.60)
                    : 108,
              ),
              children: [
                // 顶部题号与专题信息行（纸书风格，无厚卡片）
                Row(
                  children: [
                    Text(
                      '${_index + 1}'.padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: style.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      ' / ${widget.questions.length}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${q.topic} · ${_qTypeLabel(q.qType)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    GradeSubjectBadge(
                      grade: q.grade,
                      semester: q.semester,
                      subject: q.subject,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(width: 28, height: 2, color: style.primary),
                    const Expanded(
                      child: Divider(
                        height: 1,
                        thickness: 0.9,
                        color: _softRule,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 题干区：英语盲听模式 vs 常规暖纸题干
                if (isBlindActive)
                  _buildBlindListeningHeader(q, style)
                else
                  _buildNormalStemHeader(q, style),

                if (q.svgMarkup != null && q.svgMarkup!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border.symmetric(
                        horizontal: BorderSide(color: _softRule, width: 0.9),
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: SvgPicture.string(
                          q.svgMarkup!,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ],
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
        bottomNavigationBar: !_scratchOpen && (_submitted || _index > 0)
            ? Container(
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
                        if (_index > 0) ...[
                          OutlinedButton.icon(
                            onPressed: () => _goToIndex(_index - 1),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                            ),
                            label: const Text(
                              '上一题',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: _hairline),
                              minimumSize: const Size(100, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton.icon(
                              onPressed: _submitted ? _next : null,
                              icon: Icon(
                                _index + 1 < widget.questions.length
                                    ? Icons.arrow_forward_rounded
                                    : Icons.done_all_rounded,
                                size: 19,
                              ),
                              label: Text(
                                _submitted
                                    ? (_index + 1 < widget.questions.length
                                        ? '下一题（${_index + 2}/${widget.questions.length}）'
                                        : '查看成绩并保存记录')
                                    : '请先完成本题作答',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: style.primary,
                                disabledBackgroundColor: AppColors.surfaceAlt,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildNormalStemHeader(QuestionItem q, SubjectStyle style) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                q.stem,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  height: 1.62,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: '朗读题目',
              visualDensity: VisualDensity.compact,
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
          const SizedBox(height: 6),
          Text(
            q.sourceTag,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF7B7D84),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBlindListeningHeader(QuestionItem q, SubjectStyle style) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: style.softBg.withValues(alpha: 0.45),
        border: Border(left: BorderSide(color: style.primary, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => TtsService.instance.speak(
                  q.audioText ?? q.stem,
                  subject: q.subject,
                ),
                icon: const Icon(Icons.headphones_rounded, size: 18),
                label: const Text(
                  '点击听录音（可重播）',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: style.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    setState(() => _peekTranscript = !_peekTranscript),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  _peekTranscript ? '隐藏原文' : '偷看题干',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _peekTranscript
                ? q.stem
                : '仔细听清音频中的关键词、人物与动作，再从下方选出正确答案；交卷后自动展示完整听力原文。',
            style: TextStyle(
              fontSize: _peekTranscript ? 15.5 : 12.5,
              fontWeight: _peekTranscript ? FontWeight.w700 : FontWeight.w500,
              height: 1.55,
              color: _peekTranscript
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionScreen() {
    final attempts = _orderedAttempts;
    final correctCount = attempts.where((a) => a.isCorrect).length;
    final acc =
        attempts.isEmpty ? 0 : (correctCount / attempts.length * 100).round();
    final wrongAttempts = attempts.where((a) => !a.isCorrect).toList();
    final wrongCount = wrongAttempts.length;
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    final style = SubjectStyle.of(widget.subject);
    final mood = acc >= 80
        ? FoxMood.happy
        : (acc >= 60 ? FoxMood.idle : FoxMood.encourage);
    final headline = acc >= 90
        ? '太出色了！表现稳稳拿高分'
        : (acc >= 75
            ? '完成得不错，继续加油！'
            : '没关系，把错题攻克就是进步');

    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _paper,
        title: const Text('练习小结', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: acc >= 80 ? AppColors.goldSoft : style.softBg,
                ),
                child: Center(child: FoxMascot(mood: mood, size: 84)),
              ),
              const SizedBox(height: 18),
              GradeSubjectBadge(
                grade: widget.grade,
                semester: widget.semester,
                subject: widget.subject,
              ),
              const SizedBox(height: 10),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: style.primary,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: const BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: _hairline, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    _FinishStat(
                      value: '$acc%',
                      label: '正确率',
                      color: acc >= 80
                          ? AppColors.sage
                          : (acc >= 60 ? AppColors.warn : AppColors.bad),
                    ),
                    Container(width: 1, height: 34, color: _hairline),
                    _FinishStat(
                      value: '$correctCount / ${attempts.length}',
                      label: '答对题数',
                      color: style.primary,
                    ),
                    Container(width: 1, height: 34, color: _hairline),
                    _FinishStat(
                      value: '${elapsed}s',
                      label: '本次用时',
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                wrongCount == 0
                    ? '全部答对！本次赢得 +$correctCount 颗星星，已记录到本地学情。'
                    : '本次有 $wrongCount 道错题已自动收入“错题本”，答对 $correctCount 题获得 +$correctCount 颗星。',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 26),
              if (wrongCount > 0) ...[
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => PracticeSessionPage(
                            title: '本组错题重练（$wrongCount 题）',
                            mode: 'wrong_redo',
                            grade: widget.grade,
                            semester: widget.semester,
                            subject: widget.subject,
                            questions:
                                wrongAttempts.map((a) => a.snapshot).toList(),
                            blindListening: widget.blindListening,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    label: Text(
                      '趁热重练本组 $wrongCount 道错题',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.bad,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                height: 46,
                child: wrongCount > 0
                    ? OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: style.primary,
                          side: BorderSide(color: style.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '完成并返回',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      )
                    : FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: style.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '完成并返回',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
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
          const Divider(height: 1, thickness: 0.9, color: _hairline),
          for (var i = 0; i < q.options.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 0.7, color: _softRule),
            _PaperOptionRow(
              optionKey: q.options[i].key,
              text: q.options[i].text,
              submitted: _submitted,
              isSelected: _selectedOption == q.options[i].key,
              isCorrectAnswer:
                  q.answer.toUpperCase() == q.options[i].key.toUpperCase(),
              style: style,
              onTap: () => _submitObjective(q.options[i].key),
            ),
          ],
          const Divider(height: 1, thickness: 0.9, color: _hairline),
        ],
      );
    }

    if (q.qType == 'true_false') {
      return Column(
        children: [
          const Divider(height: 1, thickness: 0.9, color: _hairline),
          _PaperOptionRow(
            optionKey: 'T',
            displayKey: '√',
            text: '正确',
            submitted: _submitted,
            isSelected: _selectedOption.toUpperCase() == 'T',
            isCorrectAnswer: q.answer.toUpperCase() == 'T',
            style: style,
            onTap: () => _submitObjective('T'),
          ),
          const Divider(height: 1, thickness: 0.7, color: _softRule),
          _PaperOptionRow(
            optionKey: 'F',
            displayKey: '×',
            text: '错误',
            submitted: _submitted,
            isSelected: _selectedOption.toUpperCase() == 'F',
            isCorrectAnswer: q.answer.toUpperCase() == 'F',
            style: style,
            onTap: () => _submitObjective('F'),
          ),
          const Divider(height: 1, thickness: 0.9, color: _hairline),
        ],
      );
    }

    if (q.qType == 'fill_blank') {
      final useNumberPad = _isNumericMathFill(q);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _fillController,
            enabled: !_submitted,
            keyboardType: useNumberPad
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : TextInputType.text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              labelText: useNumberPad ? '请输入计算结果（数字）' : '请输入答案',
              filled: true,
              fillColor: const Color(0xFFF3EFE6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: style.primary, width: 1.6),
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
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '提交答案',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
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
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
            decoration: const BoxDecoration(
              color: AppColors.goldSoft,
              border: Border(
                left: BorderSide(color: AppColors.warn, width: 3),
              ),
            ),
            child: const Text(
              '本题为主观表达/应用题，请先在草稿纸上或口头作答，再对照参考答案自评。',
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: Color(0xFF4A330E),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _submitObjective(
                    '（需巩固）',
                    selfGraded: true,
                    forceCorrect: false,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text(
                    '还不会，记错题',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.bad,
                    side: const BorderSide(color: AppColors.badBorder),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(
                    '我会做',
                    style: TextStyle(fontWeight: FontWeight.w800),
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
        ],
      ],
    );
  }

  Widget _buildExplanationPanel(BuildContext context, QuestionItem q) {
    final accent = _isCorrect ? AppColors.sage : AppColors.bad;
    final tint =
        _isCorrect ? const Color(0xFFEEF4F0) : const Color(0xFFF6E9EB);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: tint,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 19,
                color: accent,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _selfGraded
                      ? (_isCorrect ? '已标记为掌握' : '已加入错题本')
                      : (_isCorrect ? '回答正确，思路很清晰！' : '回答有误，已收入错题本'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '参考答案：${_formatAnswer(q, q.answer)}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          if (widget.blindListening &&
              (q.audioText ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  left: BorderSide(color: AppColors.indigo, width: 2.5),
                ),
              ),
              child: Text(
                '听力原文：${q.audioText}',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          if (q.examPoint.isNotEmpty || q.solveMethod.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 9),
              child: Divider(height: 1, thickness: 0.8, color: _hairline),
            ),
            if (q.examPoint.isNotEmpty)
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: '考点  ',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.indigo,
                        fontSize: 12.5,
                      ),
                    ),
                    TextSpan(
                      text: q.examPoint,
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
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
                      text: '方法  ',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.sage,
                        fontSize: 12.5,
                      ),
                    ),
                    TextSpan(
                      text: q.solveMethod,
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (q.verticalCalc.isNotEmpty)
            VerticalCalcBox(verticalText: q.verticalCalc),
          if (q.explanationSteps.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: 10, bottom: 5),
              child: Text(
                '解析步骤',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            for (var i = 0; i < q.explanationSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${i + 1}. ${q.explanationSteps[i]}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.58,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
          ],
          if (q.keyPoint.isNotEmpty &&
              q.keyPoint != q.solveMethod &&
              !q.keyPoint.startsWith('听力原文：')) ...[
            const SizedBox(height: 6),
            Text(
              '要点：${q.keyPoint}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.48,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaperOptionRow extends StatelessWidget {
  const _PaperOptionRow({
    required this.optionKey,
    this.displayKey,
    required this.text,
    required this.submitted,
    required this.isSelected,
    required this.isCorrectAnswer,
    required this.style,
    required this.onTap,
  });

  final String optionKey;
  final String? displayKey;
  final String text;
  final bool submitted;
  final bool isSelected;
  final bool isCorrectAnswer;
  final SubjectStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.transparent;
    Color barColor = Colors.transparent;
    Color fg = AppColors.textPrimary;
    Color badgeBg = style.softBg;
    Color badgeFg = style.primary;

    if (submitted) {
      if (isCorrectAnswer) {
        bg = const Color(0xFFE7F2EC);
        barColor = AppColors.sage;
        fg = AppColors.sage;
        badgeBg = AppColors.sage;
        badgeFg = Colors.white;
      } else if (isSelected) {
        bg = const Color(0xFFF6E6E8);
        barColor = AppColors.bad;
        fg = AppColors.bad;
        badgeBg = AppColors.bad;
        badgeFg = Colors.white;
      }
    }

    return InkWell(
      onTap: submitted ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          border: Border(left: BorderSide(color: barColor, width: 3)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  displayKey ?? optionKey,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: badgeFg,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      submitted && (isCorrectAnswer || isSelected)
                          ? FontWeight.w700
                          : FontWeight.w500,
                  height: 1.48,
                  color: fg,
                ),
              ),
            ),
            if (submitted && (isCorrectAnswer || isSelected))
              Icon(
                isCorrectAnswer
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                size: 19,
                color: fg,
              ),
          ],
        ),
      ),
    );
  }
}

class _FinishStat extends StatelessWidget {
  const _FinishStat({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
