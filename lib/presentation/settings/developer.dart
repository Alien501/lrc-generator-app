import '../../core/ui/app_icon.dart';

/// Same details as the web app's About card.
abstract final class Developer {
  static const name = 'Alien501 👽';
  static const initials = 'A5';
  static const tagline = 'LRC Generator · Made with 💖 & 🎵';
  static const sourceCode = 'https://github.com/Alien501/lrc-generator-app';
  static const website = 'https://lrc-gen.alien501.in';
  static const buyMeACoffee = 'https://www.buymeacoffee.com/alien501';

  static const links = <({String label, AppIcons icon, String url})>[
    (label: 'GitHub', icon: AppIcons.github, url: 'https://github.com/Alien501'),
    (label: 'Email', icon: AppIcons.mail, url: 'mailto:cvignesh404@gmail.com'),
    (label: 'Telegram', icon: AppIcons.telegram, url: 'https://t.me/Alien_501'),
    (label: 'LinkedIn', icon: AppIcons.linkedin, url: 'https://www.linkedin.com/in/vignesh501'),
  ];
}
