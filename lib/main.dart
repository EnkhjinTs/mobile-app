import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'common.dart';
import 'firebase_options.dart';
import 'models/movie.dart';
import 'models/rental.dart';
import 'screens/browse_tab.dart';
import 'screens/home_tab.dart';
import 'screens/movie_page.dart';
import 'screens/plan_tab.dart';
import 'screens/profile_tab.dart';
import 'screens/search_tab.dart';
import 'services/rental_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const KinoGoApp());
}

@Preview(name: 'KinoGo Mobile', size: Size(390, 844))
Widget kinoGoMobilePreview() => const KinoGoApp();

class KinoGoApp extends StatelessWidget {
  const KinoGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Профайлын switch themeMode-ийг солиход апп бүхэлдээ шинэ өнгөөр зурагдана.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'KinoGo',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: const KinoGoHome(),
      ),
    );
  }
}

class KinoGoHome extends StatefulWidget {
  const KinoGoHome({super.key});

  @override
  State<KinoGoHome> createState() => _KinoGoHomeState();
}

class _KinoGoHomeState extends State<KinoGoHome> {
  // Табууд: 0 Нүүр, 1 Кино, 2 Олон ангит, 3 Багц, 4 Профайл
  static const _tabs = ['Нүүр', 'Кино', 'Олон ангит', 'Багц'];
  static const _profileTab = 4;
  int _tab = 0;

  final _movieBrowse = GlobalKey<BrowseTabState>();
  final _tvBrowse = GlobalKey<BrowseTabState>();

  // Нэвтэрсэн хэрэглэгч, түүний демо багц, түрээсийг Firestore-оос сонсоно.
  User? _user;
  bool _authReady = false;
  DateTime? _planUntil;
  List<Rental> _rentals = [];

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DateTime?>? _planSub;
  StreamSubscription<List<Rental>>? _rentalSub;

  @override
  void initState() {
    super.initState();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _planSub?.cancel();
    _rentalSub?.cancel();
    super.dispose();
  }

  void _onUser(User? user) {
    _planSub?.cancel();
    _rentalSub?.cancel();
    setState(() {
      _user = user;
      _authReady = true;
      _planUntil = null;
      _rentals = [];
    });
    if (user == null) return;

    SettingsService.loadTheme(user.uid);

    final service = RentalService(user.uid);
    _planSub = service.watchPlan().listen(
      (until) => setState(() => _planUntil = until),
      onError: (Object e) => _showLoadError('Сарын багц', e),
    );
    _rentalSub = service.watchRentals().listen(
      (rentals) => setState(() => _rentals = rentals),
      onError: (Object e) => _showLoadError('Түрээс', e),
    );
  }

  void _showLoadError(String what, Object error) {
    debugPrint('$what уншихад алдаа: $error');
    if (!mounted) return;
    final reason = error is FirebaseException && error.code == 'permission-denied'
        ? 'Firestore Rules зөвшөөрөхгүй байна'
        : '$error';
    notify(context, '$what уншиж чадсангүй: $reason');
  }

  bool _active(DateTime? expiry) =>
      expiry != null && expiry.isAfter(DateTime.now());

  DateTime? _rentalUntil(Movie movie) {
    for (final rental in _rentals) {
      if (rental.movie.id == movie.id) return rental.until;
    }
    return null;
  }

  Future<void> _checkout({Movie? movie}) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() => _tab = _profileTab);
      notify(context, 'Эхлээд бүртгүүлэх эсвэл нэвтэрнэ үү.');
      return;
    }

    final monthly = movie == null;
    final currentExpiry = monthly ? _planUntil : _rentalUntil(movie);

    if (_active(currentExpiry)) {
      notify(context, 'Демо эрх идэвхтэй байна.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(monthly ? 'Сарын багц' : 'Кино түрээслэх'),
        content: Text(
          monthly
              ? 'KinoGo Plus\n₮9,900 · 30 хоног\n\nТуршилтын төлбөр'
              : '${movie.title}\n₮2,900 · 48 цаг\n\nТуршилтын төлбөр',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Буцах'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Демо төлбөр батлах'),
          ),
        ],
      ),
    );

    if (!mounted ||
        confirmed != true ||
        FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return;
    }

    final now = DateTime.now();
    final service = RentalService(user.uid);
    try {
      if (movie == null) {
        await service.buyPlan(now.add(const Duration(days: 30)));
      } else {
        await service.rent(movie, now.add(const Duration(hours: 48)));
      }
      if (mounted) notify(context, 'Туршилтын захиалга баталгаажлаа.');
    } on FirebaseException catch (e) {
      if (mounted) {
        notify(
          context,
          e.code == 'permission-denied'
              ? 'Хадгалж чадсангүй: Firestore Rules зөвшөөрөхгүй байна.'
              : 'Хадгалж чадсангүй (${e.code}).',
        );
      }
    }
  }

  void _openMovie(Movie movie) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MoviePage(
          movie: movie,
          onPurchase: () => _checkout(movie: movie.inPlan ? null : movie),
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) {
          final wide = MediaQuery.sizeOf(ctx).width >= 800;
          // Хайлтаас өөр таб руу шилжвэл хайлтын хуудсыг хаана.
          void leave(int tab) {
            Navigator.of(ctx).pop();
            setState(() => _tab = tab);
          }

          return Scaffold(
            appBar: _TopBar(
              wide: wide,
              tabs: _tabs,
              selected: -1,
              user: _user,
              showBack: !wide,
              onTab: leave,
              onSearch: () {},
              onProfile: () => leave(_profileTab),
            ),
            body: SafeArea(
              child: SearchTab(
                onOpenMovie: _openMovie,
                onClose: () => Navigator.of(ctx).pop(),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Нүүрний "Бүгд ›" → Кино эсвэл Олон ангит таб, шүүлтүүртэй нь.
  void _browse(MediaType type, String? country) {
    final isTv = type == MediaType.tv;
    setState(() => _tab = isTv ? 2 : 1);
    (isTv ? _tvBrowse : _movieBrowse)
        .currentState
        ?.setFilter(country: country, genreId: null);
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final planExpiry = _active(_planUntil) ? _planUntil : null;
    final rentals = _rentals.where((r) => _active(r.until)).toList();
    final wide = MediaQuery.sizeOf(context).width >= 800;

    return Scaffold(
      appBar: _TopBar(
        wide: wide,
        tabs: _tabs,
        selected: _tab,
        user: user,
        onTab: (i) => setState(() => _tab = i),
        onSearch: _openSearch,
        onProfile: () => setState(() => _tab = _profileTab),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            HomeTab(onOpenMovie: _openMovie, onBrowse: _browse),
            BrowseTab(
              key: _movieBrowse,
              type: MediaType.movie,
              onOpenMovie: _openMovie,
            ),
            BrowseTab(
              key: _tvBrowse,
              type: MediaType.tv,
              onOpenMovie: _openMovie,
            ),
            _Centered(
              child: PlanTab(
                active: _active(planExpiry),
                onBuy: () => _checkout(),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: !_authReady
                    ? const Center(child: CircularProgressIndicator())
                    : ProfileTab(
                        user: user,
                        planExpiry: planExpiry,
                        rentals: rentals,
                        onOpenMovie: _openMovie,
                        onOpenPlan: () => setState(() => _tab = 3),
                      ),
              ),
            ),
          ],
        ),
      ),
      // Утас шиг нарийн дэлгэцэнд доод цэс, өргөн дэлгэцэнд дээд цэс.
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (index) => setState(() => _tab = index),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Нүүр',
                ),
                NavigationDestination(
                  icon: Icon(Icons.movie_outlined),
                  selectedIcon: Icon(Icons.movie),
                  label: 'Кино',
                ),
                NavigationDestination(
                  icon: Icon(Icons.live_tv_outlined),
                  selectedIcon: Icon(Icons.live_tv),
                  label: 'Цуврал',
                ),
                NavigationDestination(
                  icon: Icon(Icons.subscriptions_outlined),
                  selectedIcon: Icon(Icons.subscriptions),
                  label: 'Багц',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Профайл',
                ),
              ],
            ),
    );
  }
}

/// Багц, профайл зэрэг уншдаг хуудсыг өргөн дэлгэцэнд голлуулна.
class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    );
  }
}

/// Дээд цэс: лого, (өргөн дэлгэцэнд) табууд, хайлт, профайл.
class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar({
    required this.wide,
    required this.tabs,
    required this.selected,
    required this.user,
    required this.onTab,
    required this.onSearch,
    required this.onProfile,
    this.showBack = false,
  });

  final bool wide;
  final bool showBack;
  final List<String> tabs;
  final int selected;
  final User? user;
  final ValueChanged<int> onTab;
  final VoidCallback onSearch;
  final VoidCallback onProfile;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final email = user?.email ?? '';

    return AppBar(
      automaticallyImplyLeading: showBack,
      toolbarHeight: 68,
      titleSpacing: wide ? 48 : 16,
      backgroundColor: context.bg,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: context.line)),
      title: Row(
        children: [
          const _Logo(),
          if (wide) ...[
            Container(
              width: 1,
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 28),
              color: context.line,
            ),
            for (var i = 0; i < tabs.length; i++)
              _NavItem(
                label: tabs[i],
                selected: selected == i,
                onTap: () => onTab(i),
              ),
          ],
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Хайх',
          onPressed: onSearch,
          icon: Icon(
            Icons.search,
            size: 28,
            color: selected == -1 ? context.primary : null,
          ),
        ),
        const SizedBox(width: 8),
        if (wide)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onProfile,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: selected == 4 ? context.primary : context.card,
              child: email.isEmpty
                  ? Icon(
                      Icons.person,
                      color: selected == 4 ? context.onPrimary : context.primary,
                    )
                  : Text(
                      email.characters.first.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected == 4 ? context.onPrimary : context.primary,
                      ),
                    ),
            ),
          ),
        SizedBox(width: wide ? 48 : 8),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Kino'),
          TextSpan(text: 'Go', style: TextStyle(color: context.primary)),
        ],
      ),
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: selected ? context.primary : context.soft,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 3,
                decoration: BoxDecoration(
                  color: selected ? context.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
