import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../common.dart';
import '../models/movie.dart';
import '../services/watchlist_service.dart';

/// "+ Хадгалах" / "✓ Хадгалсан" товч. iconOnly бол зөвхөн дүрс (AppBar-т).
class SaveButton extends StatefulWidget {
  const SaveButton({super.key, required this.movie, this.iconOnly = false});

  final Movie movie;
  final bool iconOnly;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  Stream<bool>? _stream;
  String? _streamKey;
  bool _busy = false;

  Stream<bool>? _savedStream(User? user) {
    if (user == null) return null;
    final key = '${user.uid}|${widget.movie.id}';
    if (key != _streamKey) {
      _streamKey = key;
      _stream = WatchlistService(user.uid).isSaved(widget.movie);
    }
    return _stream;
  }

  Future<void> _toggle(User? user, bool saved) async {
    if (user == null) {
      notify(context, 'Хадгалахын тулд Профайл хэсэгт нэвтэрнэ үү.');
      return;
    }
    setState(() => _busy = true);
    try {
      final service = WatchlistService(user.uid);
      if (saved) {
        await service.remove(widget.movie);
      } else {
        await service.add(widget.movie);
        if (mounted) notify(context, '"${widget.movie.title}" хадгалагдлаа.');
      }
    } catch (e) {
      if (mounted) notify(context, 'Хадгалж чадсангүй: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, authSnap) {
        final user = authSnap.data;
        return StreamBuilder<bool>(
          stream: _savedStream(user),
          builder: (context, snap) {
            final saved = snap.data ?? false;
            final onPressed = _busy ? null : () => _toggle(user, saved);

            if (widget.iconOnly) {
              return IconButton(
                tooltip: saved ? 'Хадгалснаас хасах' : 'Хадгалах',
                onPressed: onPressed,
                icon: Icon(
                  saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                  color: saved ? context.primary : null,
                ),
              );
            }

            return OutlinedButton.icon(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                side: const BorderSide(color: Colors.white38),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              icon: Icon(saved ? Icons.check : Icons.add),
              label: Text(saved ? 'Хадгалсан' : 'Хадгалах'),
            );
          },
        );
      },
    );
  }
}
