import 'package:flutter/foundation.dart';

/// Configuration de l'application.
///
/// L'URL du backend se règle à la compilation :
///   flutter run --dart-define=API_URL=https://api.baaralink.ml
/// Par défaut : l'émulateur Android joint la machine hôte via 10.0.2.2,
/// le web et iOS via localhost.
abstract final class AppConfig {
  static const String _apiUrlOverride = String.fromEnvironment('API_URL');

  static String get apiOrigin {
    if (_apiUrlOverride.isNotEmpty) return _apiUrlOverride.replaceAll(RegExp(r'/$'), '');
    if (kIsWeb) return 'http://localhost:8000';
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }

  static String get apiBase => '$apiOrigin/api/v1';

  static const String phonePrefix = '+223';
  static const int otpLength = 6;
  static const int otpResendSeconds = 60;
  static const String currency = 'FCFA';
}
