import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lrc_generator/data/remote/website_update_feed.dart';

void main() {
  test('reads version.json from the website', () async {
    final feed = WebsiteUpdateFeed(
      MockClient((request) async {
        expect(request.url.toString(), 'https://lrc-gen.alien501.in/version.json');
        return http.Response('{"version": "1.2.0", "url": "https://example.com/a"}', 200);
      }),
    );

    expect('${(await feed.latest()).version}', '1.2.0');
  });

  test('fails on an error, a web page or no connection', () {
    for (final client in [
      MockClient((_) async => http.Response('', 404)),
      MockClient((_) async => http.Response('<!doctype html>', 200)),
      MockClient((_) async => throw const SocketException('offline')),
    ]) {
      expect(WebsiteUpdateFeed(client).latest(), throwsException);
    }
  });
}
