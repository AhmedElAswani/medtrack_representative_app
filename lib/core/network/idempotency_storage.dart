import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class IdempotencyStorage {
  static final _random = Random.secure();

  Future<String> getOrCreate({
    required String operation,
    required Map<String, Object?> body,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final storageKey = 'idempotency.$operation';
    final serialized = preferences.getString(storageKey);

    if (serialized != null) {
      final entry = jsonDecode(serialized);
      if (entry is! Map || entry['key'] is! String || entry['body'] is! Map) {
        throw const IdempotencyException(
          'A saved request could not be read. Contact support before retrying.',
        );
      }
      final savedBody = entry['body'].map(
        (key, value) => MapEntry(key.toString(), value),
      );
      if (_canonicalJson(savedBody) != _canonicalJson(body)) {
        throw const IdempotencyException(
          'A previous request is still pending. Retry it with the same details.',
        );
      }
      return entry['key'] as String;
    }

    final key = base64UrlEncode(
      List<int>.generate(32, (_) => _random.nextInt(256)),
    ).replaceAll('=', '');
    await preferences.setString(
      storageKey,
      jsonEncode({'key': key, 'body': body}),
    );
    return key;
  }

  Future<void> clear(String operation) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('idempotency.$operation');
  }

  String _canonicalJson(Map<dynamic, dynamic> body) {
    final keys = body.keys.map((key) => key.toString()).toList()..sort();
    return jsonEncode({for (final key in keys) key: body[key]});
  }
}

class IdempotencyException implements Exception {
  const IdempotencyException(this.message);

  final String message;

  @override
  String toString() => message;
}
