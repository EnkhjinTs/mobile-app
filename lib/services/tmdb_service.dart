import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/episode.dart';
import '../models/movie.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The Movie Database (TMDB) API.
/// https://developer.themoviedb.org/reference/intro/getting-started
class TmdbService {
  TmdbService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String> params = const {},
  ]) async {
    if (Env.tmdbApiKey.isEmpty) {
      throw const ApiException(
        'TMDB API key олдсонгүй. env.json файлаа шалгаад '
        '--dart-define-from-file=env.json-оор ажиллуулна уу.',
      );
    }

    final uri = Uri.https('api.themoviedb.org', '/3$path', {
      'api_key': Env.tmdbApiKey,
      'language': 'en-US',
      ...params,
    });

    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException('Интернэт холболтоо шалгана уу.');
    }

    if (res.statusCode == 401) {
      throw const ApiException('TMDB API key буруу байна.');
    }
    if (res.statusCode != 200) {
      throw ApiException('TMDB алдаа буцаалаа (${res.statusCode}).');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  Future<List<Movie>> _list(
    String path, {
    Map<String, String> params = const {},
    MediaType? type,
  }) async {
    final data = await _get(path, params);
    return ((data['results'] as List<dynamic>?) ?? [])
        .map((e) => Movie.fromTmdb(e as Map<String, dynamic>, type: type))
        .toList();
  }

  // ---------- кино ----------

  Future<List<Movie>> popular({int page = 1}) =>
      _list('/movie/popular', params: {'page': '$page'}, type: MediaType.movie);

  Future<List<Movie>> topRated() =>
      _list('/movie/top_rated', type: MediaType.movie);

  Future<List<Movie>> nowPlaying() =>
      _list('/movie/now_playing', type: MediaType.movie);

  /// Энэ долоо хоногт хамгийн их үзэгдэж буй кино, цуврал (слайдерт).
  Future<List<Movie>> trending() async {
    final data = await _get('/trending/all/week');
    return ((data['results'] as List<dynamic>?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((e) => e['media_type'] == 'movie' || e['media_type'] == 'tv')
        .where((e) => e['backdrop_path'] != null)
        .map(Movie.fromTmdb)
        .toList();
  }

  /// Өнөөдөр хамгийн их хайгдаж, үзэгдэж буй кино, цуврал.
  Future<List<Movie>> trendingToday() async {
    final data = await _get('/trending/all/day');
    return ((data['results'] as List<dynamic>?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((e) => e['media_type'] == 'movie' || e['media_type'] == 'tv')
        .map(Movie.fromTmdb)
        .toList();
  }

  /// Тухайн кинотой төстэй, санал болгох кинонууд.
  Future<List<Movie>> recommendations(Movie movie) => _list(
        movie.isTv
            ? '/tv/${movie.tmdbId}/recommendations'
            : '/movie/${movie.tmdbId}/recommendations',
        type: movie.mediaType,
      );

  // ---------- олон ангит ----------

  Future<List<Movie>> popularTv({int page = 1}) =>
      _list('/tv/popular', params: {'page': '$page'}, type: MediaType.tv);

  // ---------- шүүлтүүр ----------

  /// Кино эсвэл цувралыг улс, төрлөөр шүүнэ (алдартай нь эхэндээ).
  /// country: ISO код, жишээ нь 'MN', 'KR'.
  Future<List<Movie>> discover({
    required MediaType type,
    String? country,
    int? genreId,
    int page = 1,
  }) {
    final isTv = type == MediaType.tv;
    return _list(
      isTv ? '/discover/tv' : '/discover/movie',
      params: {
        'sort_by': 'popularity.desc',
        'include_adult': 'false',
        'page': '$page',
        if (country != null) 'with_origin_country': country,
        if (genreId != null) 'with_genres': '$genreId',
      },
      type: type,
    );
  }

  /// Тухайн онд гарсан хамгийн алдартай кино эсвэл цуврал (жишээ нь 2026 оны хит).
  /// Цөөн хүн үнэлсэн, үл мэдэгдэх кинонуудыг хасахын тулд 50+ үнэлгээтэйг авна.
  Future<List<Movie>> hitsOfYear({required MediaType type, required int year}) {
    final isTv = type == MediaType.tv;
    return _list(
      isTv ? '/discover/tv' : '/discover/movie',
      params: {
        'sort_by': 'popularity.desc',
        'include_adult': 'false',
        'vote_count.gte': '50',
        (isTv ? 'first_air_date_year' : 'primary_release_year'): '$year',
      },
      type: type,
    );
  }

  /// Хүүхдэд зориулсан хүүхэлдэйн кино (Анимейшн + Гэр бүл төрөл хоёулаа).
  Future<List<Movie>> cartoons() => _list(
        '/discover/movie',
        params: {
          'with_genres': '16,10751',
          'sort_by': 'popularity.desc',
          'include_adult': 'false',
          'vote_count.gte': '200',
        },
        type: MediaType.movie,
      );

  /// Кино, цуврал хоёуланд нь хайна.
  Future<List<Movie>> search(String query) async {
    final data = await _get('/search/multi', {
      'query': query,
      'include_adult': 'false',
    });
    return ((data['results'] as List<dynamic>?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((e) => e['media_type'] == 'movie' || e['media_type'] == 'tv')
        .map(Movie.fromTmdb)
        .toList();
  }

  // ---------- дэлгэрэнгүй ----------

  Future<MovieDetails> details(Movie movie) async {
    final data = await _get(
      movie.isTv ? '/tv/${movie.tmdbId}' : '/movie/${movie.tmdbId}',
      {'append_to_response': 'videos'},
    );

    final genres = ((data['genres'] as List<dynamic>?) ?? [])
        .map((g) => genreLabel((g as Map<String, dynamic>)['id'] as int))
        .whereType<String>()
        .toList();

    final videos = ((data['videos']?['results'] as List<dynamic>?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((v) => v['site'] == 'YouTube')
        .toList();
    final trailers = videos.where((v) => v['type'] == 'Trailer').toList();
    final video = trailers.isNotEmpty
        ? trailers.first
        : (videos.isNotEmpty ? videos.first : null);

    // Цувралын нэг ангийн үргэлжлэх хугацаа episode_run_time-д байна.
    final episodeRuntimes = data['episode_run_time'] as List<dynamic>?;
    final runtime = (data['runtime'] as num?)?.toInt() ??
        (episodeRuntimes != null && episodeRuntimes.isNotEmpty
            ? (episodeRuntimes.first as num).toInt()
            : null);

    final countries = (data['origin_country'] as List<dynamic>? ??
            (data['production_countries'] as List<dynamic>? ?? [])
                .map((c) => (c as Map<String, dynamic>)['iso_3166_1']))
        .map((c) => '$c')
        .toList();

    return MovieDetails(
      genres: genres,
      runtime: runtime,
      trailerKey: video?['key'] as String?,
      countries: countries,
      seasons: (data['number_of_seasons'] as num?)?.toInt(),
      episodes: (data['number_of_episodes'] as num?)?.toInt(),
      seasonList: ((data['seasons'] as List<dynamic>?) ?? [])
          .map((e) => Season.fromTmdb(e as Map<String, dynamic>))
          .where((s) => s.number > 0 && s.episodeCount > 0)
          .toList(),
    );
  }

  /// Цувралын тухайн улирлын ангиуд.
  Future<List<Episode>> episodes(int tvId, int seasonNumber) async {
    final data = await _get('/tv/$tvId/season/$seasonNumber');
    return ((data['episodes'] as List<dynamic>?) ?? [])
        .map((e) => Episode.fromTmdb(e as Map<String, dynamic>))
        .toList();
  }
}
