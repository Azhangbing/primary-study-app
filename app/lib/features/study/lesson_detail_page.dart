import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/db/local_db.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/study_models.dart';
import '../practice/practice_session_page.dart';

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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final kps = widget.node.nodeType == 'unit'
        ? await LocalDb.instance.getKnowledgePointsByUnit(widget.node.id)
        : await LocalDb.instance.getKnowledgePointsByNode(widget.node.id);
    final qs = await LocalDb.instance.getQuestions(
      unitOrNodeId: widget.node.id,
      shuffle: false,
    );
    if (mounted) {
      setState(() {
        _kps = kps;
        _lessonQuestions = qs;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = SubjectStyle.of(widget.node.subject);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.node.title),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _kps.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.menu_book_rounded, size: 56, color: cs.outline),
                        const SizedBox(height: 12),
                        Text(
                          '本课知识点讲解正在补充中',
                          style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        const Text('后续可通过“设置 → 更新云端题库”直接拉取最新讲解与题目。'),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          GradeSubjectBadge(
                            grade: widget.node.grade,
                            semester: widget.node.semester,
                            subject: widget.node.subject,
                          ),
                          if (widget.node.subtitle.isNotEmpty)
                            Text(
                              widget.node.subtitle,
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final kp in _kps) _KnowledgePointCard(kp: kp),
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
                          title: '${widget.node.title} · 专项练习',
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
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _KnowledgePointCard extends StatelessWidget {
  const _KnowledgePointCard({required this.kp});
  final KnowledgePoint kp;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    kp.title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: '朗读摘要',
                  icon: const Icon(Icons.volume_up_rounded, size: 20),
                  onPressed: () => TtsService.instance.speak(
                    '${kp.title}。${kp.summary}',
                    subject: kp.subject,
                  ),
                ),
              ],
            ),
            if (kp.tags.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final t in kp.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(fontSize: 11, color: cs.onPrimaryContainer),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (kp.summary.isNotEmpty) ...[
              Text(kp.summary, style: const TextStyle(fontSize: 14, height: 1.5)),
              const SizedBox(height: 12),
            ],
            for (final block in kp.blocks) _buildBlock(context, block, kp.subject),
          ],
        ),
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    Map<String, dynamic> block,
    String subject,
  ) {
    final cs = Theme.of(context).colorScheme;
    final type = '${block['type'] ?? ''}';

    switch (type) {
      case 'concept':
        return _BoxBlock(
          color: cs.primaryContainer.withValues(alpha: 0.35),
          icon: Icons.lightbulb_outline_rounded,
          iconColor: cs.primary,
          title: '${block['title'] ?? '核心概念'}',
          child: Text('${block['text'] ?? ''}', style: const TextStyle(height: 1.6)),
        );
      case 'tip':
        return _BoxBlock(
          color: Colors.teal.withValues(alpha: 0.09),
          icon: Icons.auto_awesome_rounded,
          iconColor: Colors.teal.shade700,
          title: '记忆技巧',
          child: Text('${block['text'] ?? ''}', style: const TextStyle(height: 1.6)),
        );
      case 'pitfall':
        return _BoxBlock(
          color: Colors.amber.withValues(alpha: 0.14),
          icon: Icons.warning_amber_rounded,
          iconColor: Colors.orange.shade800,
          title: '易错提醒',
          child: Text('${block['text'] ?? ''}', style: const TextStyle(height: 1.6)),
        );
      case 'example':
        final steps = (block['steps'] as List? ?? const []).map((e) => '$e').toList();
        return _BoxBlock(
          color: cs.secondaryContainer.withValues(alpha: 0.4),
          icon: Icons.fact_check_outlined,
          iconColor: cs.secondary,
          title: '典型例题',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${block['stem'] ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.w600, height: 1.5),
              ),
              const SizedBox(height: 6),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('${i + 1}. ${steps[i]}',
                      style: const TextStyle(fontSize: 13, height: 1.5)),
                ),
              if (block['answer'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  '答案：${block['answer']}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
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
          color: cs.surfaceContainerLow,
          icon: Icons.translate_rounded,
          iconColor: cs.primary,
          title: subject == 'english' ? '核心词汇（点击喇叭听读音）' : '重点生词',
          child: Column(
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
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
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                if (item['phonetic'] != null)
                                  Text(
                                    '${item['phonetic']}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                Text(
                                  '${item['meaning'] ?? ''}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                            if (item['example'] != null)
                              Text(
                                '${item['example']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.volume_up_outlined, size: 18),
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
        final lines = (block['lines'] as List? ?? const []).map((e) => '$e').toList();
        return _BoxBlock(
          color: const Color(0xFFFFF8EC),
          icon: Icons.menu_book_rounded,
          iconColor: Colors.brown.shade600,
          title: '${block['title'] ?? ''}  ${block['author'] ?? ''}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in lines)
                Text(line, style: const TextStyle(fontSize: 15, height: 1.7)),
              if (block['note'] != null) ...[
                const Divider(height: 14),
                Text(
                  '注释与主旨：${block['note']}',
                  style: TextStyle(fontSize: 13, color: Colors.brown.shade800),
                ),
              ],
            ],
          ),
        );
      case 'svg':
        final svg = '${block['svg'] ?? ''}';
        return _BoxBlock(
          color: cs.surfaceContainerLow,
          icon: Icons.category_outlined,
          iconColor: cs.primary,
          title: '${block['title'] ?? '图解'}',
          child: Center(
            child: svg.isEmpty
                ? const SizedBox.shrink()
                : SvgPicture.string(svg, width: 320, fit: BoxFit.contain),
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
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
  });

  final Color color;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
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
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
