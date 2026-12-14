import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common.dart';
import '../models/movie.dart';
import '../services/history_service.dart';
import '../services/search_history.dart';
import '../services/tmdb_service.dart';
import '../services/watchlist_service.dart';
import '../widgets/message_view.dart';
import '../widgets/movie_card.dart';

/// Хайлтын хуудас: хоосон үед сүүлийн хайлт, санал болгох, эрэлттэй хайлтууд;
/// бичиж эхлэхэд үр дүн.
class SearchTab extends StatefulWidget {
  const SearchTab({super.key, required this.onOpenMovie, this.onClose});

  final void Function(Movie) onOpenMovie;
  final VoidCallback? onClose;

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _api = TmdbService();
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  String _query = '';
  bool _loading = false;
  String? _error;
  List<Movie> _results = [];

  List<String> _recent = [];
  List<Movie> _recommended = [];
  List<Movie> _trending = [];
  bool _recommendedPersonal = false;

  @override
  void initState() {
    super.initState();
    _loadStart();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---------- эхлэх хуудасны өгөгдөл ----------

  Future<void> _loadStart() async {
    final recent = await SearchHistory.load();
    if (mounted) setState(() => _recent = recent);

    final trending = await _api.trendingToday().catchError((Object _) => <Movie>[]);
    if (mounted) setState(() => _trending = trending.take(8).toList());

    final (recommended, personal) = await _loadRecommended();
    if (mounted) {
      setState(() {
        _recommended = recommended;
        _recommendedPersonal = personal;
      });
    }
  }

  /// Хадгалсан болон үзсэн сүүлийн кинон дээр үндэслэн санал болгоно.
  /// Тийм кино байхгүй бол долоо хоногийн трендийг харуулна.
  Future<(List<Movie>, bool)> _loadRecommended() async {
    final user = FirebaseAuth.instance.currentUser;
    final seeds = <Movie>[];
    if (user != null) {
      try {
        final saved = await WatchlistService(user.uid).watch().first;
        final watched = await HistoryService(user.uid).entries().first;
        seeds
          ..addAll(saved.take(2))
          ..addAll(watched.take(2).map((e) => e.movie));
      } catch (_) {}
    }

    final mine = {for (final s in seeds) s.id};
    final result = <Movie>[];
    final seen = <String>{};
    for (final seed in seeds) {
      try {
        for (final m in await _api.recommendations(seed)) {
          if (!mine.contains(m.id) && seen.add(m.id)) result.add(m);
        }
      } catch (_) {}
    }
    if (result.isNotEmpty) {
      result.sort((a, b) => b.popularity.compareTo(a.popularity));
      return (result.take(12).toList(), true);
    }

    final fallback = await _api.trending().catchError((Object _) => <Movie>[]);
    return (fallback.take(12).toList(), false);
  }

  // ---------- хайлт ----------

  void _onChanged(String value) {
    _debounce?.cancel();
    setState(() {}); // Esc/цэвэрлэх товчийг шинэчлэх
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => _search(value.trim()),
    );
  }

  Future<void> _search(String query) async {
    setState(() {
      _query = query;
      _error = null;
      _loading = query.isNotEmpty;
      if (query.isEmpty) _results = [];
    });
    if (query.isEmpty) return;

    try {
      final results = await _api.search(query);
      if (!mounted || query != _query) return;
      setState(() => _results = results);
    } catch (e) {
      if (!mounted || query != _query) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted && query == _query) setState(() => _loading = false);
    }
  }

  /// Хайлтын үгийг талбарт бичээд шууд хайна (сүүлийн/эрэлттэй хайлт дээр дарахад).
  void _searchFor(String text) {
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    _debounce?.cancel();
    _remember(text);
    _search(text);
  }

  Future<void> _remember(String query) async {
    final list = await SearchHistory.add(query, _recent);
    if (mounted) setState(() => _recent = list);
  }

  Future<void> _forget(String query) async {
    final list = await SearchHistory.remove(query, _recent);
    if (mounted) setState(() => _recent = list);
  }

  void _openResult(Movie movie) {
    if (_query.isNotEmpty) _remember(_query);
    widget.onOpenMovie(movie);
  }

  /// Esc: бичсэн зүйлийг арилгана, хоосон бол хуудсыг хаана.
  void _escape() {
    if (_controller.text.isNotEmpty) {
      _controller.clear();
      _debounce?.cancel();
      _search('');
    } else {
      widget.onClose?.call();
    }
  }

  // ---------- харагдац ----------

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final pad = wide ? 48.0 : 16.0;

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _escape},
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, 24, pad, 8),
            sliver: SliverToBoxAdapter(child: _searchField(wide)),
          ),
          if (_query.isEmpty) ..._startSlivers(pad, wide) else ..._resultSlivers(),
        ],
      ),
    );
  }

  Widget _searchField(bool wide) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      autofocus: true,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      onSubmitted: (v) {
        _debounce?.cancel();
        _remember(v);
        _search(v.trim());
      },
      style: TextStyle(fontSize: wide ? 22 : 17),
      cursorColor: context.primary,
      decoration: InputDecoration(
        hintText: 'Кино, олон ангит хайх...',
        hintStyle: TextStyle(
          color: context.faint,
          fontStyle: FontStyle.italic,
          fontSize: wide ? 22 : 17,
        ),
        filled: true,
        fillColor: context.fieldFill,
        contentPadding: EdgeInsets.symmetric(vertical: wide ? 28 : 18),
        prefixIcon: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 14),
          child: Icon(Icons.search, size: wide ? 34 : 26, color: context.primary),
        ),
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: InkWell(
            onTap: _escape,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: context.faint),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _controller.text.isEmpty ? 'Esc' : '✕',
                style: TextStyle(color: context.soft),
              ),
            ),
          ),
        ),
        suffixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: context.primary.withValues(alpha: 0.7),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.primary, width: 2.5),
        ),
      ),
    );
  }

  List<Widget> _startSlivers(double pad, bool wide) {
    return [
      if (_recent.isNotEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 0),
          sliver: SliverToBoxAdapter(
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history, color: context.muted),
                    const SizedBox(width: 8),
                    Text(
                      'Сүүлийн хайлтууд',
                      style: TextStyle(color: context.soft, fontSize: 16),
                    ),
                  ],
                ),
                for (final q in _recent)
                  InputChip(
                    label: Text(q),
                    onPressed: () => _searchFor(q),
                    onDeleted: () => _forget(q),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    backgroundColor: Colors.transparent,
                    side: BorderSide(color: context.faint),
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(left: pad - 16, right: pad - 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: _recommendedPersonal
                    ? 'Танд санал болгох кинонууд'
                    : 'Энэ долоо хоногийн шилдэг',
              ),
              if (_recommended.isEmpty)
                const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                MovieRow(movies: _recommended, onOpenMovie: widget.onOpenMovie),
              if (_trending.isNotEmpty) const SectionHeader(title: 'Эрэлттэй хайлтууд'),
            ],
          ),
        ),
      ),
      if (_trending.isNotEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, 40),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              final columns = (constraints.crossAxisExtent / 320).floor().clamp(1, 4);
              return SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 16 / 9,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _TrendCard(
                    movie: _trending[i],
                    onTap: () => _searchFor(_trending[i].title),
                  ),
                  childCount: _trending.length,
                ),
              );
            },
          ),
        ),
    ];
  }

  List<Widget> _resultSlivers() {
    if (_loading) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.wifi_off_rounded,
            message: _error!,
            onRetry: () => _search(_query),
          ),
        ),
      ];
    }
    if (_results.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            icon: Icons.search_off_rounded,
            message: '"$_query" гэсэн кино олдсонгүй.\nАнгли нэрээр нь хайж үзээрэй.',
          ),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: SectionHeader(title: '"$_query" · ${_results.length} үр дүн'),
      ),
      MovieGrid(movies: _results, onOpenMovie: _openResult),
    ];
  }
}

/// "Эрэлттэй хайлтууд"-ын өргөн карт: зураг дээр нэр нь бичигдэнэ.
class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.movie, required this.onTap});

  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = movie.backdropUrl?.replaceFirst('/w1280', '/w780');

    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null)
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stackTrace) => const SizedBox.shrink(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                  stops: [0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 14,
              child: Text(
                movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
