import 'package:flutter/material.dart';

import '../common.dart';
import '../models/episode.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import 'filter_bar.dart';

/// Цувралын улирал сонгох, ангиудын жагсаалт.
class EpisodesSection extends StatefulWidget {
  const EpisodesSection({super.key, required this.movie, required this.seasons});

  final Movie movie;
  final List<Season> seasons;

  @override
  State<EpisodesSection> createState() => _EpisodesSectionState();
}

class _EpisodesSectionState extends State<EpisodesSection> {
  static const _initialCount = 8;

  final _api = TmdbService();
  final _cache = <int, Future<List<Episode>>>{};
  late int _season = widget.seasons.first.number;
  bool _showAll = false;

  Future<List<Episode>> _episodes(int season) => _cache.putIfAbsent(
        season,
        () => _api.episodes(widget.movie.tmdbId, season),
      );

  void _selectSeason(int? season) {
    if (season == null || season == _season) return;
    setState(() {
      _season = season;
      _showAll = false;
    });
  }

  void _openEpisode(Episode episode) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      isScrollControlled: true,
      builder: (context) => _EpisodeSheet(
        episode: episode,
        season: _season,
        showTitle: widget.movie.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: SectionTitle('Ангиуд')),
            if (widget.seasons.length > 1)
              FilterDropdown<int>(
                label: 'Улирал',
                selected: _season,
                onSelected: _selectSeason,
                options: [
                  for (final s in widget.seasons)
                    (s.number, '${s.number} · ${s.episodeCount} анги'),
                ],
              )
            else
              Text(
                widget.seasons.first.label,
                style: const TextStyle(color: Colors.white60),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Episode>>(
          future: _episodes(_season),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Text(
                'Ангиудыг ачаалж чадсангүй: ${snapshot.error}',
                style: const TextStyle(color: Colors.white54),
              );
            }
            final episodes = snapshot.data ?? [];
            if (episodes.isEmpty) {
              return const Text(
                'Энэ улирлын ангиуд хараахан гараагүй байна.',
                style: TextStyle(color: Colors.white54),
              );
            }

            final visible = _showAll
                ? episodes
                : episodes.take(_initialCount).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in visible)
                  _EpisodeTile(episode: e, onTap: () => _openEpisode(e)),
                if (!_showAll && episodes.length > _initialCount)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton(
                      onPressed: () => setState(() => _showAll = true),
                      child: Text('Бүх ангийг харах (${episodes.length})'),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({required this.episode, required this.onTap});

  final Episode episode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = episode.stillUrl;
    final wide = MediaQuery.sizeOf(context).width >= 600;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: wide ? 180 : 130,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (url != null)
                        Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stackTrace) =>
                              const ColoredBox(color: background),
                        )
                      else
                        const ColoredBox(color: background),
                      const Center(
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${episode.number}. ${episode.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  if (episode.meta.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      episode.meta,
                      style: const TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                  ],
                  if (episode.overview.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      episode.overview,
                      maxLines: wide ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Анги дээр дарахад доороос гарах дэлгэрэнгүй.
class _EpisodeSheet extends StatelessWidget {
  const _EpisodeSheet({
    required this.episode,
    required this.season,
    required this.showTitle,
  });

  final Episode episode;
  final int season;
  final String showTitle;

  @override
  Widget build(BuildContext context) {
    final url = episode.stillUrl?.replaceFirst('/w300', '/w780');

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (url != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(url, fit: BoxFit.cover),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              '$showTitle · $season-р улирал, ${episode.number}-р анги',
              style: const TextStyle(color: accent),
            ),
            const SizedBox(height: 4),
            Text(
              episode.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (episode.meta.isNotEmpty) episode.meta,
                if (episode.rating > 0) '★ ${episode.rating.toStringAsFixed(1)}',
              ].join(' · '),
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 12),
            Text(
              episode.overview.isEmpty ? 'Тайлбар байхгүй.' : episode.overview,
              style: const TextStyle(height: 1.5, color: Colors.white70),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
