import 'episode.dart';

/// Кино эсвэл олон ангит цуврал.
enum MediaType { movie, tv }

/// TMDB-ийн киноны төрлийн ID → (монгол нэр, англи нэр).
/// Англи нэрийг Movie API-ийн төрөлтэй тааруулахад ашиглана.
const movieGenres = <int, (String, String)>{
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

/// Олон ангит цувралын төрлүүд (TMDB-д киноныхоос өөр ID-тай).
const tvGenres = <int, (String, String)>{
  10759: ('Тулаант, адал явдалт', 'Action & Adventure'),
  16: ('Анимейшн', 'Animation'),
  35: ('Инээдэм', 'Comedy'),
  80: ('Гэмт хэрэг', 'Crime'),
  99: ('Баримтат', 'Documentary'),
  18: ('Драм', 'Drama'),
  10751: ('Гэр бүл', 'Family'),
  10762: ('Хүүхдийн', 'Kids'),
  9648: ('Мөрдлөг', 'Mystery'),
  10764: ('Реалити', 'Reality'),
  10765: ('Уран зөгнөл', 'Sci-Fi & Fantasy'),
  10766: ('Цуврал драм', 'Soap'),
  10768: ('Дайн, улс төр', 'War & Politics'),
  37: ('Вестерн', 'Western'),
};

/// Шүүлтүүрт гарах улсууд (ISO код → монгол нэр).
const countryNames = <String, String>{
  'MN': 'Монгол',
  'KR': 'Солонгос',
  'US': 'Америк',
  'JP': 'Япон',
  'CN': 'Хятад',
  'IN': 'Энэтхэг',
  'TR': 'Турк',
  'GB': 'Англи',
};

String? genreLabel(int id) => movieGenres[id]?.$1 ?? tvGenres[id]?.$1;

class Movie {
  const Movie({
    required this.tmdbId,
    required this.title,
    required this.genreIds,
    required this.year,
    required this.description,
    required this.poster,
    required this.rating,
    this.mediaType = MediaType.movie,
    this.countries = const [],
    this.backdrop = '',
    this.popularity = 0,
  });

  final int tmdbId;
  final String title;
  final List<int> genreIds;
  final int year;
  final String description;
  final String poster;
  final double rating;
  final MediaType mediaType;
  final List<String> countries;

  /// Өргөн зураг (слайдерт ашиглана).
  final String backdrop;

  /// TMDB-ийн үзэлт, сонирхлын оноо — их байх тусам олон хүн үзэж байна.
  final double popularity;

  /// TMDB-ийн хариуг уншина. Кино (`title`, `release_date`) болон цуврал
  /// (`name`, `first_air_date`) хоёулаа ажиллана. Firestore-д хадгалсныг ч уншина.
  factory Movie.fromTmdb(Map<String, dynamic> json, {MediaType? type}) {
    final mediaType = type ??
        switch (json['media_type']) {
          'tv' => MediaType.tv,
          'movie' => MediaType.movie,
          _ => json.containsKey('first_air_date') ? MediaType.tv : MediaType.movie,
        };

    final date = (json['release_date'] ?? json['first_air_date'] ?? '') as String;
    final ids = json['genre_ids'] as List<dynamic>? ??
        (json['genres'] as List<dynamic>? ?? [])
            .map((g) => (g as Map<String, dynamic>)['id'])
            .toList();
    final countries = json['origin_country'] as List<dynamic>? ??
        (json['production_countries'] as List<dynamic>? ?? [])
            .map((c) => (c as Map<String, dynamic>)['iso_3166_1'])
            .toList();

    return Movie(
      tmdbId: (json['id'] as num).toInt(),
      title: (json['title'] ?? json['name'] ?? '') as String,
      genreIds: ids.map((e) => (e as num).toInt()).toList(),
      year: date.length >= 4 ? int.tryParse(date.substring(0, 4)) ?? 0 : 0,
      description: (json['overview'] ?? '') as String,
      poster: (json['poster_path'] ?? '') as String,
      rating: (json['vote_average'] as num?)?.toDouble() ?? 0,
      mediaType: mediaType,
      countries: countries.map((c) => '$c').toList(),
      backdrop: (json['backdrop_path'] ?? '') as String,
      popularity: (json['popularity'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Firestore-д хадгалахдаа TMDB-ийн хэлбэрээр бичнэ, ингэвэл
  /// буцааж уншихдаа Movie.fromTmdb-г шууд ашиглана.
  Map<String, dynamic> toTmdbJson() => {
        'id': tmdbId,
        'media_type': isTv ? 'tv' : 'movie',
        'title': title,
        'genre_ids': genreIds,
        'release_date': year > 0 ? '$year-01-01' : '',
        'overview': description,
        'poster_path': poster,
        'backdrop_path': backdrop,
        'vote_average': rating,
        'origin_country': countries,
      };

  bool get isTv => mediaType == MediaType.tv;

  /// Кино болон цувралын TMDB ID давхцаж болох тул цувралд "tv-" угтвар нэмнэ.
  String get id => isTv ? 'tv-$tmdbId' : '$tmdbId';

  String get genre {
    for (final id in genreIds) {
      final label = genreLabel(id);
      if (label != null) return label;
    }
    return isTv ? 'Цуврал' : 'Кино';
  }

  String? get genreEnglish {
    for (final id in genreIds) {
      final name = movieGenres[id]?.$2 ?? tvGenres[id]?.$2;
      if (name != null) return name;
    }
    return null;
  }

  /// Мэдэгдэж буй эхний улсын монгол нэр.
  String? get countryLabel {
    for (final code in countries) {
      final name = countryNames[code];
      if (name != null) return name;
    }
    return null;
  }

  String get subtitle => '${year == 0 ? '—' : year} · $genre';

  String get ratingLabel => rating.toStringAsFixed(1);

  String? get posterUrl =>
      poster.isEmpty ? null : 'https://image.tmdb.org/t/p/w500$poster';

  String? get backdropUrl => backdrop.isEmpty
      ? posterUrl
      : 'https://image.tmdb.org/t/p/w1280$backdrop';

  /// 7.0-оос дээш үнэлгээтэй нь сарын багцад багтана, бусдыг нь түрээслэнэ.
  bool get inPlan => rating >= 7.0;
}

class MovieDetails {
  const MovieDetails({
    required this.genres,
    required this.runtime,
    required this.trailerKey,
    this.countries = const [],
    this.seasons,
    this.episodes,
    this.seasonList = const [],
  });

  final List<String> genres;
  final int? runtime;
  final String? trailerKey;
  final List<String> countries;
  final int? seasons;
  final int? episodes;

  /// Цувралын улирлууд (0-р "Тусгай" улирлыг оруулахгүй).
  final List<Season> seasonList;

  String? get runtimeLabel {
    if (runtime == null || runtime == 0) return null;
    final h = runtime! ~/ 60;
    final m = runtime! % 60;
    return h > 0 ? '$h ц $m мин' : '$m мин';
  }

  /// Цувралд: "2 улирал, 16 анги"
  String? get seasonsLabel {
    final parts = [
      if (seasons != null && seasons! > 0) '$seasons улирал',
      if (episodes != null && episodes! > 0) '$episodes анги',
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  String? get countryLabel {
    final names = countries.map((c) => countryNames[c] ?? c).toList();
    return names.isEmpty ? null : names.join(', ');
  }
}
