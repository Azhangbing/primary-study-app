import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/study_models.dart';
import '../config/app_config.dart';
import '../db/local_db.dart';

class SyncResult {
  const SyncResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

class SupabaseSyncService {
  SupabaseSyncService._();
  static final SupabaseSyncService instance = SupabaseSyncService._();

  static const _accessTokenKey = 'sb_access_token';
  static const _refreshTokenKey = 'sb_refresh_token';
  static const _userIdKey = 'sb_user_id';
  static const _expiresAtKey = 'sb_expires_at';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  String get _base => AppConfig.supabaseUrl.replaceAll(RegExp(r'/$'), '');

  Map<String, String> _headers({String? bearerToken}) => {
        'apikey': AppConfig.supabaseAnonKey,
        'Authorization': 'Bearer ${bearerToken ?? AppConfig.supabaseAnonKey}',
        'Content-Type': 'application/json',
      };

  /// 获取或刷新匿名登录会话，使练习历史与错题本能满足 RLS authenticated 策略。
  Future<({String token, String userId})?> _ensureAnonSession() async {
    final prefs = await SharedPreferences.getInstance();
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final cachedToken = prefs.getString(_accessTokenKey);
    final cachedUser = prefs.getString(_userIdKey);
    final expiresAt = prefs.getInt(_expiresAtKey) ?? 0;

    if (cachedToken != null && cachedUser != null && expiresAt > nowSec + 60) {
      return (token: cachedToken, userId: cachedUser);
    }

    final refreshToken = prefs.getString(_refreshTokenKey);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        final res = await _dio.post<Map<String, dynamic>>(
          '$_base/auth/v1/token',
          queryParameters: const {'grant_type': 'refresh_token'},
          data: {'refresh_token': refreshToken},
          options: Options(headers: _headers()),
        );
        final saved = await _saveSession(prefs, res.data);
        if (saved != null) return saved;
      } catch (_) {
        // 刷新失败则重新创建匿名会话
      }
    }

    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '$_base/auth/v1/signup',
        data: const <String, dynamic>{},
        options: Options(headers: _headers()),
      );
      return await _saveSession(prefs, res.data);
    } catch (_) {
      return null;
    }
  }

  Future<({String token, String userId})?> _saveSession(
    SharedPreferences prefs,
    Map<String, dynamic>? data,
  ) async {
    if (data == null) return null;
    final token = data['access_token'] as String?;
    final refresh = data['refresh_token'] as String?;
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    final user = data['user'] as Map<String, dynamic>?;
    final userId = user?['id'] as String?;
    if (token == null || userId == null) return null;

    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await prefs.setString(_accessTokenKey, token);
    if (refresh != null) {
      await prefs.setString(_refreshTokenKey, refresh);
    }
    await prefs.setString(_userIdKey, userId);
    await prefs.setInt(_expiresAtKey, nowSec + expiresIn);
    return (token: token, userId: userId);
  }

  Future<SyncResult> pullLatestContent() async {
    if (!AppConfig.hasSupabase) {
      return const SyncResult(
        success: false,
        message: '当前为纯离线模式（未注入 SUPABASE_URL / ANON_KEY）。',
      );
    }
    try {
      final nodesRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/curriculum_nodes',
        queryParameters: {'select': '*', 'order': 'sort_order.asc'},
        options: Options(headers: _headers()),
      );
      final kpRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/knowledge_points',
        queryParameters: {'select': '*'},
        options: Options(headers: _headers()),
      );
      final qRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/questions',
        queryParameters: {'select': '*', 'is_active': 'eq.true'},
        options: Options(headers: _headers()),
      );

      final nodes = (nodesRes.data ?? const [])
          .map((e) => CurriculumNode.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      final kps = (kpRes.data ?? const [])
          .map((e) => KnowledgePoint.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final qs = (qRes.data ?? const [])
          .map((e) => QuestionItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      await LocalDb.instance.upsertRemoteContent(
        nodes: nodes,
        kps: kps,
        questions: qs,
      );
      return SyncResult(
        success: true,
        message: '目录 ${nodes.length} 条、知识点 ${kps.length} 个、题目 ${qs.length} 道',
      );
    } catch (e) {
      return SyncResult(success: false, message: '拉取题库失败：$e');
    }
  }

  /// 上传未同步的练习历史与错题本到 Supabase。
  Future<SyncResult> pushStudyProgress() async {
    if (!AppConfig.hasSupabase) {
      return const SyncResult(success: false, message: '未配置云端');
    }
    final sessions = await LocalDb.instance.getUnsyncedSessions();
    final attempts = await LocalDb.instance.getUnsyncedAttempts();
    final wrongs = await LocalDb.instance.getUnsyncedWrongBook();

    if (sessions.isEmpty && attempts.isEmpty && wrongs.isEmpty) {
      return const SyncResult(success: true, message: '学习记录已是最新');
    }

    final auth = await _ensureAnonSession();
    if (auth == null) {
      return const SyncResult(
        success: false,
        message: '匿名云端登录失败，请确认 Supabase 已开启 Allow anonymous sign-ins',
      );
    }

    final headers = {
      ..._headers(bearerToken: auth.token),
      'Prefer': 'resolution=merge-duplicates',
    };

    try {
      if (sessions.isNotEmpty) {
        final payload = sessions
            .map((r) => {
                  'id': r['id'],
                  'profile_id': auth.userId,
                  'mode': r['mode'],
                  'grade': r['grade'],
                  'semester': r['semester'],
                  'subject': r['subject'],
                  'title': r['title'],
                  'total_count': r['total_count'],
                  'correct_count': r['correct_count'],
                  'duration_sec': r['duration_sec'],
                  'started_at': r['started_at'],
                  'finished_at': r['finished_at'],
                })
            .toList();
        await _dio.post(
          '$_base/rest/v1/practice_sessions',
          data: payload,
          options: Options(headers: headers),
        );
        await LocalDb.instance.markSessionsSynced(
          sessions.map((r) => r['id'] as String).toList(),
        );
      }

      if (attempts.isNotEmpty) {
        final payload = attempts
            .map((r) => {
                  'id': r['id'],
                  'session_id': r['session_id'],
                  'profile_id': auth.userId,
                  'question_id': r['question_id'],
                  'subject': r['subject'],
                  'grade': r['grade'],
                  'user_answer': r['user_answer'],
                  'is_correct': (r['is_correct'] as num).toInt() == 1,
                  'self_graded': (r['self_graded'] as num).toInt() == 1,
                  'snapshot': jsonDecode(r['snapshot_json'] as String),
                  'answered_at': r['answered_at'],
                })
            .toList();
        await _dio.post(
          '$_base/rest/v1/practice_attempts',
          data: payload,
          options: Options(headers: headers),
        );
        await LocalDb.instance.markAttemptsSynced(
          attempts.map((r) => r['id'] as String).toList(),
        );
      }

      if (wrongs.isNotEmpty) {
        final payload = wrongs
            .map((r) => {
                  'profile_id': auth.userId,
                  'question_id': r['question_id'],
                  'subject': r['subject'],
                  'grade': r['grade'],
                  'wrong_count': r['wrong_count'],
                  'consecutive_correct': r['consecutive_correct'],
                  'mastered': (r['mastered'] as num).toInt() == 1,
                  'last_wrong_at': r['last_wrong_at'],
                  'next_review_at': r['next_review_at'],
                  'snapshot': jsonDecode(r['snapshot_json'] as String),
                })
            .toList();
        await _dio.post(
          '$_base/rest/v1/wrong_book',
          queryParameters: const {'on_conflict': 'profile_id,question_id'},
          data: payload,
          options: Options(headers: headers),
        );
        await LocalDb.instance.markWrongBookSynced(
          wrongs.map((r) => r['question_id'] as String).toList(),
        );
      }

      return SyncResult(
        success: true,
        message: '已备份记录 ${sessions.length} 场、答题 ${attempts.length} 条、错题 ${wrongs.length} 道',
      );
    } catch (e) {
      return SyncResult(success: false, message: '备份学习记录失败：$e');
    }
  }

  /// 一键双向同步：拉取最新题库 + 上传未备份历史与错题。
  Future<SyncResult> syncAll() async {
    if (!AppConfig.hasSupabase) {
      return const SyncResult(
        success: false,
        message: '当前为纯离线模式（未注入 SUPABASE_URL / ANON_KEY）。',
      );
    }
    final pull = await pullLatestContent();
    final push = await pushStudyProgress();
    if (pull.success && push.success) {
      return SyncResult(
        success: true,
        message: '同步完成：${pull.message}；${push.message}。',
      );
    }
    return SyncResult(
      success: pull.success || push.success,
      message: '${pull.message} | ${push.message}',
    );
  }
}
