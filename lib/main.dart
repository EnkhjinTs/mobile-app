import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'common.dart';
import 'firebase_options.dart';
import 'models/movie.dart';
import 'models/rental.dart';
import 'screens/home_tab.dart';
import 'screens/movie_page.dart';
import 'screens/plan_tab.dart';
import 'screens/profile_tab.dart';
import 'screens/search_tab.dart';
import 'services/rental_service.dart';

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
    return MaterialApp(
      title: 'KinoGo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const KinoGoHome(),
    );
  }
}

class KinoGoHome extends StatefulWidget {
  const KinoGoHome({super.key});

  @override
  State<KinoGoHome> createState() => _KinoGoHomeState();
}

class _KinoGoHomeState extends State<KinoGoHome> {
  int _tab = 0;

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

    final service = RentalService(user.uid);
    _planSub = service.watchPlan().listen(
      (until) => setState(() => _planUntil = until),
      onError: (_) {},
    );
    _rentalSub = service.watchRentals().listen(
      (rentals) => setState(() => _rentals = rentals),
      onError: (_) {},
    );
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
      setState(() => _tab = 3);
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

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final planExpiry = _active(_planUntil) ? _planUntil : null;
    final rentals = _rentals.where((r) => _active(r.until)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ['KinoGo', 'Хайлт', 'Сарын багц', 'Профайл'][_tab],
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            // IndexedStack: таб солиход API-аас дахин татахгүй.
            child: IndexedStack(
              index: _tab,
              children: [
                HomeTab(onOpenMovie: _openMovie),
                SearchTab(onOpenMovie: _openMovie),
                PlanTab(
                  active: _active(planExpiry),
                  onBuy: () => _checkout(),
                ),
                !_authReady
                    ? const Center(child: CircularProgressIndicator())
                    : ProfileTab(
                        user: user,
                        planExpiry: planExpiry,
                        rentals: rentals,
                        onOpenMovie: _openMovie,
                      ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Нүүр',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Хайлт'),
          NavigationDestination(
            icon: Icon(Icons.subscriptions_outlined),
            label: 'Багц',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}
