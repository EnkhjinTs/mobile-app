import 'package:flutter/material.dart';

// Харанхуй горимын үндсэн өнгөнүүд. Зураг дээрх шошго, градиент зэрэг
// горимоос үл хамаарах газарт шууд ашиглана.
const background = Color(0xFF10101C);
const surface = Color(0xFF1C1C30);
const accent = Color(0xFFC0A8FF);

// Цайвар горимын өнгөнүүд
const _lightBackground = Color(0xFFF5F3FA);
const _accentDeep = Color(0xFF6D4ED8);
const _ink = Color(0xFF1B1530);

/// Апп-ын горим. Профайл хэсгийн switch-ээр солигдоно.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

/// Горимоос хамаарах өнгөнүүд: context.bg, context.primary гэх мэт.
extension AppColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Хуудасны дэвсгэр
  Color get bg => Theme.of(this).scaffoldBackgroundColor;

  /// Карт, самбар
  Color get card => isDark ? surface : Colors.white;
  Color get panel => isDark ? const Color(0xFF17172A) : Colors.white;
  Color get fieldFill => isDark ? const Color(0xFF15152A) : Colors.white;

  /// Гол өнгө ба түүн дээрх бичиг
  Color get primary => isDark ? accent : _accentDeep;
  Color get onPrimary => isDark ? background : Colors.white;

  /// Бичиг
  Color get text => isDark ? Colors.white : _ink;
  Color get soft => text.withValues(alpha: 0.75);
  Color get muted => text.withValues(alpha: 0.55);
  Color get faint => text.withValues(alpha: 0.35);

  /// Хүрээ, хуваах зураас
  Color get line => text.withValues(alpha: 0.12);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = dark ? background : _lightBackground;
  final card = dark ? surface : Colors.white;
  final primary = dark ? accent : _accentDeep;

  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: dark ? background : Colors.white,
      surface: bg,
      onSurface: dark ? Colors.white : _ink,
    ),
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: dark ? Colors.white : _ink,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: card),
    popupMenuTheme: PopupMenuThemeData(color: card),
    dialogTheme: DialogThemeData(backgroundColor: card),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: card),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String dateLabel(DateTime value) {
  final date = value.toLocal();
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}.$month.$day';
}

Widget heading(BuildContext context, String title) {
  return Text(title, style: Theme.of(context).textTheme.titleLarge);
}

/// Хэсгийн гарчиг: зүүн талдаа өнгөт зураастай.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: context.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
