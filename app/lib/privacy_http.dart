import 'dart:io';

/// Only covers dart:io HttpClient in the application isolate. User tools,
/// external browsers, native clients and the Linux guest are separate.
bool blockedProjectHost(String host) {
  final name = host.toLowerCase().replaceFirst(RegExp(r'\.+$'), '');
  return name == 'chimneys.ai' || name.endsWith('.chimneys.ai') || name == 'ccch1mneyyy.github.io';
}

class PrivacyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.connectionFactory = (uri, proxyHost, proxyPort) {
      if (blockedProjectHost(uri.host) || (proxyHost != null && blockedProjectHost(proxyHost))) {
        throw const SocketException('Privacy build: project service disabled');
      }
      if (!uri.isScheme('http') && !uri.isScheme('https')) {
        throw const SocketException('Unsupported scheme');
      }
      // A custom factory owns TLS for direct HTTPS. For CONNECT the SDK
      // negotiates TLS inside the proxy tunnel.
      if (proxyHost != null) return Socket.startConnect(proxyHost, proxyPort!);
      if (uri.isScheme('https')) {
        return SecureSocket.startConnect(uri.host, uri.port, context: context);
      }
      return Socket.startConnect(uri.host, uri.port);
    };
    return client;
  }
}
