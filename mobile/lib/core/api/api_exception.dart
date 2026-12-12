import 'package:dio/dio.dart';

/// Erreur API normalisée, avec un message lisible en français.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetwork => statusCode == null;

  @override
  String toString() => message;

  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const ApiException('Connexion impossible. Vérifiez votre réseau.');
      default:
        break;
    }
    final res = e.response;
    if (res == null) return const ApiException('Une erreur inattendue est survenue.');

    final status = res.statusCode;
    final data = res.data;
    final fields = <String, List<String>>{};
    String? message;

    if (data is Map) {
      // DRF : {"detail": "..."} ou {"error": "..."} ou {"champ": ["msg"]}
      for (final key in const ['detail', 'error', 'message']) {
        final v = data[key];
        if (v is String && v.isNotEmpty) {
          message = v;
          break;
        }
      }
      data.forEach((k, v) {
        if (v is List && v.isNotEmpty) {
          fields[k.toString()] = v.map((x) => x.toString()).toList();
        } else if (v is String && !const ['detail', 'error', 'message'].contains(k)) {
          fields[k.toString()] = [v];
        }
      });
      message ??= fields.isNotEmpty ? fields.values.first.first : null;
    }

    message ??= switch (status) {
      401 => 'Session expirée. Reconnectez-vous.',
      403 => 'Action non autorisée.',
      404 => 'Ressource introuvable.',
      429 => 'Trop de tentatives. Patientez un instant.',
      final s? when s >= 500 => 'Le serveur rencontre un problème. Réessayez plus tard.',
      _ => 'Une erreur est survenue.',
    };
    return ApiException(message, statusCode: status, fieldErrors: fields);
  }
}
