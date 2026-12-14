import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../common.dart';
import '../models/movie.dart';
import '../services/history_service.dart';
import '../services/tmdb_service.dart';
import '../widgets/episodes_section.dart';
import '../widgets/movie_poster.dart';
import '../widgets/reviews_section.dart';
import '../widgets/save_button.dart';

class MoviePage extends StatefulWidget {
  const MoviePage({super.key, required this.movie, required this.onPurchase});

  final Movie movie;
  final Future<void> Function() onPurchase;

  @override
  State<MoviePage> createState() => _MoviePageState();
}

class _MoviePageState extends State<MoviePage> {
  late final Future<MovieDetails> _details = TmdbService().details(
    widget.movie,
  );
  bool _busy = false;

  Future<void> _markWatched() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      notify(context, 'Профайл хэсэгт нэвтэрнэ үү.');
      return;
    }

    setState(() => _busy = true);
    try {
      await HistoryService(user.uid).add(widget.movie);
      if (mounted) notify(context, 'Үзсэн киноны түүхэнд нэмлээ.');
    } on FirebaseException catch (e) {
      if (mounted) {
        notify(
          context,
          e.code == 'permission-denied'
              ? 'Түүхийг хадгалж чадсангүй: Firestore Rules зөвшөөрөхгүй байна.'
              : 'Түүхийг хадгалж чадсангүй (${e.code}).',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openTrailer(String key) async {
    final ok = await launchUrl(
      Uri.parse('https://www.youtube.com/watch?v=$key'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) notify(context, 'Трейлер нээж чадсангүй.');
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    return Scaffold(
      appBar: AppBar(
        title: Text(movie.title),
        actions: [SaveButton(movie: movie, iconOnly: true), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: FutureBuilder<MovieDetails>(
              future: _details,
              builder: (context, snapshot) {
                final details = snapshot.data;
                final country = details?.countryLabel ?? movie.countryLabel;
                final seasons = details?.seasonsLabel;
                final runtime = details?.runtimeLabel;
                final info = [
                  movie.subtitle,
                  if (country != null) country,
                  if (movie.isTv && seasons != null) seasons,
                  if (runtime != null) movie.isTv ? '1 анги $runtime' : runtime,
                  '★ ${movie.ratingLabel}',
                ].join(' · ');

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(
                          width: 200,
                          height: 290,
                          child: MoviePoster(movie: movie),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      movie.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(info, style: TextStyle(color: context.primary)),
                    if (details != null && details.genres.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final g in details.genres)
                            Chip(
                              label: Text(g),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      movie.description.isEmpty
                          ? 'Тайлбар байхгүй.'
                          : movie.description,
                    ),
                    const SizedBox(height: 24),
                    if (details?.trailerKey != null) ...[
                      OutlinedButton.icon(
                        onPressed: () => _openTrailer(details!.trailerKey!),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Трейлер үзэх'),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FilledButton(
                      onPressed: () async {
                        if (FirebaseAuth.instance.currentUser == null) {
                          Navigator.of(context).pop();
                        }
                        await widget.onPurchase();
                      },
                      child: Text(
                        movie.inPlan
                            ? 'Демо сарын багц авах'
                            : 'Демо түрээслэх · ₮2,900',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _markWatched,
                      child: Text(
                        _busy ? 'Хадгалж байна…' : 'Үзсэн гэж тэмдэглэх',
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (movie.isTv &&
                        details != null &&
                        details.seasonList.isNotEmpty) ...[
                      EpisodesSection(
                        movie: movie,
                        seasons: details.seasonList,
                      ),
                      const SizedBox(height: 28),
                    ],
                    ReviewsSection(movie: movie, runtime: details?.runtime),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
