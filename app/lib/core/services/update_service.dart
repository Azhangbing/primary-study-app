import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

class ReleaseInfo {
  const ReleaseInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.changelog,
    required this.source,
    this.releasePageUrl,
    this.fileSizeMb,
    this.publishedAt,
    this.isForce = false,
  });

  final String versionName;
  final int versionCode;
  final String apkUrl;
  final String changelog;
  final String source; // 'supabase'
  final String? releasePageUrl;
  final double? fileSizeMb;
  final String? publishedAt;
  final bool isForce;
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.currentBuild,
    this.release,
    this.error,
  });

  final String currentVersion;
  final int currentBuild;
  final ReleaseInfo? release;
  final String? error;

  bool get hasUpdate => release != null;
}

/// 仅通过 Supabase `app_releases` 表检测新版本（避免国内直连 GitHub API 超时）。
class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  static const _skippedVersionKey = 'skipped_update_version';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  Future<UpdateCheckResult> checkForUpdate({bool ignoreSkipped = false}) async {
    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version;
    final currentBuild = int.tryParse(info.buildNumber) ?? 1;

    if (!AppConfig.hasSupabase) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        error: '当前安装包未配置 Supabase 更新源',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final skipped = prefs.getString(_skippedVersionKey);

    try {
      final res = await _dio.get<List<dynamic>>(
        '${AppConfig.supabaseUrl.replaceAll(RegExp(r'/$'), '')}/rest/v1/app_releases',
        queryParameters: {
          'platform': 'eq.android',
          'is_published': 'eq.true',
          'order': 'version_code.desc',
          'limit': '1',
        },
        options: Options(
          headers: {
            'apikey': AppConfig.supabaseAnonKey,
          },
        ),
      );
      final list = res.data ?? const [];
      if (list.isEmpty) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuild: currentBuild,
        );
      }

      final row = Map<String, dynamic>.from(list.first as Map);
      final code = (row['version_code'] as num).toInt();
      final name = '${row['version_name']}';
      final minCode = ((row['min_supported_code'] ?? 1) as num).toInt();
      final isForce = (row['is_force'] == true) || (currentBuild < minCode);
      final hasNew =
          code > currentBuild || _compareSemver(name, currentVersion) > 0;

      if (!hasNew) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuild: currentBuild,
        );
      }

      final candidate = ReleaseInfo(
        versionName: name,
        versionCode: code,
        apkUrl: '${row['apk_url']}',
        releasePageUrl: row['release_page_url'] as String?,
        fileSizeMb: (row['file_size_mb'] as num?)?.toDouble(),
        changelog: '${row['changelog'] ?? '优化学习体验与题库内容'}',
        publishedAt: row['published_at']?.toString().split('T').first,
        isForce: isForce,
        source: 'supabase',
      );

      if (!candidate.isForce && !ignoreSkipped && skipped == candidate.versionName) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuild: currentBuild,
        );
      }

      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        release: candidate,
      );
    } on DioException catch (e) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        error: '检查更新失败：${e.message}',
      );
    } catch (e) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        error: '检查更新失败：$e',
      );
    }
  }

  Future<void> skipVersion(String versionName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_skippedVersionKey, versionName);
  }

  Future<String?> downloadAndInstallApk(
    ReleaseInfo release, {
    required void Function(double progress) onProgress,
    void Function(int received, int total)? onByteProgress,
    CancelToken? cancelToken,
  }) async {
    if (!release.apkUrl.toLowerCase().contains('.apk')) {
      await openInBrowser(release.releasePageUrl ?? release.apkUrl);
      return null;
    }

    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, 'update_v${release.versionName}.apk');
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    await _dio.download(
      release.apkUrl,
      filePath,
      cancelToken: cancelToken,
      options: Options(receiveTimeout: const Duration(minutes: 5)),
      onReceiveProgress: (received, total) {
        onByteProgress?.call(received, total);
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      },
    );

    final result = await OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      return result.message;
    }
    return null;
  }

  Future<void> openInBrowser(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  int _compareSemver(String a, String b) {
    final pa = a
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
    final pb = b
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
