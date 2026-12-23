/// Values that Flutter can't read from pubspec.yaml at runtime.
///
/// Keep [version] in sync with the `version:` field in pubspec.yaml when
/// cutting a release.
abstract final class AppInfo {
  static const String version = '1.3.2';
}
