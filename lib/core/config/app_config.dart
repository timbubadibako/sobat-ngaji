/// Compile-time application switches.
abstract final class AppConfig {
  static const environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Skip the animated splash while iterating during development.
  ///
  /// Enable with:
  /// `--dart-define=SOBAT_NGAJI_SPLASH_BYPASS=true`
  static const splashBypassEnabled = bool.fromEnvironment(
    'SOBAT_NGAJI_SPLASH_BYPASS',
    defaultValue: false,
  );

  /// Temporary demo mode: skip login/signup and use a local guest session.
  ///
  /// Disable with:
  /// `--dart-define=SOBAT_NGAJI_AUTH_BYPASS=false`
  static const authBypassEnabled = bool.fromEnvironment(
    'SOBAT_NGAJI_AUTH_BYPASS',
    defaultValue: false,
  );

  /// Supabase project credentials
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://etpjmwxpzdhiiusvpsjx.supabase.co',
  );

  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_nvG4KHdlG3Ic2Mlu-isPzw_UtP5BCm5',
  );
}
