class AppConfig {
  static const String appName = '小学学习宝';

  /// 通过 --dart-define=SUPABASE_URL=... / SUPABASE_ANON_KEY=... 注入。
  /// 云端仅用于：1) 拉取公开题库与讲解  2) 检测新版本与下载 APK。
  /// 孩子的练习历史和错题本 100% 仅存储在手机本地 SQLite，不上传云端。
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// GitHub 仅作为代码托管仓库展示
  static const String githubRepoUrl =
      'https://github.com/Azhangbing/primary-study-app';

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
}
