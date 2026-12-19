import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/data/drafts/draft_codec.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';

void main() {
  test('a draft survives being written and read back', () {
    final session = const SyncSession().withPlainText('hi you\nsecond').withMode(SyncMode.word).track(3, 1.25);

    final restored = DraftCodec.decode(DraftCodec.encode('/music/a.mp3', session));

    expect(restored.mode, SyncMode.word);
    expect(restored.activeLine, session.activeLine);
    expect(restored.tracker, 3);
    expect(restored.text, 'hi you\nsecond');
    expect(restored.current!.words.first.time, 1.25);
    expect(restored.current!.words.first.end, 1.25);
    expect(restored.current!.words.last.time, isNull);
  });

  test('singers, syllables and background vocals survive a draft', () {
    final session = SyncSession.fromText(
      '<tt xmlns="http://www.w3.org/ns/ttml" xmlns:ttm="http://www.w3.org/ns/ttml#metadata"><body><div>'
      '<p begin="1" ttm:agent="v2"><span begin="1" end="2">fan</span><span begin="2" end="3">cy</span> '
      '<span ttm:role="x-bg"><span begin="3" end="4">ooh</span></span></p></div></body></tt>',
    ).renameSinger('v2', 'Brian');

    final restored = DraftCodec.decode(DraftCodec.encode('id', session));
    final line = restored.lines.first;

    expect(line.singer, 'v2');
    expect(line.words.map((w) => (w.joinsNext, w.background)), [(true, false), (false, false), (false, true)]);
    expect(restored.singers.firstWhere((s) => s.id == 'v2').name, 'Brian');
  });
}
