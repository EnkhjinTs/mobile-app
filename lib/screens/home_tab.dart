import 'package:flutter/material.dart';

import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../widgets/filter_bar.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/message_view.dart';
import '../widgets/movie_card.dart';

/// Нүүр: слайдер, "Бүх кино" (улс/төрлөөр шүүдэг), бусад хэсгүүд.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.onOpenMovie, required this.onBrowse});

  final void Function(Movie) onOpenMovie;

  /// "Бүгд ›" дарахад Кино эсвэл Олон ангит таб руу шүүлтүүртэй нь шилжинэ.
  final void Function(MediaType type, String? country) onBrowse;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _api = TmdbService();

  List<Movie> _trending = [];
  List<Movie> _mostViewed = [];
  final _year = DateTime.now().year;
  List<Movie> _koreanTv = [];
  List<Movie> _mongolian = [];
  List<Movie> _popularTv = [];
  List<Movie> _cartoons = [];

  // "Бүх кино" мөр ба түүний шүүлтүүр
  List<Movie> _popular = [];
  String? _country;
  int? _genreId;
  bool _rowLoading = false;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Нэг хэсэг алдаа өгсөн ч бусад нь харагдана.
  Future<List<Movie>> _safe(Future<List<Movie>> future) =>
      future.catchError((Object _) => <Movie>[]);

  Future<List<Movie>> _fetchPopular() {
    if (_country == null && _genreId == null) return _api.popular();
    return _api.discover(
      type: MediaType.movie,
      country: _country,
      genreId: _genreId,
    );
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      // Эхнийх нь алдаа өгвөл (жишээ нь интернэтгүй) бүх хуудас алдаа харуулна.
      final popular = await _fetchPopular();
      final rest = await Future.wait([
        _safe(_api.trending()),
        _safe(_api.discover(type: MediaType.tv, country: 'KR')),
        _safe(_api.discover(type: MediaType.movie, country: 'MN')),
        _safe(_api.popularTv()),
        _safe(_api.topRated()),
        _safe(_api.hitsOfYear(type: MediaType.movie, year: _year)),
        _safe(_api.hitsOfYear(type: MediaType.tv, year: _year)),
        _safe(_api.cartoons()),
      ]);
      if (!mounted) return;
      setState(() {
        _popular = popular;
        _cartoons = rest[7];
        _trending = _heroSlides(rest[0], _cartoons);
        _koreanTv = rest[1];
        _mongolian = rest[2];
        _popularTv = rest[3];
        // Энэ оны хит кино, цуврал + өндөр үнэлгээтэй кино: давхардлыг хасаад
        // үзэлтээр нь эрэмбэлнэ.
        _mostViewed = _unique([...rest[5], ...rest[6], ...rest[4]])
          ..sort((a, b) => b.popularity.compareTo(a.popularity));
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Слайдер: долоо хоногийн трендийн 4 + хүүхэлдэйн кино 2, холилдсон.
  List<Movie> _heroSlides(List<Movie> trending, List<Movie> cartoons) {
    final kids = cartoons.where((m) => m.backdrop.isNotEmpty).take(2).toList();
    final top = trending.take(4).toList();
    return _unique([
      ...top.take(2),
      if (kids.isNotEmpty) kids[0],
      ...top.skip(2),
      if (kids.length > 1) kids[1],
    ]);
  }

  /// Нэг кино хоёр жагсаалтад давхардсан бол нэгийг нь үлдээнэ.
  List<Movie> _unique(List<Movie> movies) {
    final seen = <String>{};
    return [for (final m in movies) if (seen.add(m.id)) m];
  }

  Future<void> _filter({String? country, int? genreId}) async {
    setState(() {
      _country = country;
      _genreId = genreId;
      _rowLoading = true;
    });
    final key = '$country|$genreId';
    try {
      final list = await _fetchPopular();
      if (mounted && key == '$_country|$_genreId') setState(() => _popular = list);
    } catch (_) {
      if (mounted) setState(() => _popular = []);
    } finally {
      if (mounted && key == '$_country|$_genreId') {
        setState(() => _rowLoading = false);
      }
    }
  }

  Widget _section(String title, List<Movie> movies, {VoidCallback? onMore}) {
    if (movies.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          trailing: onMore == null
              ? null
              : TextButton(onPressed: onMore, child: const Text('Бүгд ›')),
        ),
        MovieRow(movies: movies, onOpenMovie: widget.onOpenMovie),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(
        child: MessageView(
          icon: Icons.wifi_off_rounded,
          message: _error!,
          onRetry: () {
            setState(() => _loading = true);
            _load();
          },
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const PageStorageKey('home'),
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          HeroCarousel(movies: _trending, onOpen: widget.onOpenMovie),
          _section('🔥 Хамгийн их үзэлттэй кино', _mostViewed),
          _section('🧸 Хүүхэлдэйн кино', _cartoons),
          SectionHeader(
            title: 'Бүх кино',
            wrapOnNarrow: true,
            trailing: CountryGenreFilters(
              type: MediaType.movie,
              country: _country,
              genreId: _genreId,
              onCountry: (c) => _filter(country: c, genreId: _genreId),
              onGenre: (g) => _filter(country: _country, genreId: g),
            ),
          ),
          if (_rowLoading)
            const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_popular.isEmpty)
            const MessageView(
              icon: Icons.movie_filter_outlined,
              message: 'Энэ шүүлтүүрээр кино олдсонгүй.',
            )
          else
            MovieRow(movies: _popular, onOpenMovie: widget.onOpenMovie),
          _section(
            'Солонгос олон ангит',
            _koreanTv,
            onMore: () => widget.onBrowse(MediaType.tv, 'KR'),
          ),
          _section(
            'Монгол кино',
            _mongolian,
            onMore: () => widget.onBrowse(MediaType.movie, 'MN'),
          ),
          _section(
            'Олон ангит цуврал',
            _popularTv,
            onMore: () => widget.onBrowse(MediaType.tv, null),
          ),
        ],
      ),
    );
  }
}
