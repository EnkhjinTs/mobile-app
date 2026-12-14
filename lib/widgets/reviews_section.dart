import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import '../models/review.dart';
import '../services/review_api.dart';

/// Сэтгэгдлийг манай Movie API-аас уншиж, бичнэ.
class ReviewsSection extends StatefulWidget {
  const ReviewsSection({super.key, required this.movie, this.runtime});

  final Movie movie;

  /// TMDB-ээс ирсэн үргэлжлэх хугацаа. Кино манай API-д шинээр нэмэгдэх үед хэрэглэнэ.
  final int? runtime;

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  final _api = ReviewApi();
  final _comment = TextEditingController();

  int? _apiMovieId;
  List<Review> _reviews = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  int _rating = 5;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String? get _authorName {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final name = user.displayName;
    if (name != null && name.isNotEmpty) return name;
    return (user.email ?? 'Хэрэглэгч').split('@').first;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = _apiMovieId ?? await _api.findMovieId(widget.movie);
      final reviews = id == null ? <Review>[] : await _api.reviews(id);
      if (!mounted) return;
      setState(() {
        _apiMovieId = id;
        _reviews = reviews;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final author = _authorName;
    if (author == null) {
      notify(context, 'Сэтгэгдэл бичихийн тулд Профайл хэсэгт нэвтэрнэ үү.');
      return;
    }

    setState(() => _sending = true);
    try {
      final id = _apiMovieId ??
          await _api.ensureMovieId(widget.movie, runtime: widget.runtime);
      await _api.addReview(
        id,
        rating: _rating,
        authorName: author,
        comment: _comment.text,
      );
      _comment.clear();
      _apiMovieId = id;
      if (mounted) {
        FocusScope.of(context).unfocus();
        notify(context, 'Сэтгэгдэл нэмэгдлээ.');
      }
      await _load();
    } catch (e) {
      if (mounted) notify(context, '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(Review review) async {
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => _EditReviewDialog(review: review),
    );
    if (result == null) return;
    try {
      await _api.updateReview(review.id, rating: result.$1, comment: result.$2);
      if (mounted) notify(context, 'Сэтгэгдэл шинэчлэгдлээ.');
      await _load();
    } catch (e) {
      if (mounted) notify(context, '$e');
    }
  }

  Future<void> _delete(Review review) async {
    try {
      await _api.deleteReview(review.id);
      await _load();
    } catch (e) {
      if (mounted) notify(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final average = _reviews.isEmpty
        ? null
        : _reviews.map((r) => r.rating).reduce((a, b) => a + b) /
              _reviews.length;
    final me = _authorName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: heading(context, 'Сэтгэгдэл')),
            if (average != null)
              Text(
                '★ ${average.toStringAsFixed(1)} / 5 · ${_reviews.length}',
                style: TextStyle(color: context.primary),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Card(
            color: context.card,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: _load,
                    child: const Text('Дахин оролдох'),
                  ),
                ],
              ),
            ),
          )
        else ...[
          _form(),
          const SizedBox(height: 12),
          if (_reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Одоогоор сэтгэгдэл алга. Эхний хүн нь болоорой!'),
            ),
          for (final review in _reviews)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(review.authorName.characters.first.toUpperCase()),
              ),
              title: Text('${review.authorName} · ${'★' * review.rating}'),
              subtitle: Text(
                [
                  if (review.comment != null) review.comment!,
                  if (review.createdAt != null) dateLabel(review.createdAt!),
                ].join('\n'),
              ),
              trailing: review.authorName == me
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Засах',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _edit(review),
                        ),
                        IconButton(
                          tooltip: 'Устгах',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(review),
                        ),
                      ],
                    )
                  : null,
            ),
        ],
      ],
    );
  }

  Widget _form() {
    return Card(
      color: context.card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Үнэлгээ: '),
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: Colors.amber,
                    ),
                  ),
              ],
            ),
            TextField(
              controller: _comment,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                hintText: 'Кино танд хэр таалагдсан бэ?',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _sending ? null : _submit,
              child: Text(_sending ? 'Илгээж байна…' : 'Сэтгэгдэл үлдээх'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Өөрийн сэтгэгдлийг засах цонх. (үнэлгээ, текст) буцаана.
class _EditReviewDialog extends StatefulWidget {
  const _EditReviewDialog({required this.review});

  final Review review;

  @override
  State<_EditReviewDialog> createState() => _EditReviewDialogState();
}

class _EditReviewDialogState extends State<_EditReviewDialog> {
  late int _rating = widget.review.rating;
  late final _comment = TextEditingController(text: widget.review.comment ?? '');

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Сэтгэгдэл засах'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: Colors.amber,
                      size: 32,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _comment,
              maxLines: 4,
              minLines: 2,
              decoration: const InputDecoration(hintText: 'Сэтгэгдэл'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Болих'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_rating, _comment.text)),
          child: const Text('Хадгалах'),
        ),
      ],
    );
  }
}
