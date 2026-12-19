import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/repositories/lyrics_search.dart';

/// GET requests that identify the app, as LRCLIB and lrc.red ask, and fail with readable messages.
class RemoteJson {
  RemoteJson(this._client);

  static const userAgent = 'LRC Generator Mobile/0.1 (https://github.com/Alien501/lrc-generator)';
  static const _timeout = Duration(seconds: 15);

  final http.Client _client;

  Future<Object?> get(Uri uri, {required String provider}) async {
    final body = await getText(uri, provider: provider);
    return body == null ? null : jsonDecode(body);
  }

  /// The response body, or null on 404.
  Future<String?> getText(Uri uri, {required String provider}) async {
    final http.Response response;
    try {
      response = await _client.get(uri, headers: {'User-Agent': userAgent}).timeout(_timeout);
    } on Exception {
      throw LyricsSearchException('$provider could not be reached.');
    }
    return switch (response.statusCode) {
      200 => utf8.decode(response.bodyBytes),
      404 => null,
      429 => throw LyricsSearchException('$provider is busy. Try again in a minute.'),
      _ => throw LyricsSearchException('$provider answered ${response.statusCode}.'),
    };
  }
}
