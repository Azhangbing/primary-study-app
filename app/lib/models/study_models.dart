import 'dart:convert';

enum SubjectType {
  chinese('chinese', '语文'),
  math('math', '数学'),
  english('english', '英语');

  const SubjectType(this.code, this.label);
  final String code;
  final String label;

  static SubjectType fromCode(String code) {
    return SubjectType.values.firstWhere(
      (s) => s.code == code,
      orElse: () => SubjectType.math,
    );
  }
}

class CurriculumNode {
  const CurriculumNode({
    required this.id,
    required this.editionId,
    required this.grade,
    required this.semester,
    required this.subject,
    required this.parentId,
    required this.nodeType,
    required this.title,
    required this.subtitle,
    required this.sortOrder,
  });

  final String id;
  final String editionId;
  final int grade;
  final String semester;
  final String subject;
  final String? parentId;
  final String nodeType;
  final String title;
  final String subtitle;
  final int sortOrder;

  factory CurriculumNode.fromMap(Map<String, dynamic> map) => CurriculumNode(
        id: map['id'] as String,
        editionId: map['edition_id'] as String,
        grade: (map['grade'] as num).toInt(),
        semester: map['semester'] as String,
        subject: map['subject'] as String,
        parentId: map['parent_id'] as String?,
        nodeType: map['node_type'] as String,
        title: map['title'] as String,
        subtitle: (map['subtitle'] ?? '') as String,
        sortOrder: ((map['sort_order'] ?? 0) as num).toInt(),
      );

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'edition_id': editionId,
        'grade': grade,
        'semester': semester,
        'subject': subject,
        'parent_id': parentId,
        'node_type': nodeType,
        'title': title,
        'subtitle': subtitle,
        'sort_order': sortOrder,
      };
}

class KnowledgePoint {
  const KnowledgePoint({
    required this.id,
    required this.editionId,
    required this.nodeId,
    required this.grade,
    required this.semester,
    required this.subject,
    required this.title,
    required this.summary,
    required this.difficulty,
    required this.tags,
    required this.blocks,
  });

  final String id;
  final String editionId;
  final String nodeId;
  final int grade;
  final String semester;
  final String subject;
  final String title;
  final String summary;
  final int difficulty;
  final List<String> tags;
  final List<Map<String, dynamic>> blocks;

  factory KnowledgePoint.fromJson(Map<String, dynamic> map) => KnowledgePoint(
        id: map['id'] as String,
        editionId: map['edition_id'] as String,
        nodeId: map['node_id'] as String,
        grade: (map['grade'] as num).toInt(),
        semester: map['semester'] as String,
        subject: map['subject'] as String,
        title: map['title'] as String,
        summary: (map['summary'] ?? '') as String,
        difficulty: ((map['difficulty'] ?? 1) as num).toInt(),
        tags: (map['tags'] as List? ?? const []).map((e) => '$e').toList(),
        blocks: (map['blocks'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );

  factory KnowledgePoint.fromDbMap(Map<String, dynamic> map) => KnowledgePoint(
        id: map['id'] as String,
        editionId: map['edition_id'] as String,
        nodeId: map['node_id'] as String,
        grade: (map['grade'] as num).toInt(),
        semester: map['semester'] as String,
        subject: map['subject'] as String,
        title: map['title'] as String,
        summary: (map['summary'] ?? '') as String,
        difficulty: ((map['difficulty'] ?? 1) as num).toInt(),
        tags: (jsonDecode((map['tags_json'] ?? '[]') as String) as List)
            .map((e) => '$e')
            .toList(),
        blocks: (jsonDecode((map['blocks_json'] ?? '[]') as String) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'edition_id': editionId,
        'node_id': nodeId,
        'grade': grade,
        'semester': semester,
        'subject': subject,
        'title': title,
        'summary': summary,
        'difficulty': difficulty,
        'tags_json': jsonEncode(tags),
        'blocks_json': jsonEncode(blocks),
      };
}

class QuestionOption {
  const QuestionOption({required this.key, required this.text});
  final String key;
  final String text;

  factory QuestionOption.fromMap(Map<String, dynamic> m) =>
      QuestionOption(key: '${m['key']}', text: '${m['text']}');

  Map<String, dynamic> toMap() => {'key': key, 'text': text};
}

class QuestionItem {
  const QuestionItem({
    required this.id,
    required this.editionId,
    required this.nodeId,
    required this.grade,
    required this.semester,
    required this.subject,
    this.topic = '综合',
    required this.knowledgePointIds,
    required this.qType,
    required this.difficulty,
    required this.sourceTag,
    required this.stem,
    required this.media,
    required this.options,
    required this.answer,
    required this.answerAliases,
    required this.explanation,
    required this.verifiedBy,
  });

  final String id;
  final String editionId;
  final String nodeId;
  final int grade;
  final String semester;
  final String subject;
  final String topic;
  final List<String> knowledgePointIds;
  final String qType; // single_choice / true_false / fill_blank / short_answer
  final int difficulty;
  final String sourceTag;
  final String stem;
  final Map<String, dynamic> media;
  final List<QuestionOption> options;
  final String answer;
  final List<String> answerAliases;
  final Map<String, dynamic> explanation;
  final String verifiedBy;

  String? get svgMarkup => media['svg'] as String?;
  String? get audioText => media['audio_text'] as String?;
  List<String> get explanationSteps =>
      (explanation['steps'] as List? ?? const []).map((e) => '$e').toList();
  String get keyPoint => (explanation['key_point'] ?? '') as String;
  String get verticalCalc => (explanation['vertical'] ?? '') as String;
  String get examPoint => (explanation['exam_point'] ?? '') as String;
  String get solveMethod => (explanation['method'] ?? '') as String;

  bool checkAnswer(String rawInput) {
    final normalized = _norm(rawInput);
    if (normalized.isEmpty) return false;
    if (normalized == _norm(answer)) return true;
    for (final alias in answerAliases) {
      if (normalized == _norm(alias)) return true;
    }
    return false;
  }

  static String _norm(String s) => s
      .trim()
      .toLowerCase()
      .replaceAll('，', ',')
      .replaceAll('。', '')
      .replaceAll(' ', '')
      .replaceAll(',', '');

  Map<String, dynamic> toSnapshot() => {
        'id': id,
        'edition_id': editionId,
        'node_id': nodeId,
        'grade': grade,
        'semester': semester,
        'subject': subject,
        'topic': topic,
        'knowledge_point_ids': knowledgePointIds,
        'q_type': qType,
        'difficulty': difficulty,
        'source_tag': sourceTag,
        'stem': stem,
        'media': media,
        'options': options.map((e) => e.toMap()).toList(),
        'answer': answer,
        'answer_aliases': answerAliases,
        'explanation': explanation,
        'verified_by': verifiedBy,
      };

  factory QuestionItem.fromJson(Map<String, dynamic> map) => QuestionItem(
        id: map['id'] as String,
        editionId: (map['edition_id'] ?? 'renjiao_2026_math') as String,
        nodeId: (map['node_id'] ?? '') as String,
        grade: ((map['grade'] ?? 4) as num).toInt(),
        semester: (map['semester'] ?? 'up') as String,
        subject: map['subject'] as String,
        topic: (map['topic'] ?? '综合') as String,
        knowledgePointIds: (map['knowledge_point_ids'] as List? ?? const [])
            .map((e) => '$e')
            .toList(),
        qType: map['q_type'] as String,
        difficulty: ((map['difficulty'] ?? 1) as num).toInt(),
        sourceTag: (map['source_tag'] ?? '') as String,
        stem: map['stem'] as String,
        media: Map<String, dynamic>.from(map['media'] as Map? ?? const {}),
        options: (map['options'] as List? ?? const [])
            .map((e) => QuestionOption.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        answer: '${map['answer']}',
        answerAliases: (map['answer_aliases'] as List? ?? const [])
            .map((e) => '$e')
            .toList(),
        explanation:
            Map<String, dynamic>.from(map['explanation'] as Map? ?? const {}),
        verifiedBy: (map['verified_by'] ?? 'manual') as String,
      );

  factory QuestionItem.fromDbMap(Map<String, dynamic> map) => QuestionItem(
        id: map['id'] as String,
        editionId: map['edition_id'] as String,
        nodeId: map['node_id'] as String,
        grade: (map['grade'] as num).toInt(),
        semester: map['semester'] as String,
        subject: map['subject'] as String,
        topic: (map['topic'] ?? '综合') as String,
        knowledgePointIds:
            (jsonDecode((map['kp_ids_json'] ?? '[]') as String) as List)
                .map((e) => '$e')
                .toList(),
        qType: map['q_type'] as String,
        difficulty: ((map['difficulty'] ?? 1) as num).toInt(),
        sourceTag: (map['source_tag'] ?? '') as String,
        stem: map['stem'] as String,
        media: Map<String, dynamic>.from(
          jsonDecode((map['media_json'] ?? '{}') as String) as Map,
        ),
        options: (jsonDecode((map['options_json'] ?? '[]') as String) as List)
            .map((e) => QuestionOption.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        answer: map['answer'] as String,
        answerAliases:
            (jsonDecode((map['aliases_json'] ?? '[]') as String) as List)
                .map((e) => '$e')
                .toList(),
        explanation: Map<String, dynamic>.from(
          jsonDecode((map['explanation_json'] ?? '{}') as String) as Map,
        ),
        verifiedBy: (map['verified_by'] ?? 'manual') as String,
      );

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'edition_id': editionId,
        'node_id': nodeId,
        'grade': grade,
        'semester': semester,
        'subject': subject,
        'topic': topic,
        'kp_ids_json': jsonEncode(knowledgePointIds),
        'q_type': qType,
        'difficulty': difficulty,
        'source_tag': sourceTag,
        'stem': stem,
        'media_json': jsonEncode(media),
        'options_json': jsonEncode(options.map((e) => e.toMap()).toList()),
        'answer': answer,
        'aliases_json': jsonEncode(answerAliases),
        'explanation_json': jsonEncode(explanation),
        'verified_by': verifiedBy,
      };
}

class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.mode,
    required this.grade,
    required this.semester,
    required this.subject,
    required this.title,
    required this.totalCount,
    required this.correctCount,
    required this.durationSec,
    required this.startedAt,
    required this.finishedAt,
    this.synced = false,
  });

  final String id;
  final String mode;
  final int grade;
  final String semester;
  final String subject;
  final String title;
  final int totalCount;
  final int correctCount;
  final int durationSec;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final bool synced;

  double get accuracy => totalCount == 0 ? 0 : correctCount / totalCount;

  factory PracticeSession.fromDbMap(Map<String, dynamic> map) => PracticeSession(
        id: map['id'] as String,
        mode: map['mode'] as String,
        grade: (map['grade'] as num).toInt(),
        semester: map['semester'] as String,
        subject: map['subject'] as String,
        title: map['title'] as String,
        totalCount: (map['total_count'] as num).toInt(),
        correctCount: (map['correct_count'] as num).toInt(),
        durationSec: (map['duration_sec'] as num).toInt(),
        startedAt: DateTime.parse(map['started_at'] as String),
        finishedAt: map['finished_at'] == null
            ? null
            : DateTime.parse(map['finished_at'] as String),
        synced: (map['synced'] ?? 0) == 1,
      );
}

class PracticeAttempt {
  const PracticeAttempt({
    required this.id,
    required this.sessionId,
    required this.questionId,
    required this.subject,
    required this.grade,
    required this.userAnswer,
    required this.isCorrect,
    required this.selfGraded,
    required this.snapshot,
    required this.answeredAt,
  });

  final String id;
  final String sessionId;
  final String questionId;
  final String subject;
  final int grade;
  final String userAnswer;
  final bool isCorrect;
  final bool selfGraded;
  final QuestionItem snapshot;
  final DateTime answeredAt;

  factory PracticeAttempt.fromDbMap(Map<String, dynamic> map) => PracticeAttempt(
        id: map['id'] as String,
        sessionId: map['session_id'] as String,
        questionId: map['question_id'] as String,
        subject: map['subject'] as String,
        grade: (map['grade'] as num).toInt(),
        userAnswer: map['user_answer'] as String,
        isCorrect: (map['is_correct'] as num).toInt() == 1,
        selfGraded: (map['self_graded'] as num).toInt() == 1,
        snapshot: QuestionItem.fromJson(
          Map<String, dynamic>.from(
            jsonDecode(map['snapshot_json'] as String) as Map,
          ),
        ),
        answeredAt: DateTime.parse(map['answered_at'] as String),
      );
}

class WrongBookEntry {
  const WrongBookEntry({
    required this.questionId,
    required this.subject,
    required this.grade,
    required this.wrongCount,
    required this.consecutiveCorrect,
    required this.mastered,
    required this.lastWrongAt,
    required this.nextReviewAt,
    required this.snapshot,
  });

  final String questionId;
  final String subject;
  final int grade;
  final int wrongCount;
  final int consecutiveCorrect;
  final bool mastered;
  final DateTime lastWrongAt;
  final DateTime? nextReviewAt;
  final QuestionItem snapshot;

  factory WrongBookEntry.fromDbMap(Map<String, dynamic> map) => WrongBookEntry(
        questionId: map['question_id'] as String,
        subject: map['subject'] as String,
        grade: (map['grade'] as num).toInt(),
        wrongCount: (map['wrong_count'] as num).toInt(),
        consecutiveCorrect: (map['consecutive_correct'] as num).toInt(),
        mastered: (map['mastered'] as num).toInt() == 1,
        lastWrongAt: DateTime.parse(map['last_wrong_at'] as String),
        nextReviewAt: map['next_review_at'] == null
            ? null
            : DateTime.parse(map['next_review_at'] as String),
        snapshot: QuestionItem.fromJson(
          Map<String, dynamic>.from(
            jsonDecode(map['snapshot_json'] as String) as Map,
          ),
        ),
      );
}
