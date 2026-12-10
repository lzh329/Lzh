/// 应用元信息（唯一来源）。
///
/// 版本号必须与 `pubspec.yaml` 的 `version:` 保持一致 —— 发版时**两处一起改**。
/// 历史上设置页把 `v1.2.0` 写死在代码里，包已经是 2.8.x，
/// 用户看到的「关于」信息错了 6 个大版本。
///
/// 若之后引入 `package_info_plus`，替换这里即可，调用方不用改。
abstract final class AppInfo {
  /// 与 pubspec.yaml `version:` 的前段一致
  static const String version = '2.8.1';

  /// 与 pubspec.yaml `version:` 的 `+` 后段一致
  static const String build = '2033';

  /// 展示用（「v2.8.1」）
  static const String displayVersion = 'v$version';

  static const String appName = '减肥嘎';

  static const String tagline = '让每一次改变都被看见';
}
