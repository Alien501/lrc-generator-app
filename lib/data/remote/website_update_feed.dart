import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/app_update.dart';
import '../../domain/repositories/update_feed.dart';

/// Reads `version.json`, which lives in the website's `public` folder.
class WebsiteUpdateFeed implements UpdateFeed {
  WebsiteUpdateFeed(this._client);

  static final address = Uri.https('lrc-gen.alien501.in', '/version.json');
  static const _timeout = Duration(seconds: 10);

  final http.Client _client;

  @override
  Future<AppUpdate> latest() async {
    final response = await _client.get(address).timeout(_timeout);
    if (response.statusCode != 200) throw http.ClientException('HTTP ${response.statusCode}', address);
    return AppUpdate.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }
}
