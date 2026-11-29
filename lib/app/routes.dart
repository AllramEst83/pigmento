/// Route paths, shared by the router and the shell scaffold.
abstract final class AppRoutes {
  /// Shown while the stored collection is being loaded.
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const wheel = '/wheel';
  static const extract = '/extract';
  static const swatches = '/swatches';
  static const pencils = '/pencils';
  static const settings = '/settings';

  /// Debug colour matcher, reached from Settings (to be removed before
  /// release).
  static const debugMatch = '/debug/match';
}
