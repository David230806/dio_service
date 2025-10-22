import 'dart:async';
import 'dart:io';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class TestServer {
  late final HttpServer _server;
  late final Uri baseUri;
  Future<void> Function(HttpRequest request)? handler;

  static Future<TestServer> start() async {
    final server = TestServer();
    server._server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.baseUri = Uri.parse('http://127.0.0.1:${server._server.port}');
    // ignore: unawaited_futures
    server._loop();
    return server;
  }

  Future<void> _loop() async {
    await for (final req in _server) {
      final h = handler;
      if (h != null) {
        await h(req);
      } else {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      }
    }
  }

  String url(String path) {
    if (path.startsWith('http')) return path;
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    return baseUri.replace(path: '/$normalized').toString();
  }

  Future<void> close() async {
    await _server.close(force: true);
  }
}

class FakePathProviderPlatform extends PathProviderPlatform {
  FakePathProviderPlatform(this._documentsDirPath);

  final String _documentsDirPath;

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return _documentsDirPath;
  }
}
