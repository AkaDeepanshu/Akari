import 'dart:async';
import 'dart:io';

import 'package:akari/core/models/network_status.dart';
import 'package:http/http.dart' as http;

/// Lightweight connectivity probe — uses HTTPS reachability to Jotoba.
class NetworkStatusService {
  NetworkStatusService({http.Client? client, Duration? timeout})
      : _client = client ?? http.Client(),
        _timeout = timeout ?? const Duration(seconds: 6);

  final http.Client _client;
  final Duration _timeout;

  Future<NetworkStatus> check() async {
    try {
      final response = await _client
          .head(Uri.parse('https://jotoba.de'))
          .timeout(_timeout);
      if (response.statusCode >= 200 && response.statusCode < 500) {
        return NetworkStatus.online;
      }
      return NetworkStatus.offline;
    } on SocketException {
      return NetworkStatus.offline;
    } on TimeoutException {
      return NetworkStatus.offline;
    } catch (_) {
      // Some networks block HEAD — try a tiny POST as fallback.
      try {
        final response = await _client
            .post(
              Uri.parse('https://jotoba.de/api/search/words'),
              headers: {'Content-Type': 'application/json'},
              body: '{"query":"a","language":"English","no_english":false}',
            )
            .timeout(_timeout);
        if (response.statusCode >= 200 && response.statusCode < 500) {
          return NetworkStatus.online;
        }
      } catch (_) {}
      return NetworkStatus.unknown;
    }
  }

  void dispose() => _client.close();
}
