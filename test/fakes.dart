import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers dio requests from a handler, so tests never touch the network.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final (int, Object?) Function(RequestOptions o) handler;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${o.method} ${o.path} ${o.headers['Authorization'] ?? ''}'.trim());
    final (status, data) = handler(o);
    return ResponseBody.fromString(data == null ? '' : jsonEncode(data), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object> apiError(String code, [Object? details]) => {
      'error': {'code': code, 'message': 'm', 'details': ?details},
    };
