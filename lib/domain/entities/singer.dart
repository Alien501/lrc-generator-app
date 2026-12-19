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

  Singer renamed(String name) => Singer(id, name, isGroup: isGroup);
}
