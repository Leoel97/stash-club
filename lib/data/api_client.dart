import 'dart:async';
import 'dart:convert';

import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

/// Errore restituito dall'API o dalla rete.
/// [status] 0 = nessuna risposta (offline, timeout). [code] è il codice
/// del backend (es. `username_taken`), tradotto in testo dalla UI.
class ApiException implements Exception {
  const ApiException(this.status, this.code, [this.data]);
  final int status;
  final String code;
  final Map<String, dynamic>? data;

  bool get isNetwork => status == 0;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Client HTTP minimale verso il Worker: JSON in/out, token di sessione
/// nell'header Authorization, timeout, errori uniformi.
class ApiClient {
  ApiClient(this.baseUrl, {http.Client? client}) : _http = client ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  /// Token di sessione (null = utente non collegato).
  String? token;

  /// Chiamato quando il server rifiuta il token (scaduto o account cancellato).
  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(String path) => _send('GET', path);
  Future<Map<String, dynamic>> post(String path, [Object? body]) => _send('POST', path, body);
  Future<Map<String, dynamic>> put(String path, Object body) => _send('PUT', path, body);
  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// Invio "multipart" (campi di testo + file), usato per gli spot con foto.
  Future<Map<String, dynamic>> postMultipart(String path, Map<String, String> fields, List<ApiFile> files) {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'))..fields.addAll(fields);
    for (final f in files) {
      req.files.add(http.MultipartFile.fromBytes(f.field, f.bytes, filename: f.filename, contentType: _mediaType(f.mime)));
    }
    return _run(req, timeout: const Duration(seconds: 60));
  }

  Future<Map<String, dynamic>> _send(String method, String path, [Object? body]) {
    final req = http.Request(method, Uri.parse('$baseUrl$path'));
    if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    return _run(req);
  }

  Future<Map<String, dynamic>> _run(http.BaseRequest req, {Duration timeout = const Duration(seconds: 20)}) async {
    req.headers['accept'] = 'application/json';
    final t = token;
    if (t != null) req.headers['authorization'] = 'Bearer $t';

    final http.Response res;
    try {
      final streamed = await _http.send(req).timeout(timeout);
      res = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(0, 'timeout');
    } catch (_) {
      throw const ApiException(0, 'network');
    }

    Map<String, dynamic> data = const {};
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (res.statusCode >= 400) {
      if (res.statusCode == 401 && t != null) onUnauthorized?.call();
      throw ApiException(res.statusCode, (data['error'] as String?) ?? 'http_${res.statusCode}', data);
    }
    return data;
  }
}

/// Un file da inviare con [ApiClient.postMultipart].
class ApiFile {
  const ApiFile({required this.field, required this.bytes, required this.mime, required this.filename});
  final String field;
  final Uint8List bytes;
  final String mime;
  final String filename;
}

MediaType _mediaType(String mime) {
  final parts = mime.split('/');
  return MediaType(parts.first, parts.length > 1 ? parts[1] : 'octet-stream');
}
