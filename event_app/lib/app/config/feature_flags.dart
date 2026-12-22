/// Public presentation switches, never authorization or business-rule controls.
class FeatureFlags {
  const FeatureFlags({this.showVenues = true, this.showPackages = true});
  final bool showVenues, showPackages;

  factory FeatureFlags.fromDefines() => const FeatureFlags(
    showVenues: bool.fromEnvironment('FEATURE_VENUES', defaultValue: true),
    showPackages: bool.fromEnvironment('FEATURE_PACKAGES', defaultValue: true),
  );
}
