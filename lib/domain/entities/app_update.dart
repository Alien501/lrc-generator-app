/// A release number such as `1.4.2`, comparable with others.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.parts);

  /// Reads `1.4.2`, also with a leading `v` or a build number (`1.4.2+7`). Throws [FormatException] otherwise.
  factory AppVersion.parse(String text) {
    final core = text.trim().replaceFirst(RegExp('^v'), '').split('+').first;
    if (!RegExp(r'^\d{1,9}(\.\d{1,9})*$').hasMatch(core)) throw FormatException('Not a version number', text);
    return AppVersion(core.split('.').map(int.parse).toList());
  }

  final List<int> parts;

  /// Missing parts count as zero, so 1.2 and 1.2.0 are the same.
  @override
  int compareTo(AppVersion other) {
    for (var i = 0; i < parts.length || i < other.parts.length; i++) {
      final order = (parts.elementAtOrNull(i) ?? 0).compareTo(other.parts.elementAtOrNull(i) ?? 0);
      if (order != 0) return order;
    }
    return 0;
  }

  @override
  String toString() => parts.join('.');
}

/// The newest release, as the website's `version.json` describes it.
class AppUpdate {
  const AppUpdate({required this.version, required this.download});

  /// The file comes from the network, so it is not trusted: throws [FormatException] unless it has a
  /// version and an `https` link.
  factory AppUpdate.fromJson(Object? json) {
    if (json case {'version': final String version, 'url': final String url}) {
      final download = Uri.tryParse(url);
      if (download != null && download.isScheme('https') && download.host.isNotEmpty) {
        return AppUpdate(version: AppVersion.parse(version), download: download);
      }
    }
    throw const FormatException('Not a valid update file');
  }

  final AppVersion version;
  final Uri download;
}
