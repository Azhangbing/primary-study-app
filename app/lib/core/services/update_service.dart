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
  final String source; // 'supabase' | 'github'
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
    final prefs = await SharedPreferences.getInstance();
    final skipped = prefs.getString(_skippedVersionKey);

    ReleaseInfo? candidate;
    String? lastError;

    // 1. 优先查询 Supabase app_releases 表
    if (AppConfig.hasSupabase) {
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
              'Authorization': 'Bearer ${AppConfig.supabaseAnonKey}',
            },
          ),
        );
        final list = res.data ?? const [];
        if (list.isNotEmpty) {
          final row = Map<String, dynamic>.from(list.first as Map);
          final code = (row['version_code'] as num).toInt();
          final name = '${row['version_name']}';
          final minCode = ((row['min_supported_code'] ?? 1) as num).toInt();
          final isForce = (row['is_force'] == true) || (currentBuild < minCode);
          if (code > currentBuild ||
              _compareSemver(name, currentVersion) > 0) {
            candidate = ReleaseInfo(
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
          }
        }
      } catch (e) {
        lastError = 'Supabase 检测失败：$e';
      }
    }

    // 2. 兜底/直连检查 GitHub Releases 最新版本
    if (candidate == null) {
      try {
        final res = await _dio.get<Map<String, dynamic>>(
          AppConfig.githubLatestReleaseApi,
          options: Options(
            headers: const {'Accept': 'application/vnd.github+json'},
          ),
        );
        final data = res.data;
        if (data != null && data['tag_name'] != null) {
          final tag = '${data['tag_name']}';
          final cleanVer = tag.replaceFirst(RegExp(r'^[vV]'), '');
          final body = '${data['body'] ?? ''}';
          final codeMatch = RegExp(r'version_code\s*[:=]\s*(\d+)', caseSensitive: false)
              .firstMatch(body);
          final remoteCode =
              codeMatch != null ? int.tryParse(codeMatch.group(1)!) ?? 0 : 0;

          final isNewer = _compareSemver(cleanVer, currentVersion) > 0 ||
              remoteCode > currentBuild;
          if (isNewer) {
            final assets = (data['assets'] as List? ?? const []);
            String apkUrl = '${data['html_url'] ?? AppConfig.githubReleasesPage}';
            double? sizeMb;
            for (final a in assets) {
              final m = Map<String, dynamic>.from(a as Map);
              final name = '${m['name'] ?? ''}'.toLowerCase();
              if (name.endsWith('.apk')) {
                apkUrl = '${m['browser_download_url']}';
                final bytes = (m['size'] as num?)?.toDouble();
                if (bytes != null && bytes > 0) {
                  sizeMb = double.parse((bytes / 1024 / 1024).toStringAsFixed(1));
                }
                break;
              }
            }
            candidate = ReleaseInfo(
              versionName: cleanVer,
              versionCode: remoteCode > 0 ? remoteCode : currentBuild + 1,
              apkUrl: apkUrl,
              releasePageUrl: '${data['html_url'] ?? AppConfig.githubReleasesPage}',
              fileSizeMb: sizeMb,
              changelog: body.trim().isEmpty ? '发布了新版本，建议更新体验。' : body.trim(),
              publishedAt: data['published_at']?.toString().split('T').first,
              isForce: body.toLowerCase().contains('[force-update]'),
              source: 'github',
            );
          }
        }
      } on DioException catch (e) {
        // 仓库尚未发布任何 Release 时 GitHub 返回 404，视为当前已是最新。
        if (e.response?.statusCode != 404) {
          lastError = 'GitHub 检测失败：${e.message}';
        }
      } catch (e) {
        lastError = 'GitHub 检测失败：$e';
      }
    }

    if (candidate != null &&
        !candidate.isForce &&
        !ignoreSkipped &&
        skipped == candidate.versionName) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
      );
    }

    return UpdateCheckResult(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      release: candidate,
      error: candidate == null ? lastError : null,
    );
  }

  Future<void> skipVersion(String versionName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_skippedVersionKey, versionName);
  }

  Future<String?> downloadAndInstallApk(
    ReleaseInfo release, {
    required void Function(double progress) onProgress,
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
    final pa = a.split('.').map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e.replaceAll(RegExp(r'\D'), '')) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
