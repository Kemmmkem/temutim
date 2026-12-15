class SupabaseRuntimeConfig {
  const SupabaseRuntimeConfig({
    required this.url,
    required this.publishableKey,
  });

  static const fromEnvironment = SupabaseRuntimeConfig(
    url: String.fromEnvironment('SUPABASE_URL'),
    publishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final String url;
  final String publishableKey;

  void validate() {
    final parsed = Uri.tryParse(url.trim());
    final localHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};
    final isLocalHttp =
        parsed != null &&
        parsed.scheme == 'http' &&
        localHosts.contains(parsed.host.toLowerCase());
    final validUrl =
        parsed != null &&
        (parsed.scheme == 'https' || isLocalHttp) &&
        parsed.host.isNotEmpty &&
        parsed.userInfo.isEmpty;
    final key = publishableKey.trim();
    if (!validUrl || key.isEmpty || key.startsWith('sb_secret_')) {
      throw const SupabaseConfigurationProblem(
        'Supabase belum dikonfigurasi. Jalankan aplikasi dengan '
        'SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY dari project Supabase. '
        'Jangan gunakan secret/service-role key di aplikasi.',
      );
    }
  }
}

class SupabaseConfigurationProblem implements Exception {
  const SupabaseConfigurationProblem(this.message);
  final String message;

  @override
  String toString() => message;
}
