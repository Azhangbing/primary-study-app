import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/supabase_sync_service.dart';
import '../../core/services/tts_service.dart';
import '../../models/study_models.dart';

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
  final DateTime _startedAt = DateTime.now();
  final String _sessionId = 'sess_${DateTime.now().microsecondsSinceEpoch}';

  int _index = 0;
  String _selectedOption = '';
  bool _submitted = false;
  bool _isCorrect = false;
  bool _selfGraded = false;
  bool _finished = false;
  final List<PracticeAttempt> _attempts = [];

  QuestionItem get _current => widget.questions[_index];

  @override
  void dispose() {
    _fillController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _submitObjective(String answer, {bool selfGraded = false, bool? forceCorrect}) {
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
      // 静默尝试云端备份（失败不影响本地保存）
      SupabaseSyncService.instance.pushStudyProgress();
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
      return Scaffold(
        appBar: AppBar(title: const Text('练习完成')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  acc >= 80 ? Icons.emoji_events_rounded : Icons.thumb_up_rounded,
                  size: 72,
                  color: acc >= 80 ? Colors.amber.shade700 : cs.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  '得分：$correctCount / ${_attempts.length}（$acc%）',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  wrongCount == 0
                      ? '太棒了！全部答对，继续保持！'
                      : '本次有 $wrongCount 道题已自动收入“错题本”，方便后续复习重做。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(minimumSize: const Size(200, 46)),
                  child: const Text('完成并返回'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = _current;
    final progress = (_index + 1) / widget.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 16),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: progress),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Row(
            children: [
              Text(
                '第 ${_index + 1} / ${widget.questions.length} 题',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _qTypeLabel(q.qType),
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const Spacer(),
              if (q.sourceTag.isNotEmpty)
                Flexible(
                  child: Text(
                    q.sourceTag,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ),
              IconButton(
                tooltip: '朗读题目',
                icon: const Icon(Icons.volume_up_rounded),
                onPressed: () => TtsService.instance.speak(
                  q.audioText ?? q.stem,
                  subject: q.subject,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: cs.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.stem,
                    style: const TextStyle(fontSize: 17, height: 1.55),
                  ),
                  if (q.svgMarkup != null && q.svgMarkup!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: SvgPicture.string(
                        q.svgMarkup!,
                        width: 300,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildAnswerArea(context, q),
          if (_submitted) ...[
            const SizedBox(height: 18),
            _buildExplanationPanel(context, q),
          ],
        ],
      ),
      bottomNavigationBar: _submitted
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
                    _index + 1 < widget.questions.length ? '下一题' : '查看成绩并保存记录',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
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

  Widget _buildAnswerArea(BuildContext context, QuestionItem q) {
    final cs = Theme.of(context).colorScheme;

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
              padding: const EdgeInsets.only(right: 8),
              child: _OptionTile(
                optionKey: 'T',
                text: '正确（√）',
                submitted: _submitted,
                isSelected: _selectedOption == 'T',
                isCorrectAnswer: q.answer == 'T',
                onTap: () => _submitObjective('T'),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _OptionTile(
                optionKey: 'F',
                text: '错误（×）',
                submitted: _submitted,
                isSelected: _selectedOption == 'F',
                isCorrectAnswer: q.answer == 'F',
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
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
              child: const Text('提交答案'),
            ),
        ],
      );
    }

    // short_answer：展示参考答案 + 自评掌握情况
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_submitted) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '本题为主观表达/应用题，请先在草稿纸上或口头作答，再对照参考答案自评。',
              style: TextStyle(fontSize: 13, height: 1.5),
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
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildExplanationPanel(BuildContext context, QuestionItem q) {
    final bg = _isCorrect
        ? Colors.green.withValues(alpha: 0.1)
        : Colors.red.withValues(alpha: 0.08);
    final accent = _isCorrect ? Colors.green.shade800 : Colors.red.shade700;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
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
                    : (_isCorrect ? '回答正确！' : '回答有误，已收入错题本'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '参考答案：${q.qType == 'true_false' ? (q.answer == 'T' ? '正确（√）' : '错误（×）') : q.answer}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          if (q.explanationSteps.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('解析步骤：', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            for (var i = 0; i < q.explanationSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${i + 1}. ${q.explanationSteps[i]}',
                  style: const TextStyle(fontSize: 13.5, height: 1.5),
                ),
              ),
          ],
          if (q.keyPoint.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '考点提示：${q.keyPoint}',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    required this.onTap,
  });

  final String optionKey;
  final String text;
  final bool submitted;
  final bool isSelected;
  final bool isCorrectAnswer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Color border = cs.outlineVariant;
    Color bg = cs.surfaceContainerLowest;
    Color? badgeColor;

    if (submitted) {
      if (isCorrectAnswer) {
        border = Colors.green;
        bg = Colors.green.withValues(alpha: 0.12);
        badgeColor = Colors.green;
      } else if (isSelected) {
        border = Colors.red;
        bg = Colors.red.withValues(alpha: 0.1);
        badgeColor = Colors.red;
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: submitted ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: submitted && (isCorrectAnswer || isSelected) ? 1.8 : 1),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: badgeColor ?? cs.surfaceContainerHighest,
                child: Text(
                  optionKey,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: badgeColor != null ? Colors.white : cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text, style: const TextStyle(fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
