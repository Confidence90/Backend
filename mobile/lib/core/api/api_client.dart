import 'dart:async';

import 'package:dio/dio.dart';

import '../config.dart';
import 'api_exception.dart';
import 'token_store.dart';

/// Client HTTP de l'API Django (DRF + SimpleJWT).
///
/// - Ajoute `Authorization: Bearer <access>` à chaque requête.
/// - Sur un 401, rafraîchit le jeton une seule fois (verrou partagé entre
///   requêtes simultanées), puis rejoue la requête.
/// - Si le rafraîchissement échoue, vide la session et appelle [onSessionExpired].
class ApiClient {
  ApiClient(this._tokens, {this.onSessionExpired}) {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBase,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ));
    _dio.interceptors.add(QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        if (options.extra['auth'] != false) {
          final token = await _tokens.access;
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        final req = err.requestOptions;
        final retriable = err.response?.statusCode == 401 &&
            req.extra['auth'] != false &&
            req.extra['retried'] != true &&
            !req.path.contains('/auth/');
        if (!retriable) return handler.next(err);

        final newAccess = await _refreshAccess();
        if (newAccess == null) return handler.next(err);
        try {
          req.headers['Authorization'] = 'Bearer $newAccess';
          req.extra['retried'] = true;
          handler.resolve(await _dio.fetch(req));
        } on DioException catch (e) {
          handler.next(e);
        }
      },
    ));
  }

  final TokenStore _tokens;
  final void Function()? onSessionExpired;
  late final Dio _dio;
  Future<String?>? _refreshing;

  Future<String?> _refreshAccess() {
    return _refreshing ??= () async {
      try {
        final refresh = await _tokens.refresh;
        if (refresh == null) throw StateError('no refresh');
        final res = await Dio(BaseOptions(baseUrl: AppConfig.apiBase))
            .post('/auth/token/refresh/', data: {'refresh': refresh});
        final access = res.data['access'] as String;
        // ROTATE_REFRESH_TOKENS=True côté Django : un nouveau refresh est renvoyé.
        await _tokens.save(access: access, refresh: res.data['refresh'] as String?);
        return access;
      } catch (_) {
        await _tokens.clear();
        onSessionExpired?.call();
        return null;
      } finally {
        _refreshing = null;
      }
    }();
  }

  Future<T> _wrap<T>(Future<Response<dynamic>> Function() call, T Function(dynamic data) parse) async {
    try {
      final res = await call();
      return parse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<T> get<T>(String path, T Function(dynamic) parse, {Map<String, dynamic>? query, bool auth = true}) =>
      _wrap(() => _dio.get(path, queryParameters: _clean(query), options: Options(extra: {'auth': auth})), parse);

  Future<T> post<T>(String path, T Function(dynamic) parse, {Object? data, bool auth = true}) =>
      _wrap(() => _dio.post(path, data: data, options: Options(extra: {'auth': auth})), parse);

  Future<T> patch<T>(String path, T Function(dynamic) parse, {Object? data}) =>
      _wrap(() => _dio.patch(path, data: data ?? const {}), parse);

  static Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    return Map.fromEntries(q.entries.where((e) => e.value != null && e.value != ''));
  }
}
