import '../../domain/entities/song.dart';
import '../../domain/repositories/incoming_audio.dart';
import 'media_channel.dart';

class IntentIncomingAudio implements IncomingAudio {
  IntentIncomingAudio(this._channel);

  final MediaChannel _channel;

  @override
  late final Stream<Song> songs = _channel
      .sharedAudio()
      .map(
        (audio) => Song.fromFile(
          path: audio['path']! as String,
          title: audio['name']! as String,
          isCopy: audio['isCopy']! as bool,
        ),
      )
      .asBroadcastStream();
}
