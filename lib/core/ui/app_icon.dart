import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The app's own duotone icons: a solid line over a 35% tint of the same colour.
/// Drawn on a 24 px grid; the SVGs in `assets/icons` are shared with the web app.
enum AppIcons {
  alert('alert'),
  arrowBack('arrow-back'),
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
  home('home'),
  info('info'),
  laptopIssue('laptop-issue'),
  library('library'),
  lineAdd('line-add'),
  lineRemove('line-remove'),
  linkedin('linkedin'),
  loading('loading'),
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
    return SvgPicture.asset(
      icon.asset,
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color),
    );
  }
}
