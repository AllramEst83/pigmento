/// Route paths, shared by the router and the shell scaffold.
abstract final class AppRoutes {
  /// Shown while the stored collection is being loaded.
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const wheel = '/wheel';
  static const extract = '/extract';
  static const swatches = '/swatches';

  /// One saved swatch, pushed above the library.
  static String swatch(int id) => '$swatches/$id';
  static const pencils = '/pencils';

  /// The shopping list, pushed above My pencils.
  static const shopping = '$pencils/shopping';
  static const settings = '/settings';

  /// The walkthrough, pushed on the root navigator like Settings.
  static const walkthrough = '/walkthrough';

  /// The walkthrough opened at section [sectionId].
  static String walkthroughAt(String sectionId) =>
      '$walkthrough?section=$sectionId';

  /// The walkthrough as it opens by itself after onboarding.
  static const walkthroughAfterSetup = '$walkthrough?setup=1';

  /// Debug colour matcher, reached from Settings (to be removed before
  /// release).
  static const debugMatch = '/debug/match';
}
