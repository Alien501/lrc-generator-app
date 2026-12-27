import '../../domain/repositories/screen_awake.dart';
import 'media_channel.dart';

class WindowScreenAwake implements ScreenAwake {
  WindowScreenAwake(this._channel);

  final MediaChannel _channel;

  @override
  Future<void> keepOn(bool on) => _channel.keepScreenOn(on);
}
