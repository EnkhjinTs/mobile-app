import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import 'movie_poster.dart';

/// Постер доорх гарчиг, мэдээллийн өндөр (2 мөр гарчиг + 1 мөр мэдээлэл).
const _textHeight = 72.0;

class MovieCard extends StatelessWidget {
  const MovieCard({super.key, required this.movie, required this.onTap});

  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MoviePoster(movie: movie),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: _Badge(
                      color: Colors.black.withValues(alpha: 0.65),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: Colors.white),
                          const SizedBox(width: 3),
                          Text(movie.ratingLabel, style: _badgeText(Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  if (movie.isTv)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _Badge(
                        color: Colors.white.withValues(alpha: 0.9),
                        child: Text('Цуврал', style: _badgeText(background)),
                      ),
                    ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: movie.inPlan
                        ? _Badge(
                            color: accent,
                            child: Text('Багц', style: _badgeText(background)),
                          )
                        : _Badge(
                            color: Colors.black.withValues(alpha: 0.7),
                            child: Text('₮2,900', style: _badgeText(Colors.white)),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              movie.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${movie.year == 0 ? '—' : movie.year}  ·  '
              '${movie.countryLabel ?? movie.genre}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle _badgeText(Color color) =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color);
}

class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: child,
      ),
    );
  }
}

/// Кинонуудын тор (CustomScrollView дотор). Дэлгэцийн өргөнөөс хамаарч
/// баганын тоо өөрчлөгдөнө: утсанд 2-3, компьютерт 5-7.
class MovieGrid extends StatelessWidget {
  const MovieGrid({super.key, required this.movies, required this.onOpenMovie});

  final List<Movie> movies;
  final void Function(Movie) onOpenMovie;

  @override
  Widget build(BuildContext context) {
    const padding = 16.0;
    const spacing = 16.0;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(padding, 0, padding, 16),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final columns = (width / 200).floor().clamp(2, 7);
          final itemWidth = (width - spacing * (columns - 1)) / columns;

          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: spacing,
              mainAxisSpacing: 20,
              mainAxisExtent: itemWidth * 1.5 + _textHeight,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final movie = movies[index];
              return MovieCard(movie: movie, onTap: () => onOpenMovie(movie));
            }, childCount: movies.length),
          );
        },
      ),
    );
  }
}

/// Хэвтээ гүйлгэдэг кинон мөр.
class MovieRow extends StatelessWidget {
  const MovieRow({super.key, required this.movies, required this.onOpenMovie});

  final List<Movie> movies;
  final void Function(Movie) onOpenMovie;

  @override
  Widget build(BuildContext context) {
    final cardWidth = MediaQuery.sizeOf(context).width >= 800 ? 190.0 : 130.0;

    return SizedBox(
      height: cardWidth * 1.5 + _textHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: movies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final movie = movies[index];
          return SizedBox(
            width: cardWidth,
            child: MovieCard(movie: movie, onTap: () => onOpenMovie(movie)),
          );
        },
      ),
    );
  }
}

/// Хэсгийн гарчиг + баруун талд нэмэлт (dropdown, "Бүгд ›").
/// Нарийн дэлгэцэнд dropdown-ууд гарчгийн доор шилжинэ.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.wrapOnNarrow = false,
  });

  final String title;
  final Widget? trailing;
  final bool wrapOnNarrow;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (trailing != null && wrapOnNarrow && constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(title),
                const SizedBox(height: 12),
                trailing,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: SectionTitle(title)),
              if (trailing != null) trailing,
            ],
          );
        },
      ),
    );
  }
}
