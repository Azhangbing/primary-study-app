import 'package:dio/dio.dart';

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

/// 纯只读云端内容同步服务：仅从 Supabase 拉取公开目录、知识点与题库。
/// 孩子的练习记录与错题本 100% 仅保存在本机 SQLite，不上传云端。
class SupabaseSyncService {
  SupabaseSyncService._();
  static final SupabaseSyncService instance = SupabaseSyncService._();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  Map<String, String> get _headers => {
        'apikey': AppConfig.supabaseAnonKey,
        'Content-Type': 'application/json',
      };

  String get _base => AppConfig.supabaseUrl.replaceAll(RegExp(r'/$'), '');

  Future<SyncResult> pullLatestContent() async {
    if (!AppConfig.hasSupabase) {
      return const SyncResult(
        success: false,
        message: '当前为纯离线模式（未注入 SUPABASE_URL / SUPABASE_ANON_KEY）。',
      );
    }
    try {
      final nodesRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/curriculum_nodes',
        queryParameters: {'select': '*', 'order': 'sort_order.asc'},
        options: Options(headers: _headers),
      );
      final kpRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/knowledge_points',
        queryParameters: {'select': '*'},
        options: Options(headers: _headers),
      );
      final qRes = await _dio.get<List<dynamic>>(
        '$_base/rest/v1/questions',
        queryParameters: {'select': '*', 'is_active': 'eq.true'},
        options: Options(headers: _headers),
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
        message: '已更新公开题库：目录 ${nodes.length} 条、知识点 ${kps.length} 个、题目 ${qs.length} 道。',
      );
    } catch (e) {
      return SyncResult(success: false, message: '拉取题库失败：$e');
    }
  }
}
