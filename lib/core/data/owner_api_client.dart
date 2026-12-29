import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class OwnerApiException implements Exception {
  const OwnerApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const {},
    this.requestId,
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, Object?> details;
  final String? requestId;
}

class OwnerApiClient {
  OwnerApiClient({
    required String baseUrl,
    http.Client? client,
    FlutterSecureStorage? secureStorage,
  }) : _baseUrl = baseUrl.trim().replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? http.Client(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _tokenKey = 'washaspot_owner_access_token';
  final String _baseUrl;
  final http.Client _client;
  final FlutterSecureStorage _secureStorage;

  Future<String?> pendingBatch(String key) => _secureStorage.read(key: key);
  Future<void> rememberBatch(String key, String value) =>
      _secureStorage.write(key: key, value: value);
  Future<void> forgetBatch(String key) => _secureStorage.delete(key: key);

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<String?> readAccessToken() => _secureStorage.read(key: _tokenKey);

  Future<void> saveAccessToken(String token) =>
      _secureStorage.write(key: _tokenKey, value: token);

  Future<void> clearAccessToken() => _secureStorage.delete(key: _tokenKey);

  Future<Map<String, Object?>> get(
    String path, {
    Map<String, String> query = const {},
    bool authenticated = true,
  }) => _send('GET', path, query: query, authenticated: authenticated);

  Future<Map<String, Object?>> post(
    String path, {
    Map<String, Object?> body = const {},
    Map<String, String> headers = const {},
    bool authenticated = true,
  }) => _send(
    'POST',
    path,
    body: body,
    headers: headers,
    authenticated: authenticated,
  );

  Future<Map<String, Object?>> postCredentials(
    String path,
    Map<String, Object?> body,
  ) => _send('POST', path, body: body, sensitive: true);

  Future<Map<String, Object?>> postMultipartFile(
    String path, {
    required String fieldName,
    required String filename,
    required Uint8List bytes,
  }) async {
    if (!isConfigured) {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'API_NOT_CONFIGURED',
        message: 'The owner API base URL has not been configured.',
      );
    }
    final token = await readAccessToken();
    if (token == null || token.isEmpty) {
      throw const OwnerApiException(
        statusCode: 401,
        code: 'AUTH_REQUIRED',
        message: 'Sign in to continue.',
      );
    }
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: filename),
      );
    late final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request));
    } on http.ClientException {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'NETWORK_UNAVAILABLE',
        message: 'The owner API could not be reached.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
      final json = decoded is Map<String, Object?>
          ? decoded
          : const <String, Object?>{};
      final error = json['error'] is Map<String, Object?>
          ? json['error']! as Map<String, Object?>
          : const <String, Object?>{};
      throw OwnerApiException(
        statusCode: response.statusCode,
        code: error['code']?.toString() ?? 'API_ERROR',
        message: error['message']?.toString() ?? 'The request failed.',
        details: error['details'] is Map<String, Object?>
            ? error['details']! as Map<String, Object?>
            : const {},
      );
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, Object?>) return decoded;
    } on FormatException {
      // A successful upload must return the asset record.
    }
    throw const OwnerApiException(
      statusCode: 502,
      code: 'INVALID_API_RESPONSE',
      message: 'The API response was invalid.',
    );
  }

  Future<Map<String, Object?>> patch(
    String path, {
    required Map<String, Object?> body,
    Map<String, String> headers = const {},
  }) => _send('PATCH', path, body: body, headers: headers);

  Future<Uint8List> getBytes(String path) async {
    return getExportBytes(path, accept: 'application/pdf');
  }

  Future<Uint8List> getExportBytes(
    String path, {
    required String accept,
  }) async {
    if (!isConfigured) {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'API_NOT_CONFIGURED',
        message: 'The owner API base URL has not been configured.',
      );
    }
    final uri = Uri.parse('$_baseUrl$path');
    final token = await readAccessToken();
    if (token == null || token.isEmpty) {
      throw const OwnerApiException(
        statusCode: 401,
        code: 'AUTH_REQUIRED',
        message: 'Sign in to continue.',
      );
    }
    late final http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: {'Accept': accept, 'Authorization': 'Bearer $token'},
      );
    } on http.ClientException {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'NETWORK_UNAVAILABLE',
        message: 'The owner API could not be reached.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decoded;
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        decoded = null;
      }
      final json = decoded is Map<String, Object?>
          ? decoded
          : const <String, Object?>{};
      final error = json['error'] is Map<String, Object?>
          ? json['error']! as Map<String, Object?>
          : const <String, Object?>{};
      throw OwnerApiException(
        statusCode: response.statusCode,
        code: error['code']?.toString() ?? 'API_ERROR',
        message: error['message']?.toString() ?? 'The request failed.',
        requestId: json['request_id']?.toString(),
      );
    }
    final contentType = response.headers['content-type'].toString();
    if (response.bodyBytes.isEmpty ||
        !accept.split(',').any((type) => contentType.contains(type.trim()))) {
      throw const OwnerApiException(
        statusCode: 502,
        code: 'INVALID_EXPORT_RESPONSE',
        message: 'The export response had an unsupported file type.',
      );
    }
    return response.bodyBytes;
  }

  Future<Map<String, Object?>> _send(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, Object?> body = const {},
    Map<String, String> headers = const {},
    bool authenticated = true,
    bool sensitive = false,
  }) async {
    if (!isConfigured) {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'API_NOT_CONFIGURED',
        message: 'The owner API base URL has not been configured.',
      );
    }
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    if (sensitive &&
        (uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty)) {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'GATEWAY_HTTPS_REQUIRED',
        message: 'Secure connection required.',
      );
    }
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      if (body.isNotEmpty) 'Content-Type': 'application/json',
      ...headers,
    };
    if (authenticated) {
      final token = await readAccessToken();
      if (token == null || token.isEmpty) {
        throw const OwnerApiException(
          statusCode: 401,
          code: 'AUTH_REQUIRED',
          message: 'Sign in to continue.',
        );
      }
      requestHeaders['Authorization'] = 'Bearer $token';
    }

    final encodedBody = body.isEmpty ? null : jsonEncode(body);
    late final http.Response response;
    try {
      response = switch (method) {
        'GET' => await _client.get(uri, headers: requestHeaders),
        'POST' when sensitive =>
          await _client
              .send(
                http.Request('POST', uri)
                  ..followRedirects = false
                  ..headers.addAll(requestHeaders)
                  ..body = encodedBody!,
              )
              .then(http.Response.fromStream)
              .timeout(const Duration(seconds: 20)),
        'POST' => await _client.post(
          uri,
          headers: requestHeaders,
          body: encodedBody,
        ),
        'PATCH' => await _client.patch(
          uri,
          headers: requestHeaders,
          body: encodedBody,
        ),
        _ => throw UnsupportedError('Unsupported owner API method: $method'),
      };
    } on TimeoutException {
      if (!sensitive) rethrow;
      throw const OwnerApiException(
        statusCode: 0,
        code: 'NETWORK_UNAVAILABLE',
        message: 'Check the connection and reload.',
      );
    } on http.ClientException {
      throw const OwnerApiException(
        statusCode: 0,
        code: 'NETWORK_UNAVAILABLE',
        message: 'The owner API could not be reached.',
      );
    }
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return const {};
      }
    }

    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }
    final json = decoded is Map<String, Object?>
        ? decoded
        : const <String, Object?>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = json['error'] is Map<String, Object?>
          ? json['error']! as Map<String, Object?>
          : const <String, Object?>{};
      final details = error['details'] is Map<String, Object?>
          ? error['details']! as Map<String, Object?>
          : const <String, Object?>{};
      throw OwnerApiException(
        statusCode: response.statusCode,
        code: error['code']?.toString() ?? 'API_ERROR',
        message: error['message']?.toString() ?? 'The request failed.',
        details: details,
        requestId: json['request_id']?.toString(),
      );
    }
    return json;
  }
}
