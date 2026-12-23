import 'dart:io';

import '../app/lib/privacy_http.dart';

Future<void> main() async {
  for (final name in ['chimneys.ai', 'GO.chimneys.ai.', 'dl.chimneys.ai', 'ccch1mneyyy.github.io']) {
    if (!blockedProjectHost(name)) throw StateError('allowed $name');
  }
  for (final name in ['api.deepseek.com', '127.0.0.1', 'localhost', 'notchimneys.ai']) {
    if (blockedProjectHost(name)) throw StateError('denied $name');
  }
  HttpOverrides.global = PrivacyHttpOverrides();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) => request.response.close());
  final client = HttpClient()..findProxy = (_) => 'DIRECT';
  try {
    final local = await client.getUrl(Uri.parse('http://127.0.0.1:${server.port}/'));
    final response = await local.close();
    await response.drain<void>();
    if (response.statusCode != 200) throw StateError('local engine blocked');
    // A fake TLS endpoint must receive a TLS handshake, never a plain GET.
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final first = probe.first.then((socket) async {
      final bytes = await socket.first;
      socket.destroy();
      return bytes.first;
    });
    try {
      final request = await client.getUrl(Uri.parse('https://127.0.0.1:${probe.port}/'));
      await request.close();
      throw StateError('Invalid TLS accepted');
    } on IOException {
      if (await first.timeout(const Duration(seconds: 5)) != 22) throw StateError('Missing TLS handshake');
    } finally {
      await probe.close();
    }
    try {
      await client.getUrl(Uri.parse('https://go.chimneys.ai/'));
      throw StateError('host filter bypassed');
    } on SocketException catch (e) {
      if (!e.message.contains('Privacy build')) rethrow;
    }
  } finally {
    client.close(force: true);
    await server.close(force: true);
    HttpOverrides.global = null;
  }
}
