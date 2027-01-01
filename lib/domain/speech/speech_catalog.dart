import 'speech_model.dart';

/// Every file auto-sync can use, from TinyASR's model release. Sizes and checksums are those published there.
const speechModels = [
  SpeechModel(
    file: 'silero_vad.onnx.gz',
    languages: [],
    size: 1936861,
    sha256: '4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13',
    voiceDetection: true,
  ),
  SpeechModel(
    file: 'am.tzf.gz',
    languages: ['Amharic'],
    size: 36730123,
    sha256: '51a75b6df8bdc1b1d220015c5a9849499dfe63b8e1c59b7e9d4fa5777f6bb827',
  ),
  SpeechModel(
    file: 'ar.tzf.gz',
    languages: ['Arabic'],
    size: 31288180,
    sha256: 'ab77dcb6a17fd2b4b0d0ecf1534f6b1147ab28dbabcd6e5a4c4340bdd5eeb4e3',
  ),
  SpeechModel(
    file: 'be.tzf.gz',
    languages: ['Belarusian'],
    size: 36771925,
    sha256: '550c75a2e67f7d9a8f9a294a30d174ea3d4e6823035ce7905581f034c406f744',
  ),
  SpeechModel(
    file: 'bn.tzf.gz',
    languages: ['Bengali'],
    size: 35834382,
    sha256: 'acf676cdf33b97072f83224a5af7af105f1a4d86d7e448b6a4afc5d387cba791',
  ),
  SpeechModel(
    file: 'bg-sr-hr-bs-sl-mk.tzf.gz',
    languages: ['Bulgarian', 'Serbian', 'Croatian', 'Bosnian', 'Slovenian', 'Macedonian'],
    size: 36792910,
    sha256: '5a0818f88129b4ca15a6e5684901329a056661d9b8b8025d69ac8bb242d9d189',
  ),
  SpeechModel(
    file: 'my.tzf.gz',
    languages: ['Burmese'],
    size: 35838550,
    sha256: 'd0deec7b8c745e5f66424c3b98e745d300b0c5f881372a040216dfcbdffda7ce',
  ),
  SpeechModel(
    file: 'yue.tzf.gz',
    languages: ['Cantonese'],
    size: 39728127,
    sha256: '8e7cce5aed5c546930259bb7f0eb5073b72194c2a403775b5b30e00c32fec29e',
  ),
  SpeechModel(
    file: 'zh.tzf.gz',
    languages: ['Chinese'],
    size: 37248428,
    sha256: '533cd1ccf30fc6f4e0308dfa81f80f0323bacc51a927c1850a24e7a8e176bb59',
  ),
  SpeechModel(
    file: 'nl-sv-no-da-is-af.tzf.gz',
    languages: ['Dutch', 'Swedish', 'Norwegian', 'Danish', 'Icelandic', 'Afrikaans'],
    size: 38278216,
    sha256: 'f3953e13b986071c11fc333ae6d9ca973fc0a67e9364fb5203e4ac7082e8d234',
  ),
  SpeechModel(
    file: 'en-es-it-pt.tzf.gz',
    languages: ['English', 'Spanish', 'Italian', 'Portuguese'],
    size: 32201841,
    sha256: '7f2dcfcf16abd076769291aff538afa48ae08697c1ec69b90c7b9896f28b2e20',
  ),
  SpeechModel(
    file: 'en-fa.tzf.gz',
    languages: ['English', 'Persian'],
    size: 30111631,
    sha256: '026ec5da9f9eede7619f2c18e1fe2766a389dd6368f998572d2edc7cb9e36411',
  ),
  SpeechModel(
    file: 'en-km.tzf.gz',
    languages: ['English', 'Khmer'],
    size: 30127841,
    sha256: '3c967ecf85208ef859f8610084df306b844f01a82f072aeda1413f960774d590',
  ),
  SpeechModel(
    file: 'en-ru-uk.tzf.gz',
    languages: ['English', 'Russian', 'Ukrainian'],
    size: 33400935,
    sha256: '5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53',
  ),
  SpeechModel(
    file: 'fr-de.tzf.gz',
    languages: ['French', 'German'],
    size: 32274593,
    sha256: 'bad824503ae2250abab9004e36e863746e540209e01200a2294314e185a6b226',
  ),
  SpeechModel(
    file: 'ka-hy.tzf.gz',
    languages: ['Georgian', 'Armenian'],
    size: 36813389,
    sha256: '28977ea8f4dae34968e1bc8f717dc8c34773fdbad97e5991c4fa369e22e5d73b',
  ),
  SpeechModel(
    file: 'el.tzf.gz',
    languages: ['Greek'],
    size: 35845004,
    sha256: 'd3f8672c1908d2bcc34c92ee33b32ea89deea0c0e94559b923d5b4a7f3cc2361',
  ),
  SpeechModel(
    file: 'gu-bn-pa-si-or-as.tzf.gz',
    languages: ['Gujarati', 'Bengali', 'Punjabi', 'Sinhala', 'Odia', 'Assamese'],
    size: 38290793,
    sha256: '5199fb8981ed019731d7baa1b078043607814b9c10ee76f0ef741a4583d9c83d',
  ),
  SpeechModel(
    file: 'he.tzf.gz',
    languages: ['Hebrew'],
    size: 37799563,
    sha256: 'dcda824d137c690816796803af6dfccaab82beb3a1d9387e446803b12aa2d365',
  ),
  SpeechModel(
    file: 'hi-mr-ur.tzf.gz',
    languages: ['Hindi', 'Marathi', 'Urdu'],
    size: 31845582,
    sha256: 'e3e961db0dfb0fc7508b70015280a1e7aae97d5a458840ca08b7d475e59a94ed',
  ),
  SpeechModel(
    file: 'hu-fi-et.tzf.gz',
    languages: ['Hungarian', 'Finnish', 'Estonian'],
    size: 37774766,
    sha256: '1a9748a89206e1dd0d34111d36e9c26e6ce81118da9258287601adcaaebca353',
  ),
  SpeechModel(
    file: 'id-ms.tzf.gz',
    languages: ['Indonesian', 'Malay'],
    size: 31307736,
    sha256: '5f4dc3a9a59b4ffbac3dfcef3cbd487c1859cb3967f38c1400e7a85230ae7eac',
  ),
  SpeechModel(
    file: 'ja.tzf.gz',
    languages: ['Japanese'],
    size: 38764152,
    sha256: 'a45ae9ceefd835f445129186d305162ee40a2c7603b2c8bd762e4a51cbb303d7',
  ),
  SpeechModel(
    file: 'kk-ky.tzf.gz',
    languages: ['Kazakh', 'Kyrgyz'],
    size: 37766858,
    sha256: '9af0bc3bb49824d7c5e02a9f81118b19d5d8984af75479a8ab18e8e0ccc7bd12',
  ),
  SpeechModel(
    file: 'ko.tzf.gz',
    languages: ['Korean'],
    size: 37771646,
    sha256: '90628502ceb88b0d06f7d47a0d01f2a2c5be7ff5df940050c8a58837396a24f0',
  ),
  SpeechModel(
    file: 'ku.tzf.gz',
    languages: ['Kurdish'],
    size: 36787158,
    sha256: '142e1985f19571e75761fecd7d40d27d67f6c21090e4245cdebbb28205b08ae8',
  ),
  SpeechModel(
    file: 'lt-lv.tzf.gz',
    languages: ['Lithuanian', 'Latvian'],
    size: 36807639,
    sha256: '908d833e27a77289c20ff114b9567e45836d33eb7b79af037df649906b7d6991',
  ),
  SpeechModel(
    file: 'mn.tzf.gz',
    languages: ['Mongolian'],
    size: 36715471,
    sha256: '4ad0c074a4996f2e7de27a96504b5967fb53dc218b1c701c7c7b34d87f50f295',
  ),
  SpeechModel(
    file: 'fa.tzf.gz',
    languages: ['Persian'],
    size: 35815690,
    sha256: '88dce8f9af55e337f325834222808017fe5764a35e5a8ac52375b4779808e71f',
  ),
  SpeechModel(
    file: 'pl-cs-sk.tzf.gz',
    languages: ['Polish', 'Czech', 'Slovak'],
    size: 31813763,
    sha256: '66ecf9a7b787e9dc77e8b1eb56357e38f309101ea8c531825b34961f8da891fd',
  ),
  SpeechModel(
    file: 'ro-sq.tzf.gz',
    languages: ['Romanian', 'Albanian'],
    size: 36809390,
    sha256: '3ded1e7a2330cf38ebabbf1521d90f91ab6f3c32fbf01be009910fc190546d91',
  ),
  SpeechModel(
    file: 'tg.tzf.gz',
    languages: ['Tajik'],
    size: 36742394,
    sha256: '362f72d70df36b7c7dfeb78b440165d2c3035468dcb39eed0997aa371ebe2f69',
  ),
  SpeechModel(
    file: 'ta-te-kn-ml.tzf.gz',
    languages: ['Tamil', 'Telugu', 'Kannada', 'Malayalam'],
    size: 38749394,
    sha256: '650a602c38c3472f0edc7aed79419fa059dc1b8887dc2e49e2333503add04853',
  ),
  SpeechModel(
    file: 'tt-ba.tzf.gz',
    languages: ['Tatar', 'Bashkir'],
    size: 37754681,
    sha256: '3417ec872ce7cd9fff0935534a01d788d05b66d5c3e1b6c84f2b46d020442052',
  ),
  SpeechModel(
    file: 'th-lo.tzf.gz',
    languages: ['Thai', 'Lao'],
    size: 36804870,
    sha256: '0293cfe94a3a344c308365e348570427d6436f7bcc737da961d69eedc4c2b7d8',
  ),
  SpeechModel(
    file: 'tr-az.tzf.gz',
    languages: ['Turkish', 'Azerbaijani'],
    size: 31313496,
    sha256: '8c24de3262e4615cb0734a32be7ebf9e48eaddf60d9a9bfd4f95d16bb0691a78',
  ),
  SpeechModel(
    file: 'tk.tzf.gz',
    languages: ['Turkmen'],
    size: 36778359,
    sha256: '17c8a03f92f6a80f3d20536fea81b685b8fe801f7b2226c767cf0f27fb27c967',
  ),
  SpeechModel(
    file: 'uz.tzf.gz',
    languages: ['Uzbek'],
    size: 34192838,
    sha256: '28593eb4d94907077162a508c3953913e25ee1ae7e1c49888812e86e4a955546',
  ),
  SpeechModel(
    file: 'vi.tzf.gz',
    languages: ['Vietnamese'],
    size: 36794068,
    sha256: '57435cb0ccc03aabd571b15fe550dcb5474f7abc75d4e7f541aaa7d5cf6d25fe',
  ),
];

/// A language auto-sync can listen in, and the model that has it.
typedef SpeechLanguage = ({String name, String code, SpeechModel model});

/// Every language auto-sync can listen in, each once, English first (it is what auto-sync hears best), then by name.
/// A language in several packs comes from a downloaded one ([installed] is by [SpeechModel.file]) if there is one, else
/// from the pack with the fewest other languages, which is the one made most for it; English from the measured pack.
List<SpeechLanguage> speechLanguages(Iterable<String> installed) {
  final byName = <String, SpeechLanguage>{};
  for (final model in speechModels.where((m) => !m.voiceDetection)) {
    for (final (i, name) in model.languages.indexed) {
      final language = (name: name, code: model.codes[i], model: model);
      final current = byName[name];
      if (current == null || _better(language.model, current.model, installed)) byName[name] = language;
    }
  }
  return byName.values.toList()..sort(
    (a, b) => a.code == 'en'
        ? -1
        : b.code == 'en'
        ? 1
        : a.name.compareTo(b.name),
  );
}

bool _better(SpeechModel model, SpeechModel than, Iterable<String> installed) {
  final (has, thanHas) = (installed.contains(model.file), installed.contains(than.file));
  if (has != thanHas) return has;
  if (model == englishModel || than == englishModel) return model == englishModel;
  return model.languages.length < than.languages.length;
}

/// The languages of the downloaded models, as [speechLanguages] gives them.
List<SpeechLanguage> installedLanguages(Iterable<String> installed) =>
    speechLanguages(installed).where((l) => installed.contains(l.model.file)).toList();

/// What auto-sync offers to download first: the English pack its accuracy was measured with.
final englishModel = speechModels.firstWhere((m) => m.file == 'en-ru-uk.tzf.gz');
