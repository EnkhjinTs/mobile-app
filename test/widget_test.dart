import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinogo/common.dart';
import 'package:kinogo/models/episode.dart';
import 'package:kinogo/models/movie.dart';
import 'package:kinogo/models/review.dart';
import 'package:kinogo/widgets/filter_bar.dart';
import 'package:kinogo/widgets/message_view.dart';
import 'package:kinogo/widgets/movie_card.dart';

void main() {
  group('Movie.fromTmdb', () {
    test('TMDB-ийн хариуг зөв уншина', () {
      final movie = Movie.fromTmdb({
        'id': 157336,
        'title': 'Interstellar',
        'overview': 'A team of explorers...',
        'poster_path': '/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
        'vote_average': 8.4,
        'release_date': '2014-11-05',
        'genre_ids': [12, 18, 878],
      });

      expect(movie.id, '157336');
      expect(movie.year, 2014);
      expect(movie.genre, 'Адал явдалт');
      expect(movie.genreEnglish, 'Adventure');
      expect(movie.inPlan, isTrue);
      expect(movie.posterUrl,
          'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg');
    });

    test('Дутуу талбартай үед унахгүй', () {
      final movie = Movie.fromTmdb({'id': 1, 'vote_average': 5});

      expect(movie.year, 0);
      expect(movie.genre, 'Кино');
      expect(movie.posterUrl, isNull);
      expect(movie.inPlan, isFalse);
    });
  });

  group('Олон ангит цуврал', () {
    final show = Movie.fromTmdb({
      'id': 93405,
      'name': 'Squid Game',
      'first_air_date': '2021-09-17',
      'genre_ids': [10759, 9648, 18],
      'origin_country': ['KR'],
      'vote_average': 7.8,
    });

    test('TMDB-ийн цувралын хариуг танина', () {
      expect(show.isTv, isTrue);
      expect(show.id, 'tv-93405');
      expect(show.title, 'Squid Game');
      expect(show.year, 2021);
      expect(show.genre, 'Тулаант, адал явдалт');
      expect(show.countryLabel, 'Солонгос');
    });

    test('Firestore-д хадгалаад буцааж уншихад төрөл нь хадгалагдана', () {
      final back = Movie.fromTmdb(show.toTmdbJson());
      expect(back.isTv, isTrue);
      expect(back.id, show.id);
      expect(back.countries, ['KR']);
      expect(back.year, 2021);
    });
  });

  test('Review.fromJson Movie API-ийн хариуг уншина', () {
    final review = Review.fromJson({
      'id': 3,
      'createdAt': '2026-12-14T10:00:00.000Z',
      'rating': 4,
      'comment': null,
      'authorName': 'khaliun',
      'movieId': 7,
    });

    expect(review.rating, 4);
    expect(review.comment, isNull);
    expect(review.createdAt?.year, 2026);
  });

  testWidgets('MessageView дахин оролдох товч ажиллана', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MessageView(message: 'Алдаа', onRetry: () => tapped = true),
      ),
    ));

    expect(find.text('Алдаа'), findsOneWidget);
    await tester.tap(find.text('Дахин оролдох'));
    expect(tapped, isTrue);
  });

  group('Улирал, анги', () {
    test('Season.fromTmdb', () {
      final season = Season.fromTmdb({
        'season_number': 2,
        'name': 'Season 2',
        'episode_count': 16,
        'air_date': '2024-12-26',
      });
      expect(season.number, 2);
      expect(season.year, 2024);
      expect(season.label, '2-р улирал · 16 анги');
    });

    test('Episode.fromTmdb ба meta', () {
      final episode = Episode.fromTmdb({
        'episode_number': 3,
        'name': 'Red Light, Green Light',
        'overview': '...',
        'still_path': '/abc.jpg',
        'runtime': 62,
        'air_date': '2021-09-17',
        'vote_average': 8.1,
      });
      expect(episode.number, 3);
      expect(episode.meta, '62 мин · 2021.09.17');
      expect(episode.stillUrl, 'https://image.tmdb.org/t/p/w300/abc.jpg');
    });

    test('Хоосон талбартай анги унахгүй', () {
      final episode = Episode.fromTmdb({'episode_number': 1});
      expect(episode.meta, '');
      expect(episode.stillUrl, isNull);
    });
  });

  test('Слайдерын зураг, үзэлтийн оноо хадгалагдана', () {
    final movie = Movie.fromTmdb({
      'id': 1,
      'title': 'The Odyssey',
      'release_date': '2026-07-17',
      'backdrop_path': '/b.jpg',
      'popularity': 512.3,
      'vote_average': 8.0,
    });
    expect(movie.backdropUrl, 'https://image.tmdb.org/t/p/w1280/b.jpg');
    expect(movie.popularity, 512.3);

    final back = Movie.fromTmdb(movie.toTmdbJson());
    expect(back.backdrop, '/b.jpg');
    expect(back.year, 2026);
  });

  group('MovieCard', () {
    Future<void> pump(WidgetTester tester, Movie movie) {
      return tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              child: MovieCard(movie: movie, onTap: () {}),
            ),
          ),
        ),
      ));
    }

    testWidgets('Цуврал, багцын шошго харагдана', (tester) async {
      await pump(
        tester,
        const Movie(
          tmdbId: 93405,
          title: 'Squid Game',
          genreIds: [18],
          year: 2021,
          description: '',
          poster: '',
          rating: 7.8,
          mediaType: MediaType.tv,
          countries: ['KR'],
        ),
      );
      expect(find.text('Squid Game'), findsWidgets);
      expect(find.text('Цуврал'), findsOneWidget);
      expect(find.text('Багц'), findsOneWidget);
      expect(find.textContaining('Солонгос'), findsOneWidget);
    });

    testWidgets('Үнэлгээ багатай кинонд түрээсийн үнэ харагдана', (tester) async {
      await pump(
        tester,
        const Movie(
          tmdbId: 1,
          title: 'Bad Day',
          genreIds: [35],
          year: 2026,
          description: '',
          poster: '',
          rating: 6.2,
        ),
      );
      expect(find.text('₮2,900'), findsOneWidget);
      expect(find.text('Цуврал'), findsNothing);
    });
  });

  testWidgets('FilterDropdown сонголтоо харуулж, сольдог', (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => FilterDropdown<String>(
            label: 'Улс',
            selected: selected,
            onSelected: (v) => setState(() => selected = v),
            options: const [(null, 'Бүгд'), ('MN', 'Монгол'), ('KR', 'Солонгос')],
          ),
        ),
      ),
    ));

    expect(find.text('Улс: Бүгд'), findsOneWidget);
    await tester.tap(find.text('Улс: Бүгд'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Монгол').last);
    await tester.pumpAndSettle();
    expect(find.text('Улс: Монгол'), findsOneWidget);
    expect(selected, 'MN');
  });
}

