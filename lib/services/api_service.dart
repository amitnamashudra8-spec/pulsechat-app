import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ApiService {
  static String baseUrl = 'https://lauren-clusters-guys-suppose.trycloudflare.com';
  static IO.Socket? socket;

  static void connectSocket(
    String phone, {
    Function(Map<String, dynamic>)? onNewMessage,
    Function(String)? onSeen,
    Function(Map<String, dynamic>)? onTyping,
    Function(Map<String, dynamic>)? onBroadcast,
    Function()? onUsersUpdated,
    Function()? onBanned,
  }) {
    socket?.disconnect();
    socket?.dispose();
    socket = IO.io(
      baseUrl,
      IO.OptionBuilder().setTransports(['websocket', 'polling']).disableAutoConnect().build(),
    );
    socket!.onConnect((_) => socket!.emit('register-socket', phone));
    socket!.on('new-message', (d) => onNewMessage?.call(Map<String, dynamic>.from(d)));
    socket!.on('message-sent-ack', (d) => onNewMessage?.call(Map<String, dynamic>.from(d)));
    socket!.on('messages-seen', (d) => onSeen?.call(d['by'] ?? ''));
    socket!.on('peer-typing', (d) => onTyping?.call(Map<String, dynamic>.from(d)));
    socket!.on('admin-notification', (d) => onBroadcast?.call(Map<String, dynamic>.from(d)));
    socket!.on('users-updated', (_) => onUsersUpdated?.call());
    socket!.on('force-logout', (_) => onBanned?.call());
    socket!.connect();
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final res = await http
        .post(Uri.parse('$baseUrl$path'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 10));
    return jsonDecode(res.body);
  }

  static Future<dynamic> get(String path) async {
    final res = await http.get(Uri.parse('$baseUrl$path')).timeout(const Duration(seconds: 10));
    return jsonDecode(res.body);
  }
}
