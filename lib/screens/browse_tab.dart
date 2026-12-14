import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../widgets/filter_bar.dart';
import '../widgets/message_view.dart';
import '../widgets/movie_card.dart';

/// "Кино" болон "Олон ангит" табууд: улс, төрлөөр шүүдэг тор.
class BrowseTab extends StatefulWidget {
  const BrowseTab({super.key, required this.type, required this.onOpenMovie});

  final MediaType type;
  final void Function(Movie) onOpenMovie;

  @override
  State<BrowseTab> createState() => BrowseTabState();
}

class BrowseTabState extends State<BrowseTab> {
  final _api = TmdbService();

  List<Movie> _movies = [];
  int _page = 1;
  String? _country;
  int? _genreId;

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  bool get _isTv => widget.type == MediaType.tv;
  String get _key => '$_country|$_genreId';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// Нүүрний "Бүгд ›" товчноос шүүлтүүр тохируулна.
  void setFilter({String? country, int? genreId}) {
    if (country == _country && genreId == _genreId) return;
    _country = country;
    _genreId = genreId;
    _reload();
  }

  Future<List<Movie>> _fetch(int page) {
    if (_country == null && _genreId == null) {
      return _isTv ? _api.popularTv(page: page) : _api.popular(page: page);
    }
    return _api.discover(
      type: widget.type,
      country: _country,
      genreId: _genreId,
      page: page,
    );
  }

  Future<void> _reload() async {
    final key = _key;
    setState(() {
      _loading = true;
      _error = null;
      _movies = [];
    });
    try {
      final list = await _fetch(1);
      if (!mounted || key != _key) return;
      setState(() {
        _movies = list;
        _page = 1;
      });
    } catch (e) {
      if (mounted && key == _key) setState(() => _error = '$e');
    } finally {
      if (mounted && key == _key) setState(() => _loading = false);
    }
  }

  Future<void> _more() async {
    final key = _key;
    setState(() => _loadingMore = true);
    try {
      final list = await _fetch(_page + 1);
      if (!mounted || key != _key) return;
      setState(() {
        _movies = [..._movies, ...list];
        _page++;
      });
    } catch (e) {
      if (mounted) notify(context, '$e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  String get _title {
    final typeLabel = _isTv ? 'Олон ангит' : 'Кино';
    final genres = _isTv ? tvGenres : movieGenres;
    final parts = [
      if (_country != null) countryNames[_country] ?? _country!,
      if (_genreId != null) genres[_genreId]?.$1 ?? '',
      if (_country == null && _genreId == null) 'Бүх',
    ];
    return '${parts.join(' · ')} ${typeLabel.toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: CustomScrollView(
        key: PageStorageKey('browse-${widget.type.name}'),
        slivers: [
          SliverToBoxAdapter(
            child: SectionHeader(
              title: _title,
              wrapOnNarrow: true,
              trailing: CountryGenreFilters(
                type: widget.type,
                country: _country,
                genreId: _genreId,
                onCountry: (c) => setFilter(country: c, genreId: _genreId),
                onGenre: (g) => setFilter(country: _country, genreId: g),
              ),
            ),
          ),
          if (_loading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (_error != null)
            SliverToBoxAdapter(
              child: MessageView(
                icon: Icons.wifi_off_rounded,
                message: _error!,
                onRetry: _reload,
              ),
            )
          else if (_movies.isEmpty)
            const SliverToBoxAdapter(
              child: MessageView(
                icon: Icons.movie_filter_outlined,
                message: 'Энэ шүүлтүүрээр олдсонгүй.\nӨөр улс, төрөл сонгоод үзээрэй.',
              ),
            )
          else ...[
            MovieGrid(movies: _movies, onOpenMovie: widget.onOpenMovie),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                child: Center(
                  child: _loadingMore
                      ? const CircularProgressIndicator()
                      : _movies.length < 20 * _page
                      ? const SizedBox.shrink()
                      : OutlinedButton(
                          onPressed: _more,
                          child: const Text('Цааш үзэх'),
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
