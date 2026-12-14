import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';

/// "Улс: Бүгд ▾" хэлбэрийн dropdown.
class FilterDropdown<T> extends StatelessWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;

  /// (утга, нэр) — утга null бол "Бүгд".
  final List<(T?, String)> options;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    final current = options
        .firstWhere((o) => o.$1 == selected, orElse: () => options.first)
        .$2;

    return PopupMenuButton<int>(
      tooltip: label,
      color: context.card,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 180, maxHeight: 420),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (index) => onSelected(options[index].$1),
      itemBuilder: (context) => [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: options[i].$1 == selected
                      ? Icon(Icons.check, size: 18, color: context.primary)
                      : null,
                ),
                const SizedBox(width: 8),
                Text(options[i].$2),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected == null
              ? Colors.transparent
              : context.primary.withValues(alpha: 0.15),
          border: Border.all(
            color: selected == null ? context.faint : context.primary,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: $current',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Улс, төрлийн хоёр dropdown зэрэгцээ.
class CountryGenreFilters extends StatelessWidget {
  const CountryGenreFilters({
    super.key,
    required this.type,
    required this.country,
    required this.genreId,
    required this.onCountry,
    required this.onGenre,
  });

  final MediaType type;
  final String? country;
  final int? genreId;
  final ValueChanged<String?> onCountry;
  final ValueChanged<int?> onGenre;

  @override
  Widget build(BuildContext context) {
    final genres = type == MediaType.movie ? movieGenres : tvGenres;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        FilterDropdown<String>(
          label: 'Улс',
          selected: country,
          onSelected: onCountry,
          options: [
            (null, 'Бүгд'),
            for (final e in countryNames.entries) (e.key, e.value),
          ],
        ),
        FilterDropdown<int>(
          label: 'Төрөл',
          selected: genreId,
          onSelected: onGenre,
          options: [
            (null, 'Бүгд'),
            for (final e in genres.entries) (e.key, e.value.$1),
          ],
        ),
      ],
    );
  }
}
