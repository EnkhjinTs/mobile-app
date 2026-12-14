import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../common.dart';
import '../models/movie.dart';
import '../models/rental.dart';
import '../services/auth_helpers.dart';
import '../services/history_service.dart';
import '../services/profile_photo.dart';
import '../services/settings_service.dart';
import '../services/watchlist_service.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_poster.dart';
import 'login_form.dart';

enum _Section { overview, saved, history, settings }

const _danger = Color(0xFFFF8A80);

class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    required this.user,
    required this.planExpiry,
    required this.rentals,
    required this.onOpenMovie,
    required this.onOpenPlan,
  });

  final User? user;
  final DateTime? planExpiry;
  final List<Rental> rentals;
  final void Function(Movie) onOpenMovie;
  final VoidCallback onOpenPlan;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  _Section _section = _Section.overview;

  String? _uid;
  Stream<List<Movie>>? _saved;
  Stream<List<HistoryEntry>>? _history;

  void _bindStreams(String uid) {
    if (uid == _uid) return;
    _uid = uid;
    _saved = WatchlistService(uid).watch();
    _history = HistoryService(uid).entries();
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Гарах уу?'),
        content: const Text('Бүртгэлээсээ гарахдаа итгэлтэй байна уу?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Гарах')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _section = _Section.overview);
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _editProfile(User user) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _EditNameDialog(user: user),
    );
    if (changed == true && mounted) {
      setState(() {});
      notify(context, 'Профайл шинэчлэгдлээ.');
    }
  }

  /// Аватар дээрх 📷 товч: камер, галерей, устгах.
  Future<void> _photoMenu(User user) async {
    final hasPhoto = ProfilePhoto.photo.value != null;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Камераар зураг авах'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Галерейгаас сонгох'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Зургийг устгах'),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    try {
      if (choice == 'remove') {
        await ProfilePhoto.remove(user.uid);
        if (mounted) notify(context, 'Зураг устгагдлаа.');
        return;
      }
      final saved = await ProfilePhoto.pick(
        user.uid,
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      );
      if (saved && mounted) notify(context, 'Профайлын зураг шинэчлэгдлээ.');
    } catch (e) {
      if (mounted) notify(context, 'Зураг хадгалж чадсангүй: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    if (user == null) return const LoginForm();
    _bindStreams(user.uid);

    // Нэр солиход шууд харагдуулахын тулд хамгийн сүүлийн мэдээллийг авна.
    final current = FirebaseAuth.instance.currentUser ?? user;
    final name = displayNameOf(current);
    final email = current.email ?? '';

    final sidebar = _Sidebar(
      name: name,
      email: email,
      selected: _section,
      onSelect: (s) => setState(() => _section = s),
      onEdit: () => _editProfile(current),
      onPhoto: () => _photoMenu(current),
      onSignOut: _signOut,
      onDarkMode: (dark) => SettingsService.setDark(current.uid, dark),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 320, child: sidebar),
                const SizedBox(width: 32),
                Expanded(child: _content(current)),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            sidebar,
            const SizedBox(height: 24),
            _content(current),
          ],
        );
      },
    );
  }

  Widget _content(User user) {
    return switch (_section) {
      _Section.overview => _overview(),
      _Section.saved => _savedPage(),
      _Section.history => _historyPage(),
      _Section.settings => _SettingsPage(user: user, onEdit: () => _editProfile(user)),
    };
  }

  // ---------- Миний профайл ----------

  Widget _overview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle('Миний профайл'),
        _PlanCard(expiry: widget.planExpiry, onOpenPlan: widget.onOpenPlan),
        _header('Үргэлжлүүлэн үзэх'),
        if (widget.rentals.isEmpty)
          const _Muted('Түрээсэлсэн кино энд харагдана. Кино нээгээд "Демо түрээслэх" дарна уу.')
        else
          SizedBox(
            height: _ContinueCard.height(context),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.rentals.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, i) => _ContinueCard(
                rental: widget.rentals[i],
                onTap: () => widget.onOpenMovie(widget.rentals[i].movie),
              ),
            ),
          ),
        _header('Үзсэн түүх', onMore: () => setState(() => _section = _Section.history)),
        StreamBuilder<List<HistoryEntry>>(
          stream: _history,
          builder: (context, snap) {
            if (snap.hasError) return const _Muted('Түүхийг уншиж чадсангүй.');
            if (!snap.hasData) return const _Loading();
            final items = snap.data!;
            if (items.isEmpty) {
              return const _Muted('Кино дээр "Үзсэн гэж тэмдэглэх" дарахад энд харагдана.');
            }
            return _PosterRow(
              movies: [for (final e in items) e.movie],
              onTap: widget.onOpenMovie,
            );
          },
        ),
        _header('Хадгалсан', onMore: () => setState(() => _section = _Section.saved)),
        StreamBuilder<List<Movie>>(
          stream: _saved,
          builder: (context, snap) {
            if (snap.hasError) return const _Muted('Хадгалсан киног уншиж чадсангүй.');
            if (!snap.hasData) return const _Loading();
            if (snap.data!.isEmpty) {
              return const _Muted('Кино дээрх "Хадгалах" товчийг дарахад энд харагдана.');
            }
            return _PosterRow(movies: snap.data!, onTap: widget.onOpenMovie);
          },
        ),
      ],
    );
  }

  // ---------- Хадгалсан ----------

  Widget _savedPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle('Хадгалсан'),
        StreamBuilder<List<Movie>>(
          stream: _saved,
          builder: (context, snap) {
            if (snap.hasError) return const _Muted('Хадгалсан киног уншиж чадсангүй.');
            if (!snap.hasData) return const _Loading();
            final movies = snap.data!;
            if (movies.isEmpty) {
              return const _Muted('Кино дээрх "Хадгалах" товчийг дарахад энд харагдана.');
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 16.0;
                final columns = (constraints.maxWidth / 180).floor().clamp(2, 6);
                final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: 20,
                  children: [
                    for (final m in movies)
                      SizedBox(
                        width: width,
                        child: MovieCard(movie: m, onTap: () => widget.onOpenMovie(m)),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  // ---------- Үзсэн түүх ----------

  Widget _historyPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle('Үзсэн түүх'),
        StreamBuilder<List<HistoryEntry>>(
          stream: _history,
          builder: (context, snap) {
            if (snap.hasError) return const _Muted('Түүхийг уншиж чадсангүй.');
            if (!snap.hasData) return const _Loading();
            final items = snap.data!;
            if (items.isEmpty) {
              return const _Muted('Кино дээр "Үзсэн гэж тэмдэглэх" дарахад энд харагдана.');
            }
            return Column(
              children: [
                for (final e in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: context.panel,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => widget.onOpenMovie(e.movie),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 54,
                                  height: 80,
                                  child: MoviePoster(movie: e.movie),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.movie.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      e.watchedAt == null
                                          ? 'Хадгалж байна…'
                                          : 'Үзсэн: ${dateLabel(e.watchedAt!)}',
                                      style: TextStyle(color: context.muted),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Түүхээс хасах',
                                icon: const Icon(Icons.close),
                                onPressed: () => HistoryService(_uid!).remove(e.movie.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _header(String title, {VoidCallback? onMore}) {
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      child: Row(
        children: [
          Expanded(child: SectionTitle(title)),
          if (onMore != null)
            TextButton(onPressed: onMore, child: const Text('Бүгдийг харах ›')),
        ],
      ),
    );
  }
}

// =====================================================================
// Зүүн талын самбар
// =====================================================================

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.name,
    required this.email,
    required this.selected,
    required this.onSelect,
    required this.onEdit,
    required this.onPhoto,
    required this.onSignOut,
    required this.onDarkMode,
  });

  final VoidCallback onPhoto;
  final ValueChanged<bool> onDarkMode;
  final String name;
  final String email;
  final _Section selected;
  final ValueChanged<_Section> onSelect;
  final VoidCallback onEdit;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.line),
      ),
      child: Column(
        children: [
          _Avatar(name: name, onEdit: onPhoto),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(email, style: TextStyle(color: context.muted)),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: context.text,
              side: BorderSide(color: context.faint),
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Профайл засах'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: context.line, height: 1),
          ),
          _MenuItem(
            icon: Icons.person_outline,
            label: 'Миний профайл',
            selected: selected == _Section.overview,
            onTap: () => onSelect(_Section.overview),
          ),
          _MenuItem(
            icon: Icons.bookmark_border,
            label: 'Хадгалсан',
            selected: selected == _Section.saved,
            onTap: () => onSelect(_Section.saved),
          ),
          _MenuItem(
            icon: Icons.history,
            label: 'Үзсэн түүх',
            selected: selected == _Section.history,
            onTap: () => onSelect(_Section.history),
          ),
          _MenuItem(
            icon: Icons.settings_outlined,
            label: 'Тохиргоо',
            selected: selected == _Section.settings,
            onTap: () => onSelect(_Section.settings),
          ),
          _ThemeSwitch(onChanged: onDarkMode),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: context.line, height: 1),
          ),
          _MenuItem(
            icon: Icons.logout,
            label: 'Гарах',
            color: context.isDark ? _danger : const Color(0xFFD93B3B),
            selected: false,
            onTap: onSignOut,
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.onEdit});

  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        children: [
          ValueListenableBuilder(
            valueListenable: ProfilePhoto.photo,
            builder: (context, photo, _) => Container(
              width: 140,
              height: 140,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFD9C9FF), Color(0xFF8B6CF0)],
                ),
              ),
              alignment: Alignment.center,
              child: photo != null
                  ? Image.memory(photo, width: 140, height: 140, fit: BoxFit.cover)
                  : Text(
                      name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 60,
                        fontWeight: FontWeight.w800,
                        color: background,
                      ),
                    ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Material(
              color: context.card,
              shape: CircleBorder(side: BorderSide(color: context.line)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onEdit,
                child: const Padding(
                  padding: EdgeInsets.all(9),
                  child: Icon(Icons.photo_camera_outlined, size: 18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onPrimary : (color ?? context.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? context.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: fg),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Багцын карт
// =====================================================================

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.expiry, required this.onOpenPlan});

  final DateTime? expiry;
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context) {
    final active = expiry != null;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        gradient: const LinearGradient(
          colors: [Color(0xFF2B2050), Color(0xFF1A1530)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _WavePainter())),
          // Багцын карт аль ч горимд бараан тул бичиг нь цагаан.
          DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    const Icon(Icons.workspace_premium_outlined, size: 34, color: Color(0xFFFFD27D)),
                    const Text(
                      'KinoGo Plus багц',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                    Container(width: 1, height: 24, color: Colors.white24),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: active ? const Color(0xFF69F0AE) : Colors.white38,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          active ? 'Идэвхтэй' : 'Идэвхгүй',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: active ? const Color(0xFF69F0AE) : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.calendar_month_outlined, size: 20, color: Colors.white70),
                    const SizedBox(width: 10),
                    Text(
                      active ? 'Дуусах огноо:  ${dateLabel(expiry!)}' : 'Багц аваагүй байна',
                      style: const TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onOpenPlan,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: background,
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  child: Text(active ? 'Багц сунгах' : 'Багц авах'),
                ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// Багцын картын баруун талын гэрэлтсэн долгионууд.
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final startX = size.width * 0.35;
    for (var i = 0; i < 6; i++) {
      final path = Path();
      final amp = size.height * (0.18 + i * 0.03);
      final phase = i * 0.6;
      for (var x = startX; x <= size.width; x += 4) {
        final t = (x - startX) / (size.width - startX);
        final y = size.height * 0.55 +
            math.sin(t * math.pi * 2.2 + phase) * amp * t -
            t * size.height * 0.25;
        if (x == startX) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = accent.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          colors: [Colors.transparent, accent.withValues(alpha: 0.9), const Color(0xFFE6DAFF)],
          stops: const [0, 0.6, 1],
        ).createShader(Rect.fromLTWH(startX, 0, size.width - startX, size.height));
      canvas.drawPath(path, glow);
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =====================================================================
// Үргэлжлүүлэн үзэх (түрээс), постерын мөр
// =====================================================================

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.rental, required this.onTap});

  final Rental rental;
  final VoidCallback onTap;

  static const _rentalHours = 48;

  static double width(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 900 ? 340 : 260;

  static double height(BuildContext context) => width(context) * 9 / 16 + 56;

  @override
  Widget build(BuildContext context) {
    final w = width(context);
    final left = rental.until.difference(DateTime.now());
    final used = 1 - (left.inMinutes / (_rentalHours * 60)).clamp(0.0, 1.0);
    final url = rental.movie.backdropUrl;

    return SizedBox(
      width: w,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (url != null)
                      Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stackTrace) => const ColoredBox(color: surface),
                      )
                    else
                      const ColoredBox(color: surface),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black54],
                          stops: [0.6, 1],
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 12,
                      left: 12,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: used,
                          minHeight: 4,
                          color: accent,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rental.movie.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '${left.inHours} цаг үлдсэн',
                  style: TextStyle(color: context.muted, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Үзсэн түүх, хадгалсанд зориулсан энгийн постерын мөр.
class _PosterRow extends StatelessWidget {
  const _PosterRow({required this.movies, required this.onTap});

  final List<Movie> movies;
  final void Function(Movie) onTap;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width >= 900 ? 170.0 : 120.0;
    return SizedBox(
      height: w * 1.5 + 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: movies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final m = movies[i];
          return SizedBox(
            width: w,
            child: InkWell(
              onTap: () => onTap(m),
              borderRadius: BorderRadius.circular(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(width: w, height: w * 1.5, child: MoviePoster(movie: m)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    m.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// =====================================================================
// Тохиргоо
// =====================================================================

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.user, required this.onEdit});

  final User user;
  final VoidCallback onEdit;

  Future<void> _resetPassword(BuildContext context) async {
    final email = user.email;
    if (email == null) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (context.mounted) notify(context, 'Нууц үг солих холбоосыг $email руу илгээлээ.');
    } on FirebaseAuthException catch (e) {
      if (context.mounted) notify(context, 'Илгээж чадсангүй (${e.code}).');
    }
  }

  Future<void> _verifyEmail(BuildContext context) async {
    try {
      await user.sendEmailVerification();
      if (context.mounted) notify(context, 'Баталгаажуулах имэйл илгээлээ.');
    } on FirebaseAuthException catch (e) {
      if (context.mounted) notify(context, 'Илгээж чадсангүй (${e.code}).');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String subtitle, VoidCallback? onTap) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: context.panel,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            leading: Icon(icon, color: context.primary),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(subtitle, style: TextStyle(color: context.muted)),
            trailing: onTap == null ? null : const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle('Тохиргоо'),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: context.panel,
            borderRadius: BorderRadius.circular(14),
            child: SwitchListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              secondary: Icon(Icons.dark_mode_outlined, color: context.primary),
              title: const Text('Харанхуй горим', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                context.isDark ? 'Асаалттай' : 'Унтраалттай (цайвар горим)',
                style: TextStyle(color: context.muted),
              ),
              value: context.isDark,
              onChanged: (dark) => SettingsService.setDark(user.uid, dark),
            ),
          ),
        ),
        tile(Icons.badge_outlined, 'Нэр солих', displayNameOf(user), onEdit),
        tile(Icons.lock_reset, 'Нууц үг солих', 'Имэйлээр холбоос илгээнэ',
            () => _resetPassword(context)),
        tile(
          user.emailVerified ? Icons.verified_outlined : Icons.mark_email_unread_outlined,
          'Имэйл баталгаажуулалт',
          user.emailVerified ? 'Баталгаажсан' : 'Баталгаажаагүй — дарж имэйл авна',
          user.emailVerified ? null : () => _verifyEmail(context),
        ),
        tile(Icons.info_outline, 'Апп-ын тухай',
            'KinoGo 1.0 · Киноны мэдээлэл: The Movie Database (TMDB)', null),
      ],
    );
  }
}

// =====================================================================
// Жижиг туслах widget-үүд
// =====================================================================

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.user});

  final User user;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.user.displayName ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.user.updateDisplayName(name);
      await widget.user.reload();
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        notify(context, 'Хадгалж чадсангүй (${e.code}).');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Профайл засах'),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Нэр'),
          onSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Болих'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Хадгалж байна…' : 'Хадгалах'),
        ),
      ],
    );
  }
}

class _PageTitle extends StatelessWidget {
  const _PageTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text(
        text,
        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: TextStyle(color: context.muted)),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
}

/// Самбар дахь "Харанхуй горим" асаах/унтраах.
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({required this.onChanged});

  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // Одоогийн горимыг theme-ээс уншина. Ингэснээр горим солигдох бүрт
    // switch өөрөө шинэчлэгдэнэ.
    final value = context.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 4, 0),
      child: Row(
        children: [
          Icon(Icons.dark_mode_outlined, color: context.text),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Харанхуй горим',
              style: TextStyle(color: context.text, fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
