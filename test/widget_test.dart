import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinogo/models/movie.dart';
import 'package:kinogo/models/review.dart';
import 'package:kinogo/widgets/message_view.dart';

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
}
