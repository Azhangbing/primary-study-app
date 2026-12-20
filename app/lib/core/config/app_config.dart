class AppConfig {
  static const String appName = '小学学习宝';

  /// 通过 --dart-define=SUPABASE_URL=... 注入；留空则纯离线运行，更新走 GitHub Releases。
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// GitHub Releases 兜底/直连更新源
  static const String githubOwner = 'Azhangbing';
  static const String githubRepo = 'primary-study-app';
  static const String githubLatestReleaseApi =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';
  static const String githubReleasesPage =
      'https://github.com/$githubOwner/$githubRepo/releases';

  /// 自家孩子默认 profile ID（后续接入多孩账号时可切换）
  static const String defaultProfileId = 'default_child';

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
}
