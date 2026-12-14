import 'package:flutter/foundation.dart';

/// Түлхүүр, хаягуудыг кодонд бичихгүй. env.json-оос уншина:
///   flutter run --dart-define-from-file=env.json
class Env {
  /// https://www.themoviedb.org → Settings → API → API Key (v3)
  static const tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');

  static const _movieApiUrl = String.fromEnvironment('MOVIE_API_URL');

  /// Манай Movie API (server/ хавтас). env.json-д MOVIE_API_URL өгөөгүй бол:
  /// - Android эмулятор: компьютерийн localhost нь 10.0.2.2
  /// - Chrome, Windows: localhost
  /// Жинхэнэ утсаар бол env.json-д компьютерийн IP-г бичнэ (http://192.168.x.x:5000).
  static String get movieApiUrl {
    if (_movieApiUrl.isNotEmpty) return _movieApiUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }
}
