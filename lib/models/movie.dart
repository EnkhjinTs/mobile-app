/// TMDB-ийн төрлийн ID → (монгол нэр, англи нэр).
/// Англи нэрийг Movie API-ийн төрөлтэй тааруулахад ашиглана.
const genreNames = <int, (String, String)>{
  28: ('Тулаант', 'Action'),
  12: ('Адал явдалт', 'Adventure'),
  16: ('Анимейшн', 'Animation'),
  35: ('Инээдэм', 'Comedy'),
  80: ('Гэмт хэрэг', 'Crime'),
  99: ('Баримтат', 'Documentary'),
  18: ('Драм', 'Drama'),
  10751: ('Гэр бүл', 'Family'),
  14: ('Уран зөгнөл', 'Fantasy'),
  36: ('Түүхэн', 'History'),
  27: ('Аймшиг', 'Horror'),
  10402: ('Хөгжим', 'Music'),
  9648: ('Мөрдлөг', 'Mystery'),
  10749: ('Романтик', 'Romance'),
  878: ('Шинжлэх ухааны уран зөгнөл', 'Science Fiction'),
  10770: ('ТВ кино', 'TV Movie'),
  53: ('Триллер', 'Thriller'),
  10752: ('Дайны', 'War'),
  37: ('Вестерн', 'Western'),
};

class Movie {
  const Movie({
    required this.tmdbId,
    required this.title,
    required this.genreIds,
    required this.year,
    required this.description,
    required this.poster,
    required this.rating,
  });

  final int tmdbId;
  final String title;
  final List<int> genreIds;
  final int year;
  final String description;
  final String poster;
  final double rating;

  factory Movie.fromTmdb(Map<String, dynamic> json) {
    final date = (json['release_date'] ?? '') as String;
    final ids = json['genre_ids'] as List<dynamic>? ??
        (json['genres'] as List<dynamic>? ?? [])
            .map((g) => (g as Map<String, dynamic>)['id'])
            .toList();

    return Movie(
      tmdbId: (json['id'] as num).toInt(),
      title: (json['title'] ?? '') as String,
      genreIds: ids.map((e) => (e as num).toInt()).toList(),
      year: date.length >= 4 ? int.tryParse(date.substring(0, 4)) ?? 0 : 0,
      description: (json['overview'] ?? '') as String,
      poster: (json['poster_path'] ?? '') as String,
      rating: (json['vote_average'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Firestore-д хадгалахдаа TMDB-ийн хэлбэрээр бичнэ, ингэвэл
  /// буцааж уншихдаа Movie.fromTmdb-г шууд ашиглана.
  Map<String, dynamic> toTmdbJson() => {
        'id': tmdbId,
        'title': title,
        'genre_ids': genreIds,
        'release_date': year > 0 ? '$year-01-01' : '',
        'overview': description,
        'poster_path': poster,
        'vote_average': rating,
      };

  String get id => '$tmdbId';

  String get genre {
    if (genreIds.isEmpty) return 'Кино';
    return genreNames[genreIds.first]?.$1 ?? 'Кино';
  }

  String? get genreEnglish =>
      genreIds.isEmpty ? null : genreNames[genreIds.first]?.$2;

  String get subtitle => '${year == 0 ? '—' : year} · $genre';

  String get ratingLabel => rating.toStringAsFixed(1);

  String? get posterUrl =>
      poster.isEmpty ? null : 'https://image.tmdb.org/t/p/w500$poster';

  /// 7.0-оос дээш үнэлгээтэй кино сарын багцад багтана, бусдыг нь түрээслэнэ.
  bool get inPlan => rating >= 7.0;
}

class MovieDetails {
  const MovieDetails({
    required this.genres,
    required this.runtime,
    required this.trailerKey,
  });

  final List<String> genres;
  final int? runtime;
  final String? trailerKey;

  String? get runtimeLabel {
    if (runtime == null || runtime == 0) return null;
    final h = runtime! ~/ 60;
    final m = runtime! % 60;
    return h > 0 ? '$h ц $m мин' : '$m мин';
  }
}
