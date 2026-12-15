import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

typedef Json = Map<String, dynamic>;

List<Json> objects(Object? value) => (value as List).cast<Json>();

class ApiError implements Exception {
  const ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

class QuizoraApi {
  QuizoraApi({http.Client? client, Uri? origin})
    : _client = client ?? http.Client(),
      origin = origin ?? _defaultOrigin();

  final http.Client _client;
  final Uri origin;
  String? token;

  static Uri _defaultOrigin() {
    const configured = String.fromEnvironment('QUIZORA_API_ORIGIN');
    if (configured.isNotEmpty) return Uri.parse(configured);
    if (kIsWeb) return Uri.base;
    return Uri.parse('http://10.0.2.2:8080');
  }

  Uri _url(String path) => origin.resolve('/api$path');

  Map<String, String> get _headers => {
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _send(String method, String path, Json? body) async {
    final request = http.Request(method, _url(path))..headers.addAll(_headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _exchange(request, timeout: path.startsWith('/assistance/ai/'));
  }

  Future<http.Response> _exchange(
    http.BaseRequest request, {
    bool timeout = false,
  }) async {
    late http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(Duration(seconds: timeout ? 65 : 15));
    } on TimeoutException {
      throw const ApiError('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      throw const ApiError('Impossible de joindre le serveur Quizora.');
    }
    if (response.statusCode >= 400) {
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
        final fields = (data['fields'] as List?)?.join('\n');
        if (fields != null && fields.isNotEmpty) throw ApiError(fields);
        if (data['detail'] case final String detail) throw ApiError(detail);
      } on FormatException {
        // Security responses may have no JSON body.
      }
      throw ApiError(switch (response.statusCode) {
        401 => 'Veuillez vous reconnecter.',
        403 => 'Accès refusé.',
        404 => 'Ressource introuvable.',
        _ => 'La demande a échoué (${response.statusCode}).',
      });
    }
    return response;
  }

  Future<dynamic> request(String method, String path, [Json? body]) async {
    final response = await _send(method, path, body);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<Json> get(String path) async => await request('GET', path) as Json;
  Future<List<Json>> list(String path) async =>
      objects(await request('GET', path));
  Future<Json> post(String path, [Json? body]) async =>
      await request('POST', path, body) as Json;
  Future<Json> put(String path, Json body) async =>
      await request('PUT', path, body) as Json;
  Future<Uint8List> download(String path) async =>
      (await _send('GET', path, null)).bodyBytes;

  Future<Json> upload(
    String path, {
    required Uint8List contents,
    required String filename,
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest('POST', _url(path))
      ..headers.addAll(_headers)
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes('file', contents, filename: filename),
      );
    final response = await _exchange(
      request,
      timeout: path.startsWith('/assistance/ai/'),
    );
    return jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  WebSocketChannel socket() {
    final endpoint = origin.resolve('/ws/live');
    return WebSocketChannel.connect(
      endpoint.replace(scheme: endpoint.scheme == 'https' ? 'wss' : 'ws'),
    );
  }

  String shareLink(String code) {
    const configured = String.fromEnvironment('QUIZORA_WEB_ORIGIN');
    final base = configured.isEmpty
        ? (kIsWeb ? Uri.base : origin)
        : Uri.parse(configured);
    return base.resolve('/?quiz=$code').toString();
  }

  void close() => _client.close();
}
