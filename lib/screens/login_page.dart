import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import '../services/auth_helpers.dart';
import '../services/tmdb_service.dart';
import '../widgets/kino_logo.dart';

/// Нэвтрэх / бүртгүүлэх дэлгэц: киноны постеруудын дэвсгэр, имэйл, нууц үг,
/// нууц үг сэргээх, Google-ээр нэвтрэх.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _register = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  List<String> _images = [];

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Дэвсгэрийн коллажид трендийн киноны зургуудыг авна.
  Future<void> _loadImages() async {
    try {
      final movies = await TmdbService().trending();
      final urls = movies
          .map((Movie m) => m.backdropUrl?.replaceFirst('/w1280', '/w500'))
          .whereType<String>()
          .toList();
      if (mounted) setState(() => _images = urls);
    } catch (_) {
      // Интернэтгүй, API key байхгүй үед зүгээр бараан дэвсгэр харагдана.
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      // Амжилттай бол апп өөрөө нүүр хуудас руу шилжинэ.
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } catch (e) {
      if (mounted) setState(() => _error = 'Алдаа гарлаа: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final password = _password.text;
    final auth = FirebaseAuth.instance;

    await _run(() async {
      if (_register) {
        final cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await cred.user?.updateDisplayName(_name.text.trim());
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      }
    });
  }

  Future<void> _google() => _run(signInWithGoogle);

  Future<void> _forgotPassword() async {
    final controller = TextEditingController(text: _email.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Нууц үг сэргээх'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Бүртгэлтэй имэйл хаягаа оруулна уу. Нууц үг солих холбоос илгээнэ.'),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Имэйл'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Болих')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Илгээх'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty || !mounted) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) notify(context, 'Нууц үг сэргээх холбоосыг $email руу илгээлээ.');
    } on FirebaseAuthException catch (e) {
      if (mounted) notify(context, authErrorMessage(e));
    }
  }

  void _toggleMode() {
    setState(() {
      _register = !_register;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Нэвтрэх хуудас горимоос үл хамааран бараан загвартай.
    return Theme(
      data: buildTheme(Brightness.dark),
      child: Scaffold(
        backgroundColor: background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 800;
            final height = constraints.maxHeight;

            return Stack(
              children: [
                // Киноны зургуудын коллаж
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: wide ? height : height * 0.42,
                  child: _Collage(images: _images),
                ),
                // Коллажийг доошоо бараан өнгөнд уусгана
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: wide
                          ? const RadialGradient(
                              radius: 0.9,
                              colors: [Color(0xEE10101C), Color(0xAA10101C)],
                            )
                          : LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: const [Color(0x2210101C), Color(0xCC10101C), background],
                              stops: [0, 0.30, 0.44],
                            ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        wide ? 32 : height * 0.26,
                        24,
                        32,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _formCard(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _formCard() {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KinoLogoMark(size: 58),
              SizedBox(width: 12),
              KinoWordmark(fontSize: 42),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _register ? 'Бүртгүүлэх' : 'Нэвтрэх',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 28),
          if (_register) ...[
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: _field(Icons.person_outline, 'Нэр'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Нэрээ оруулна уу.' : null,
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: _field(Icons.mail_outline, 'Имэйл хаяг'),
            validator: (v) =>
                (v ?? '').trim().contains('@') ? null : 'Имэйл хаягаа зөв оруулна уу.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            textInputAction: _register ? TextInputAction.next : TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _register ? null : _submit(),
            decoration: _field(
              Icons.lock_outline,
              'Нууц үг',
              suffix: IconButton(
                tooltip: _obscure ? 'Нууц үг харуулах' : 'Нууц үг нуух',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Colors.white70,
                ),
              ),
            ),
            validator: (v) =>
                (v ?? '').length >= 6 ? null : 'Нууц үг дор хаяж 6 тэмдэгт.',
          ),
          if (_register) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: _field(Icons.lock_outline, 'Нууц үг давтах'),
              validator: (v) => v == _password.text ? null : 'Нууц үг таарахгүй байна.',
            ),
          ],
          if (!_register)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : _forgotPassword,
                child: const Text(
                  'Нууц үгээ мартсан уу?',
                  style: TextStyle(color: accent, fontSize: 15),
                ),
              ),
            )
          else
            const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFF8A80)),
              ),
            ),
          SizedBox(
            height: 58,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: background,
                disabledBackgroundColor: accent.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: background),
                    )
                  : Text(_register ? 'Бүртгүүлэх' : 'Нэвтрэх'),
            ),
          ),
          const SizedBox(height: 22),
          const Row(
            children: [
              Expanded(child: Divider(color: Colors.white24)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('эсвэл', style: TextStyle(color: Colors.white60)),
              ),
              Expanded(child: Divider(color: Colors.white24)),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 58,
            child: OutlinedButton(
              onPressed: _busy ? null : _google,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(dimension: 24, child: CustomPaint(painter: _GoogleLogo())),
                  SizedBox(width: 14),
                  Text('Google-ээр нэвтрэх'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _register ? 'Бүртгэлтэй юу?' : 'Бүртгэлгүй юу?',
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
              TextButton(
                onPressed: _busy ? null : _toggleMode,
                child: Text(
                  _register ? 'Нэвтрэх' : 'Бүртгүүлэх',
                  style: const TextStyle(
                    color: accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _field(IconData icon, String hint, {Widget? suffix}) {
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontStyle: FontStyle.italic),
      filled: true,
      fillColor: const Color(0xCC17172A),
      contentPadding: const EdgeInsets.symmetric(vertical: 20),
      prefixIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 18),
          Icon(icon, color: Colors.white70),
          const SizedBox(width: 12),
          Container(width: 1, height: 22, color: Colors.white24),
          const SizedBox(width: 12),
        ],
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: suffix,
      enabledBorder: border(Colors.white24),
      focusedBorder: border(accent, 1.8),
      errorBorder: border(const Color(0xFFFF8A80)),
      focusedErrorBorder: border(const Color(0xFFFF8A80), 1.8),
    );
  }
}

/// Хазайсан киноны зургуудын тор.
class _Collage extends StatelessWidget {
  const _Collage({required this.images});

  final List<String> images;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const ColoredBox(color: background);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tileW = math.max(150.0, width / 2.6);
        final tileH = tileW * 0.72;
        final rows = (constraints.maxHeight / tileH).ceil() + 3;

        return ClipRect(
          child: OverflowBox(
            maxWidth: width * 1.9,
            maxHeight: constraints.maxHeight * 1.9 + tileH * 2,
            child: Transform.rotate(
              angle: -0.17,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < rows; r++)
                    Padding(
                      padding: EdgeInsets.only(left: r.isOdd ? tileW * 0.5 : 0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < (width * 1.9 / tileW).ceil() + 1; c++)
                            Container(
                              width: tileW,
                              height: tileH,
                              margin: const EdgeInsets.all(6),
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Image.network(
                                images[(r * 5 + c) % images.length],
                                fit: BoxFit.cover,
                                errorBuilder: (_, error, stackTrace) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Google-ийн өнгөт "G" тэмдэг.
class _GoogleLogo extends CustomPainter {
  const _GoogleLogo();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final rect = Rect.fromCircle(
      center: Offset(s / 2, s / 2),
      radius: s / 2 - stroke / 2,
    );
    Paint arc(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = c;
    double deg(double d) => d * math.pi / 180;

    canvas.drawArc(rect, deg(0), deg(45), false, arc(const Color(0xFF4285F4)));
    canvas.drawArc(rect, deg(45), deg(95), false, arc(const Color(0xFF34A853)));
    canvas.drawArc(rect, deg(140), deg(80), false, arc(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, deg(220), deg(95), false, arc(const Color(0xFFEA4335)));
    // Цэнхэр хөндлөн зураас
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2 - stroke * 0.05, stroke),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
