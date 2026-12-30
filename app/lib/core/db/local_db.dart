import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/study_models.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'primary_study.db');
    _db = await openDatabase(
      path,
      version: 7,
      onCreate: (database, version) async {
        await _createTables(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        // v3 新增 questions.topic 专题分类字段；安全迁移并保留全部历史与错题
        if (oldVersion < 3) {
          try {
            await database.execute(
              "ALTER TABLE questions ADD COLUMN topic TEXT NOT NULL DEFAULT '综合'",
            );
          } catch (_) {
            // 列已存在时忽略
          }
        }
        // v4 新增 lesson_progress 表（记录已学课时与最近学习节点）
        if (oldVersion < 4) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS lesson_progress (
              node_id TEXT PRIMARY KEY,
              subject TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'doing',
              stars INTEGER NOT NULL DEFAULT 0,
              last_viewed_at TEXT NOT NULL
            )
          ''');
        }
        await _syncSeedFromBundle(database);
      },
    );
    await _seedIfEmpty(_db!);
    return _db!;
  }

  Future<void> _createTables(Database database) async {
    await database.execute('''
      CREATE TABLE curriculum_nodes (
        id TEXT PRIMARY KEY,
        edition_id TEXT NOT NULL,
        grade INTEGER NOT NULL,
        semester TEXT NOT NULL,
        subject TEXT NOT NULL,
        parent_id TEXT,
        node_type TEXT NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE knowledge_points (
        id TEXT PRIMARY KEY,
        edition_id TEXT NOT NULL,
        node_id TEXT NOT NULL,
        grade INTEGER NOT NULL,
        semester TEXT NOT NULL,
        subject TEXT NOT NULL,
        title TEXT NOT NULL,
        summary TEXT,
        difficulty INTEGER NOT NULL DEFAULT 1,
        tags_json TEXT NOT NULL DEFAULT '[]',
        blocks_json TEXT NOT NULL DEFAULT '[]'
      )
    ''');
    await database.execute('''
      CREATE TABLE questions (
        id TEXT PRIMARY KEY,
        edition_id TEXT NOT NULL,
        node_id TEXT NOT NULL,
        grade INTEGER NOT NULL,
        semester TEXT NOT NULL,
        subject TEXT NOT NULL,
        topic TEXT NOT NULL DEFAULT '综合',
        kp_ids_json TEXT NOT NULL DEFAULT '[]',
        q_type TEXT NOT NULL,
        difficulty INTEGER NOT NULL DEFAULT 1,
        source_tag TEXT,
        stem TEXT NOT NULL,
        media_json TEXT NOT NULL DEFAULT '{}',
        options_json TEXT NOT NULL DEFAULT '[]',
        answer TEXT NOT NULL,
        aliases_json TEXT NOT NULL DEFAULT '[]',
        explanation_json TEXT NOT NULL DEFAULT '{}',
        verified_by TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE practice_sessions (
        id TEXT PRIMARY KEY,
        mode TEXT NOT NULL,
        grade INTEGER NOT NULL,
        semester TEXT NOT NULL,
        subject TEXT NOT NULL,
        title TEXT NOT NULL,
        total_count INTEGER NOT NULL DEFAULT 0,
        correct_count INTEGER NOT NULL DEFAULT 0,
        duration_sec INTEGER NOT NULL DEFAULT 0,
        started_at TEXT NOT NULL,
        finished_at TEXT,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE practice_attempts (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        subject TEXT NOT NULL,
        grade INTEGER NOT NULL,
        user_answer TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        self_graded INTEGER NOT NULL DEFAULT 0,
        snapshot_json TEXT NOT NULL,
        answered_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE wrong_book (
        question_id TEXT PRIMARY KEY,
        subject TEXT NOT NULL,
        grade INTEGER NOT NULL,
        wrong_count INTEGER NOT NULL DEFAULT 1,
        consecutive_correct INTEGER NOT NULL DEFAULT 0,
        mastered INTEGER NOT NULL DEFAULT 0,
        last_wrong_at TEXT NOT NULL,
        next_review_at TEXT,
        snapshot_json TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS lesson_progress (
        node_id TEXT PRIMARY KEY,
        subject TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'doing',
        stars INTEGER NOT NULL DEFAULT 0,
        last_viewed_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedIfEmpty(Database database) async {
    final count = Sqflite.firstIntValue(
          await database.rawQuery('SELECT COUNT(*) FROM curriculum_nodes'),
        ) ??
        0;
    if (count > 0) return;
    await _syncSeedFromBundle(database);
  }

  Future<void> _syncSeedFromBundle(Database database) async {
    final raw = await rootBundle.loadString('assets/seed/seed_g4a.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final batch = database.batch();

    // 仅刷新 3 张公开教学内容表（清掉已去重的旧题目），100% 保留个人学习记录与错题本
    batch.delete('curriculum_nodes');
    batch.delete('knowledge_points');
    batch.delete('questions');

    for (final item in (data['curriculum_nodes'] as List)) {
      batch.insert(
        'curriculum_nodes',
        CurriculumNode.fromMap(Map<String, dynamic>.from(item as Map)).toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final item in (data['knowledge_points'] as List)) {
      batch.insert(
        'knowledge_points',
        KnowledgePoint.fromJson(Map<String, dynamic>.from(item as Map)).toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    for (final item in (data['questions'] as List)) {
      batch.insert(
        'questions',
        QuestionItem.fromJson(Map<String, dynamic>.from(item as Map)).toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertRemoteContent({
    required List<CurriculumNode> nodes,
    required List<KnowledgePoint> kps,
    required List<QuestionItem> questions,
  }) async {
    final database = await db;
    final batch = database.batch();
    for (final n in nodes) {
      batch.insert('curriculum_nodes', n.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final kp in kps) {
      batch.insert('knowledge_points', kp.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final q in questions) {
      batch.insert('questions', q.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<CurriculumNode>> getCurriculumNodes({
    required int grade,
    required String semester,
    required String subject,
  }) async {
    final database = await db;
    final rows = await database.query(
      'curriculum_nodes',
      where: 'grade = ? AND semester = ? AND subject = ?',
      whereArgs: [grade, semester, subject],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(CurriculumNode.fromMap).toList();
  }

  Future<List<KnowledgePoint>> getKnowledgePointsByNode(String nodeId) async {
    final database = await db;
    final rows = await database.query(
      'knowledge_points',
      where: 'node_id = ?',
      whereArgs: [nodeId],
      orderBy: 'id ASC',
    );
    return rows.map(KnowledgePoint.fromDbMap).toList();
  }

  Future<List<KnowledgePoint>> getKnowledgePointsByUnit(String unitId) async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT kp.* FROM knowledge_points kp
      LEFT JOIN curriculum_nodes cn ON kp.node_id = cn.id
      WHERE kp.node_id = ? OR cn.parent_id = ?
      ORDER BY cn.sort_order ASC, kp.id ASC
    ''', [unitId, unitId]);
    return rows.map(KnowledgePoint.fromDbMap).toList();
  }

  Future<List<QuestionItem>> getQuestions({
    int? grade,
    String? semester,
    String? subject,
    String? topic,
    String? unitOrNodeId,
    int? difficulty,
    int? limit,
    bool shuffle = true,
  }) async {
    final database = await db;
    final where = <String>[];
    final args = <Object?>[];

    if (grade != null) {
      where.add('q.grade = ?');
      args.add(grade);
    }
    if (semester != null) {
      where.add('q.semester = ?');
      args.add(semester);
    }
    if (subject != null && subject != 'all') {
      where.add('q.subject = ?');
      args.add(subject);
    }
    if (topic != null && topic.isNotEmpty && topic != '全部专题') {
      where.add('q.topic = ?');
      args.add(topic);
    }
    if (difficulty != null && difficulty > 0) {
      where.add('q.difficulty = ?');
      args.add(difficulty);
    }
    if (unitOrNodeId != null) {
      where.add('(q.node_id = ? OR cn.parent_id = ?)');
      args.add(unitOrNodeId);
      args.add(unitOrNodeId);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await database.rawQuery('''
      SELECT q.* FROM questions q
      LEFT JOIN curriculum_nodes cn ON q.node_id = cn.id
      $whereClause
      ORDER BY q.id ASC
    ''', args);

    final list = rows.map(QuestionItem.fromDbMap).toList();
    if (shuffle) list.shuffle();
    if (limit != null && list.length > limit) {
      return list.sublist(0, limit);
    }
    return list;
  }

  Future<Map<String, int>> getQuestionCountByNode() async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT node_id, COUNT(*) AS cnt FROM questions GROUP BY node_id
    ''');
    return {
      for (final r in rows)
        r['node_id'] as String: (r['cnt'] as num).toInt(),
    };
  }

  Future<Map<String, int>> getKpCountByNode() async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT node_id, COUNT(*) AS cnt FROM knowledge_points GROUP BY node_id
    ''');
    return {
      for (final r in rows)
        r['node_id'] as String: (r['cnt'] as num).toInt(),
    };
  }

  Future<Map<String, int>> getQuestionCountBySubject({
    required int grade,
    required String semester,
  }) async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT subject, COUNT(*) AS cnt FROM questions
      WHERE grade = ? AND semester = ?
      GROUP BY subject
    ''', [grade, semester]);
    return {
      for (final r in rows)
        r['subject'] as String: (r['cnt'] as num).toInt(),
    };
  }

  Future<List<({String topic, int count})>> getTopicsBySubject({
    required int grade,
    required String semester,
    required String subject,
  }) async {
    final database = await db;
    final rows = subject == 'all'
        ? await database.rawQuery('''
            SELECT topic, COUNT(*) AS cnt FROM questions
            WHERE grade = ? AND semester = ?
            GROUP BY topic
            ORDER BY cnt DESC, topic ASC
          ''', [grade, semester])
        : await database.rawQuery('''
            SELECT topic, COUNT(*) AS cnt FROM questions
            WHERE grade = ? AND semester = ? AND subject = ?
            GROUP BY topic
            ORDER BY cnt DESC, topic ASC
          ''', [grade, semester, subject]);
    return [
      for (final r in rows)
        (
          topic: (r['topic'] ?? '综合') as String,
          count: (r['cnt'] as num).toInt(),
        ),
    ];
  }

  Future<void> savePracticeResult({
    required PracticeSession session,
    required List<PracticeAttempt> attempts,
  }) async {
    final database = await db;
    final batch = database.batch();
    batch.insert(
      'practice_sessions',
      {
        'id': session.id,
        'mode': session.mode,
        'grade': session.grade,
        'semester': session.semester,
        'subject': session.subject,
        'title': session.title,
        'total_count': session.totalCount,
        'correct_count': session.correctCount,
        'duration_sec': session.durationSec,
        'started_at': session.startedAt.toIso8601String(),
        'finished_at': session.finishedAt?.toIso8601String(),
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    for (final a in attempts) {
      batch.insert(
        'practice_attempts',
        {
          'id': a.id,
          'session_id': a.sessionId,
          'question_id': a.questionId,
          'subject': a.subject,
          'grade': a.grade,
          'user_answer': a.userAnswer,
          'is_correct': a.isCorrect ? 1 : 0,
          'self_graded': a.selfGraded ? 1 : 0,
          'snapshot_json': jsonEncode(a.snapshot.toSnapshot()),
          'answered_at': a.answeredAt.toIso8601String(),
          'synced': 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);

    // 更新错题本（间隔复习节奏：1→2→4→7→15 天）
    for (final a in attempts) {
      final existing = await database.query(
        'wrong_book',
        where: 'question_id = ?',
        whereArgs: [a.questionId],
        limit: 1,
      );
      if (!a.isCorrect) {
        final now = DateTime.now();
        final wrongCount = existing.isEmpty
            ? 1
            : ((existing.first['wrong_count'] as num).toInt() + 1);
        await database.insert(
          'wrong_book',
          {
            'question_id': a.questionId,
            'subject': a.subject,
            'grade': a.grade,
            'wrong_count': wrongCount,
            'consecutive_correct': 0,
            'mastered': 0,
            'last_wrong_at': now.toIso8601String(),
            'next_review_at': now.add(const Duration(days: 1)).toIso8601String(),
            'snapshot_json': jsonEncode(a.snapshot.toSnapshot()),
            'synced': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else if (existing.isNotEmpty) {
        final cc = ((existing.first['consecutive_correct'] as num).toInt()) + 1;
        final mastered = cc >= 2 ? 1 : 0;
        final nextDays = cc == 1 ? 2 : 7;
        await database.update(
          'wrong_book',
          {
            'consecutive_correct': cc,
            'mastered': mastered,
            'next_review_at':
                DateTime.now().add(Duration(days: nextDays)).toIso8601String(),
            'synced': 0,
          },
          where: 'question_id = ?',
          whereArgs: [a.questionId],
        );
      }
    }
  }

  Future<List<PracticeSession>> getSessions() async {
    final database = await db;
    final rows = await database.query(
      'practice_sessions',
      orderBy: 'started_at DESC',
    );
    return rows.map(PracticeSession.fromDbMap).toList();
  }

  Future<List<PracticeAttempt>> getAttemptsBySession(String sessionId) async {
    final database = await db;
    final rows = await database.query(
      'practice_attempts',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'answered_at ASC',
    );
    return rows.map(PracticeAttempt.fromDbMap).toList();
  }

  Future<List<WrongBookEntry>> getWrongBook({
    String? subject,
    bool includeMastered = false,
  }) async {
    final database = await db;
    final where = <String>[];
    final args = <Object?>[];
    if (subject != null && subject != 'all') {
      where.add('subject = ?');
      args.add(subject);
    }
    if (!includeMastered) {
      where.add('mastered = 0');
    }
    final rows = await database.query(
      'wrong_book',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'mastered ASC, last_wrong_at DESC',
    );
    return rows.map(WrongBookEntry.fromDbMap).toList();
  }

  Future<void> toggleWrongMastered(String questionId, bool mastered) async {
    final database = await db;
    await database.update(
      'wrong_book',
      {'mastered': mastered ? 1 : 0, 'synced': 0},
      where: 'question_id = ?',
      whereArgs: [questionId],
    );
  }

  Future<Map<String, dynamic>> getStudyStats() async {
    final database = await db;
    final sRows = await database.rawQuery(
      'SELECT COUNT(*) AS sessions, COALESCE(SUM(total_count),0) AS total, COALESCE(SUM(correct_count),0) AS correct FROM practice_sessions',
    );
    final wCount = Sqflite.firstIntValue(
          await database.rawQuery(
            'SELECT COUNT(*) FROM wrong_book WHERE mastered = 0',
          ),
        ) ??
        0;
    final r = sRows.first;
    final total = (r['total'] as num).toInt();
    final correct = (r['correct'] as num).toInt();
    return {
      'sessions': (r['sessions'] as num).toInt(),
      'total': total,
      'correct': correct,
      'accuracy': total == 0 ? 0.0 : correct / total,
      'active_wrong': wCount,
    };
  }

  /// 记录课时开始查看（保留已完成状态，仅刷新 last_viewed_at）
  Future<void> markLessonViewed({
    required String nodeId,
    required String subject,
  }) async {
    final database = await db;
    final existing = await database.query(
      'lesson_progress',
      where: 'node_id = ?',
      whereArgs: [nodeId],
      limit: 1,
    );
    final now = DateTime.now().toIso8601String();
    if (existing.isEmpty) {
      await database.insert('lesson_progress', {
        'node_id': nodeId,
        'subject': subject,
        'status': 'doing',
        'stars': 0,
        'last_viewed_at': now,
      });
    } else {
      await database.update(
        'lesson_progress',
        {'last_viewed_at': now},
        where: 'node_id = ?',
        whereArgs: [nodeId],
      );
    }
  }

  /// 标记课时学习完成并记录获得星级
  Future<void> markLessonCompleted({
    required String nodeId,
    required String subject,
    int stars = 2,
  }) async {
    final database = await db;
    final now = DateTime.now().toIso8601String();
    await database.insert(
      'lesson_progress',
      {
        'node_id': nodeId,
        'subject': subject,
        'status': 'done',
        'stars': stars,
        'last_viewed_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, ({String status, int stars, String lastViewedAt})>>
      getLessonProgressMap() async {
    final database = await db;
    final rows = await database.query('lesson_progress');
    return {
      for (final r in rows)
        r['node_id'] as String: (
          status: (r['status'] ?? 'doing') as String,
          stars: ((r['stars'] ?? 0) as num).toInt(),
          lastViewedAt: (r['last_viewed_at'] ?? '') as String,
        ),
    };
  }

  Future<CurriculumNode?> getLastViewedLesson({
    required int grade,
    required String semester,
    required String subject,
  }) async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT cn.* FROM lesson_progress lp
      INNER JOIN curriculum_nodes cn ON lp.node_id = cn.id
      WHERE cn.grade = ? AND cn.semester = ? AND cn.subject = ? AND cn.node_type = 'lesson'
      ORDER BY lp.last_viewed_at DESC
      LIMIT 1
    ''', [grade, semester, subject]);
    if (rows.isEmpty) return null;
    return CurriculumNode.fromMap(rows.first);
  }

  /// 按专题统计真实掌握度（来自本地 practice_attempts）
  Future<Map<String, ({int attempts, int correct})>> getTopicStatsBySubject({
    required int grade,
    required String semester,
    required String subject,
  }) async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT q.topic AS topic, COUNT(*) AS total, SUM(pa.is_correct) AS ok
      FROM practice_attempts pa
      INNER JOIN questions q ON pa.question_id = q.id
      WHERE q.grade = ? AND q.semester = ? AND q.subject = ?
      GROUP BY q.topic
    ''', [grade, semester, subject]);
    return {
      for (final r in rows)
        (r['topic'] ?? '综合') as String: (
          attempts: ((r['total'] ?? 0) as num).toInt(),
          correct: ((r['ok'] ?? 0) as num).toInt(),
        ),
    };
  }

  /// 按科目统计真实掌握率与已学课时数（用于「我的学情」）
  Future<Map<String, ({int qTotal, int attempts, int correct, int doneLessons, int totalLessons})>>
      getSubjectOverview({
    required int grade,
    required String semester,
  }) async {
    final qCounts = await getQuestionCountBySubject(grade: grade, semester: semester);
    final database = await db;

    final attRows = await database.rawQuery('''
      SELECT subject, COUNT(*) AS total, SUM(is_correct) AS ok
      FROM practice_attempts
      WHERE grade = ?
      GROUP BY subject
    ''', [grade]);
    final attMap = {
      for (final r in attRows)
        r['subject'] as String: (
          attempts: ((r['total'] ?? 0) as num).toInt(),
          correct: ((r['ok'] ?? 0) as num).toInt(),
        ),
    };

    final lessonRows = await database.rawQuery('''
      SELECT subject, COUNT(*) AS total FROM curriculum_nodes
      WHERE grade = ? AND semester = ? AND node_type = 'lesson'
      GROUP BY subject
    ''', [grade, semester]);
    final lessonMap = {
      for (final r in lessonRows)
        r['subject'] as String: ((r['total'] ?? 0) as num).toInt(),
    };

    final doneRows = await database.rawQuery('''
      SELECT lp.subject AS subject, COUNT(*) AS done
      FROM lesson_progress lp
      INNER JOIN curriculum_nodes cn ON lp.node_id = cn.id
      WHERE cn.grade = ? AND cn.semester = ? AND lp.status = 'done'
      GROUP BY lp.subject
    ''', [grade, semester]);
    final doneMap = {
      for (final r in doneRows)
        r['subject'] as String: ((r['done'] ?? 0) as num).toInt(),
    };

    final result = <String, ({int qTotal, int attempts, int correct, int doneLessons, int totalLessons})>{};
    for (final s in const ['chinese', 'math', 'english']) {
      final a = attMap[s] ?? (attempts: 0, correct: 0);
      result[s] = (
        qTotal: qCounts[s] ?? 0,
        attempts: a.attempts,
        correct: a.correct,
        doneLessons: doneMap[s] ?? 0,
        totalLessons: lessonMap[s] ?? 0,
      );
    }
    return result;
  }

  /// 支持多专题 + 精选题优先分层查询（_b_ 开头后缀为批量速练池）
  Future<List<QuestionItem>> getQuestionsSmart({
    required int grade,
    required String semester,
    required String subject,
    List<String>? topics,
    String? unitOrNodeId,
    int? difficulty,
    bool curatedFirst = true,
    bool bulkOnly = false,
    int? limit,
  }) async {
    final database = await db;
    final where = <String>['q.grade = ?', 'q.semester = ?', 'q.subject = ?'];
    final args = <Object?>[grade, semester, subject];

    if (topics != null && topics.isNotEmpty) {
      final ph = List.filled(topics.length, '?').join(',');
      where.add('q.topic IN ($ph)');
      args.addAll(topics);
    }
    if (difficulty != null && difficulty > 0) {
      where.add('q.difficulty = ?');
      args.add(difficulty);
    }
    if (unitOrNodeId != null) {
      where.add('(q.node_id = ? OR cn.parent_id = ?)');
      args.add(unitOrNodeId);
      args.add(unitOrNodeId);
    }

    final rows = await database.rawQuery('''
      SELECT q.* FROM questions q
      LEFT JOIN curriculum_nodes cn ON q.node_id = cn.id
      WHERE ${where.join(' AND ')}
      ORDER BY q.id ASC
    ''', args);

    final all = rows.map(QuestionItem.fromDbMap).toList();
    bool isBulk(QuestionItem q) => q.id.contains('_b_');

    List<QuestionItem> pool;
    if (bulkOnly) {
      final bulk = all.where(isBulk).toList()..shuffle();
      pool = bulk.isNotEmpty ? bulk : (List.of(all)..shuffle());
    } else if (curatedFirst) {
      final curated = all.where((q) => !isBulk(q)).toList()..shuffle();
      final bulk = all.where(isBulk).toList()..shuffle();
      pool = [...curated, ...bulk];
    } else {
      pool = List.of(all)..shuffle();
    }

    if (limit != null && pool.length > limit) {
      return pool.sublist(0, limit);
    }
    return pool;
  }

  /// 获取各专题中“精选题”数量
  Future<Map<String, int>> getCuratedCountByTopic({
    required int grade,
    required String semester,
    required String subject,
  }) async {
    final database = await db;
    final rows = await database.rawQuery('''
      SELECT topic, COUNT(*) AS cnt FROM questions
      WHERE grade = ? AND semester = ? AND subject = ? AND id NOT LIKE '%_b_%'
      GROUP BY topic
    ''', [grade, semester, subject]);
    return {
      for (final r in rows)
        (r['topic'] ?? '综合') as String: ((r['cnt'] ?? 0) as num).toInt(),
    };
  }

  /// 仅拉取带 audio_text 的英语听力题（用于「英语盲听」训练）
  Future<List<QuestionItem>> getAudioQuestions({
    required int grade,
    required String semester,
    required String subject,
    int limit = 15,
  }) async {
    final database = await db;
    final rows = await database.query(
      'questions',
      where: "grade = ? AND semester = ? AND subject = ? AND media_json LIKE '%audio_text%'",
      whereArgs: [grade, semester, subject],
    );
    final all = rows
        .map(QuestionItem.fromDbMap)
        .where((q) => (q.audioText ?? '').trim().isNotEmpty)
        .toList();
    // 优先排入新增的情景盲听题（_v09_lst_）与精选非批量题
    final listeningCurated =
        all.where((q) => q.id.contains('_lst_')).toList()..shuffle();
    final otherCurated =
        all.where((q) => !q.id.contains('_lst_') && !q.id.contains('_b_')).toList()
          ..shuffle();
    final bulk = all.where((q) => q.id.contains('_b_')).toList()..shuffle();
    final merged = [...listeningCurated, ...otherCurated, ...bulk];
    if (merged.length > limit) {
      return merged.sublist(0, limit);
    }
    return merged;
  }

  /// 导出纯本地学习档案 JSON（仅含个人记录：练习历史、错题本、课时进度、星星/连胜）
  Future<String> exportLearningBackupJson() async {
    final database = await db;
    final prefs = await SharedPreferences.getInstance();
    final sessions = await database.query('practice_sessions');
    final attempts = await database.query('practice_attempts');
    final wrongBook = await database.query('wrong_book');
    final lessonProgress = await database.query('lesson_progress');

    final payload = {
      'backup_version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'rewards': {
        'total_stars': prefs.getInt('reward_total_stars') ?? 0,
        'streak_days': prefs.getInt('reward_streak_days') ?? 0,
        'last_study_day': prefs.getString('reward_streak_last_date') ?? '',
      },
      'practice_sessions': sessions,
      'practice_attempts': attempts,
      'wrong_book': wrongBook,
      'lesson_progress': lessonProgress,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// 从 JSON 文本导入学习档案（合并覆盖，不清空公开题库）
  Future<({int sessions, int wrongCount, int lessons})>
      importLearningBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> ||
        decoded['backup_version'] == null) {
      throw const FormatException('备份格式不正确，请粘贴完整的学习档案 JSON');
    }

    final sessions = (decoded['practice_sessions'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final attempts = (decoded['practice_attempts'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final wrongRows = (decoded['wrong_book'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final lessonRows = (decoded['lesson_progress'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final database = await db;
    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final r in sessions) {
        batch.insert(
          'practice_sessions',
          r,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final r in attempts) {
        batch.insert(
          'practice_attempts',
          r,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final r in wrongRows) {
        batch.insert(
          'wrong_book',
          r,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final r in lessonRows) {
        batch.insert(
          'lesson_progress',
          r,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });

    final rewards = decoded['rewards'];
    if (rewards is Map) {
      final prefs = await SharedPreferences.getInstance();
      final stars = (rewards['total_stars'] as num?)?.toInt();
      final streak = (rewards['streak_days'] as num?)?.toInt();
      final day = rewards['last_study_day'] as String?;
      if (stars != null && stars > (prefs.getInt('reward_total_stars') ?? 0)) {
        await prefs.setInt('reward_total_stars', stars);
      }
      if (streak != null &&
          streak > (prefs.getInt('reward_streak_days') ?? 0)) {
        await prefs.setInt('reward_streak_days', streak);
      }
      if (day != null && day.isNotEmpty) {
        await prefs.setString('reward_streak_last_date', day);
      }
    }

    return (
      sessions: sessions.length,
      wrongCount: wrongRows.length,
      lessons: lessonRows.length,
    );
  }
}
