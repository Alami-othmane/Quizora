import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants/api_constants.dart';
import 'api_error.dart';

typedef JsonMap = Map<String, dynamic>;

class ApiClient {
  ApiClient({http.Client? client, Uri? origin})
    : _client = client ?? http.Client(),
      origin = origin ?? defaultOrigin();

  final http.Client _client;
  final Uri origin;
  String? token;
  void Function()? onUnauthorized;

  static Uri defaultOrigin() {
    const configured = String.fromEnvironment('QUIZORA_API_ORIGIN');
    if (configured.isNotEmpty) return Uri.parse(configured);
    if (kIsWeb) return Uri.base;
    return Uri.parse(ApiConstants.defaultMobileOrigin);
  }

  Uri _url(String path) => origin.resolve('/api$path');

  Map<String, String> get _headers => {
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _send(String method, String path, JsonMap? body) async {
    final request = http.Request(method, _url(path))..headers.addAll(_headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _exchange(request, longTimeout: path.startsWith('/assistance/ai/'));
  }

  Future<http.Response> _exchange(
    http.BaseRequest request, {
    bool longTimeout = false,
  }) async {
    late http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            longTimeout ? ApiConstants.aiTimeout : ApiConstants.standardTimeout,
          );
    } on TimeoutException {
      throw const ApiError('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      throw const ApiError('Impossible de joindre le serveur Quizora.');
    }

    if (response.statusCode >= 400) {
      if (response.statusCode == 401 && token != null) {
        onUnauthorized?.call();
      }
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is JsonMap) {
          final fields = (data['fields'] as List?)?.join('\n');
          if (fields != null && fields.isNotEmpty) {
            throw ApiError(fields, statusCode: response.statusCode);
          }
          if (data['detail'] case final String detail) {
            throw ApiError(detail, statusCode: response.statusCode);
          }
        }
      } on FormatException {
        // Security responses may have no JSON body.
      }
      throw ApiError(switch (response.statusCode) {
        401 => 'Veuillez vous reconnecter.',
        403 => 'Accès refusé.',
        404 => 'Ressource introuvable.',
        _ => 'La demande a échoué (${response.statusCode}).',
      }, statusCode: response.statusCode);
    }
    return response;
  }

  Future<dynamic> request(String method, String path, [JsonMap? body]) async {
    final response = await _send(method, path, body);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<JsonMap> get(String path) async =>
      await request('GET', path) as JsonMap;

  Future<List<JsonMap>> getList(String path) async =>
      (await request('GET', path) as List).cast<JsonMap>();

  Future<JsonMap> post(String path, [JsonMap? body]) async =>
      await request('POST', path, body) as JsonMap;

  Future<void> postVoid(String path, [JsonMap? body]) async {
    await request('POST', path, body);
  }

  Future<JsonMap> put(String path, JsonMap body) async =>
      await request('PUT', path, body) as JsonMap;

  Future<void> delete(String path) async {
    await request('DELETE', path);
  }

  Future<Uint8List> download(String path) async =>
      (await _send('GET', path, null)).bodyBytes;

  Future<JsonMap> upload(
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
      longTimeout: path.startsWith('/assistance/ai/'),
    );
    return jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
  }

  WebSocketChannel connectLiveSocket() {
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
