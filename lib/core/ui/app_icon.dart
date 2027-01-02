import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The app's own duotone icons: a solid line over a 35% tint of the same colour.
/// Drawn on a 24 px grid; the SVGs in `assets/icons` are shared with the web app.
/// Where the tint is only a disc behind the glyph, the app leaves it out: in a button it reads as a second button.
enum AppIcons {
  arrowBack('arrow-back'),
  autoSync('auto-sync'),
  check('check'),
  chevronDown('chevron-down'),
  chevronLeft('chevron-left'),
  chevronRight('chevron-right'),
  chevronUp('chevron-up'),
  circle('circle'),
  close('close'),
  code('code'),
  coffee('coffee'),
  copy('copy'),
  download('download'),
  duplicate('duplicate'),
  edit('edit'),
  export('export'),
  fileMusic('file-music'),
  folder('folder'),
  forward5('forward-5'),
  github('github'),
  globe('globe'),
  info('info'),
  library('library'),
  lineAdd('line-add'),
  lineRemove('line-remove'),
  linkedin('linkedin'),
  mail('mail'),
  mic('mic'),
  musicNote('music-note'),
  pause('pause'),
  play('play'),
  preview('preview'),
  restartLine('restart-line'),
  rewind5('rewind-5'),
  search('search'),
  settings('settings'),
  share('share'),
  tag('tag'),
  telegram('telegram'),
  timer('timer'),
  undo('undo'),
  video('video'),
  warning('warning');

  const AppIcons(this.file);

  final String file;

  String get asset => 'assets/icons/$file.svg';
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.color, this.size = 20});

  final AppIcons icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color!;
    return SvgPicture(
      _WithoutDisc(icon.asset, theme: SvgTheme(currentColor: color)),
      width: size,
      height: size,
    );
  }
}

class _WithoutDisc extends SvgAssetLoader {
  const _WithoutDisc(super.assetName, {super.theme});

  static const _disc = '<g opacity=".35"><circle cx="12" cy="12" r="10"/></g>';

  @override
  String provideSvg(ByteData? message) => super.provideSvg(message).replaceFirst(_disc, '');

  @override
  SvgCacheKey cacheKey(BuildContext? context) =>
      SvgCacheKey(keyData: ('no-disc', assetName), theme: getTheme(context), colorMapper: colorMapper);
}
