/// Цувралын нэг улирал (TMDB: tv/{id} → seasons).
class Season {
  const Season({
    required this.number,
    required this.name,
    required this.episodeCount,
    required this.year,
  });

  final int number;
  final String name;
  final int episodeCount;
  final int year;

  factory Season.fromTmdb(Map<String, dynamic> json) {
    final date = (json['air_date'] ?? '') as String;
    return Season(
      number: (json['season_number'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      episodeCount: (json['episode_count'] as num?)?.toInt() ?? 0,
      year: date.length >= 4 ? int.tryParse(date.substring(0, 4)) ?? 0 : 0,
    );
  }

  /// "1-р улирал · 16 анги"
  String get label => '$number-р улирал · $episodeCount анги';
}

/// Нэг анги (TMDB: tv/{id}/season/{n} → episodes).
class Episode {
  const Episode({
    required this.number,
    required this.name,
    required this.overview,
    required this.still,
    required this.runtime,
    required this.airDate,
    required this.rating,
  });

  final int number;
  final String name;
  final String overview;
  final String still;
  final int? runtime;
  final String airDate;
  final double rating;

  factory Episode.fromTmdb(Map<String, dynamic> json) {
    return Episode(
      number: (json['episode_number'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      overview: (json['overview'] ?? '') as String,
      still: (json['still_path'] ?? '') as String,
      runtime: (json['runtime'] as num?)?.toInt(),
      airDate: (json['air_date'] ?? '') as String,
      rating: (json['vote_average'] as num?)?.toDouble() ?? 0,
    );
  }

  String? get stillUrl =>
      still.isEmpty ? null : 'https://image.tmdb.org/t/p/w300$still';

  /// "45 мин · 2026.01.05"
  String get meta => [
        if (runtime != null && runtime! > 0) '$runtime мин',
        if (airDate.isNotEmpty) airDate.replaceAll('-', '.'),
      ].join(' · ');
}
