import 'dart:async';

import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import 'save_button.dart';

/// Нүүрний дээд талын том слайдер. 6 секунд тутамд өөрөө солигдоно.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key, required this.movies, required this.onOpen});

  final List<Movie> movies;
  final void Function(Movie) onOpen;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _next());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (!_controller.hasClients || widget.movies.length < 2) return;
    _goTo((_index + 1) % widget.movies.length);
  }

  void _goTo(int page) {
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.movies.isEmpty) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).width >= 800;

    return SizedBox(
      height: wide ? 480 : 340,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.movies.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _Slide(
              movie: widget.movies[i],
              wide: wide,
              onOpen: () => widget.onOpen(widget.movies[i]),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.movies.length; i++)
                  GestureDetector(
                    onTap: () => _goTo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? accent : Colors.white38,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.movie, required this.wide, required this.onOpen});

  final Movie movie;
  final bool wide;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final url = movie.backdropUrl;
    final meta = [
      if (movie.year > 0) '${movie.year}',
      movie.genre,
      if (movie.isTv) 'Олон ангит',
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        if (url != null)
          Image.network(
            url,
            fit: BoxFit.cover,
            alignment: Alignment.topRight,
            errorBuilder: (_, error, stackTrace) => const ColoredBox(color: surface),
          )
        else
          const ColoredBox(color: surface),
        // Зүүн талаас бараан болгож бичгийг тод харагдуулна
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xF210101C), Color(0x9910101C), Colors.transparent],
              stops: [0, 0.45, 0.8],
            ),
          ),
        ),
        // Доод ирмэгийг хуудасны өнгөнд уусгана (цайвар горимд цайвар).
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, context.bg],
              stops: const [0.82, 1],
            ),
          ),
        ),
        Positioned(
          left: wide ? 56 : 20,
          right: wide ? null : 20,
          bottom: wide ? 72 : 44,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            // Зураг дээрх бичиг аль ч горимд цагаан байна.
            child: IconTheme.merge(
              data: const IconThemeData(color: Colors.white),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movie.title.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: wide ? 56 : 30,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    letterSpacing: 1,
                    shadows: const [Shadow(blurRadius: 12, color: Colors.black54)],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, size: 22),
                        const SizedBox(width: 4),
                        Text(movie.ratingLabel, style: _metaStyle),
                      ],
                    ),
                    for (final item in meta) ...[
                      const Text('|', style: TextStyle(color: Colors.white38, fontSize: 18)),
                      Text(item, style: _metaStyle),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: onOpen,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: background,
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 26),
                      label: const Text('Үзэх'),
                    ),
                    SaveButton(movie: movie),
                  ],
                ),
              ],
            ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static const _metaStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w500);
}
