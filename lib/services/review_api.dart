import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/movie.dart';
import '../models/review.dart';
import 'tmdb_service.dart' show ApiException;

/// Манай Movie API (төслийн server/ хавтас, Node.js + Express).
/// Endpoint-ууд: GET/POST /movies, GET/POST /movies/{id}/reviews,
/// DELETE /reviews/{id}, GET/POST /genres.
///
/// TMDB-ийн кино манай API-д нэр, оноор нь холбогдоно. Хэрэв манай
/// санд тухайн кино байхгүй бол анхны сэтгэгдэл бичих үед автоматаар нэмнэ.
class ReviewApi {
  ReviewApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String get baseUrl => Env.movieApiUrl;

  /// Апп нээгдэхэд серверийг урьдчилан сэрээнэ (хариуг хүлээхгүй).
  static void wakeUp() {
    final uri = Uri.parse('${Env.movieApiUrl}/health');
    http.get(uri).timeout(const Duration(seconds: 70)).ignore();
  }

  Uri _uri(String path, [Map<String, String>? params]) {
    final base = Uri.parse(baseUrl);
    final prefix = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(
      path: '$prefix$path',
      queryParameters: params,
    );
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? params,
    Map<String, dynamic>? body,
  }) async {
    final uri = _uri(path, params);
    const headers = {'Content-Type': 'application/json'};
    final http.Response res;

    try {
      final request = switch (method) {
        'POST' => _client.post(uri, headers: headers, body: jsonEncode(body)),
        'PATCH' => _client.patch(uri, headers: headers, body: jsonEncode(body)),
        'DELETE' => _client.delete(uri),
        _ => _client.get(uri),
      };
      // Render-ийн үнэгүй сервер унтсан бол сэрэхэд ~1 минут болдог.
      res = await request.timeout(const Duration(seconds: 70));
    } catch (_) {
      throw ApiException(
        'Movie API-тай холбогдож чадсангүй ($baseUrl). '
        'Сервер асаалттай эсэхийг шалгана уу.',
      );
    }

    final text = utf8.decode(res.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);

    if (res.statusCode >= 400) {
      final message = data is Map<String, dynamic> ? data['message'] : null;
      throw ApiException(
        message?.toString() ?? 'Movie API алдаа буцаалаа (${res.statusCode}).',
      );
    }
    return data;
  }

  /// Манай санд байгаа тухайн киноны ID. Олдохгүй бол null.
  Future<int?> findMovieId(Movie movie) async {
    final data = await _send('GET', '/movies', params: {
      'q': movie.title,
      'limit': '20',
      if (movie.year >= 1900) 'minYear': '${movie.year}',
      if (movie.year >= 1900) 'maxYear': '${movie.year}',
    }) as Map<String, dynamic>;

    final items = (data['data'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    for (final item in items) {
      final title = (item['title'] as String).toLowerCase().trim();
      if (title == movie.title.toLowerCase().trim()) {
        return (item['id'] as num).toInt();
      }
    }
    return null;
  }

  /// Кино байхгүй бол манай санд үүсгээд ID-г нь буцаана.
  Future<int> ensureMovieId(Movie movie, {int? runtime}) async {
    final existing = await findMovieId(movie);
    if (existing != null) return existing;

    if (movie.year < 1900) {
      throw const ApiException('Гарсан он тодорхойгүй киног API-д нэмэх боломжгүй.');
    }

    final created = await _send('POST', '/movies', body: {
      'title': movie.title,
      'year': movie.year,
      'durationMin': (runtime != null && runtime > 0) ? runtime : 90,
      'description': movie.description.isEmpty ? null : movie.description,
      'genreId': await _genreId(movie.genreEnglish ?? 'Other'),
    }) as Map<String, dynamic>;

    return (created['id'] as num).toInt();
  }

  /// Нэрээр нь төрлийг хайна, байхгүй бол шинээр үүсгэнэ.
  Future<int> _genreId(String name) async {
    final data = await _send('GET', '/genres', params: {'limit': '50'})
        as Map<String, dynamic>;
    final genres = (data['data'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    for (final g in genres) {
      if ((g['name'] as String).toLowerCase() == name.toLowerCase()) {
        return (g['id'] as num).toInt();
      }
    }

    final created = await _send('POST', '/genres', body: {'name': name})
        as Map<String, dynamic>;
    return (created['id'] as num).toInt();
  }

  Future<List<Review>> reviews(int apiMovieId) async {
    final data = await _send(
      'GET',
      '/movies/$apiMovieId/reviews',
      params: {'limit': '50'},
    ) as Map<String, dynamic>;

    return (data['data'] as List<dynamic>? ?? [])
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> addReview(
    int apiMovieId, {
    required int rating,
    required String authorName,
    String? comment,
  }) async {
    await _send('POST', '/movies/$apiMovieId/reviews', body: {
      'rating': rating,
      'authorName': authorName,
      'comment': (comment == null || comment.trim().isEmpty) ? null : comment.trim(),
    });
  }

  /// Өөрийн сэтгэгдлийн үнэлгээ, текстийг засна (PATCH /reviews/{id}).
  Future<void> updateReview(
    int reviewId, {
    required int rating,
    String? comment,
  }) async {
    await _send('PATCH', '/reviews/$reviewId', body: {
      'rating': rating,
      'comment': (comment == null || comment.trim().isEmpty) ? null : comment.trim(),
    });
  }

  Future<void> deleteReview(int reviewId) async {
    await _send('DELETE', '/reviews/$reviewId');
  }
}
