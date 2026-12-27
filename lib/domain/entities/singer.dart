/// A voice a line can be tagged with. Ids follow TTML agents: `v1`, `v2`, … and `v1000` for everyone.
class Singer {
  const Singer(this.id, this.name, {this.isGroup = false});

  final String id;
  final String name;
  final bool isGroup;

  static const defaults = [
    Singer('v1', 'Singer 1'),
    Singer('v2', 'Singer 2'),
    Singer('v1000', 'Together', isGroup: true),
  ];

  /// The usual singers, plus any other id that [ids] mentions.
  static List<Singer> forIds(Iterable<String?> ids) {
    final known = {for (final s in defaults) s.id};
    final extra = ids.nonNulls.toSet().difference(known).toList()..sort();
    return [...defaults, for (final id in extra) Singer(id, 'Singer ${id.replaceFirst('v', '')}')];
  }

  Singer renamed(String name) => Singer(id, name, isGroup: isGroup);
}
