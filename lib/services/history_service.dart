import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movie.dart';

class HistoryEntry {
  const HistoryEntry(this.movie, this.watchedAt);

  final Movie movie;
  final DateTime? watchedAt;
}

/// Үзсэн киноны түүх Firestore-д: users/{uid}/history/{movie.id}
class HistoryService {
  HistoryService(this.uid);

  final String uid;

  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('history');

  Stream<QuerySnapshot<Map<String, dynamic>>> watch() =>
      _collection.orderBy('watchedAt', descending: true).snapshots();

  /// Түүхийг кино болгон уншина. Хуучин бичлэгт (зөвхөн нэр, постер) ч ажиллана.
  Stream<List<HistoryEntry>> entries() {
    return watch().map((snap) => snap.docs.map((doc) {
          final data = doc.data();
          final saved = data['movie'];
          final watchedAt = data['watchedAt'];
          final isTv = doc.id.startsWith('tv-');
          final movie = saved is Map
              ? Movie.fromTmdb(Map<String, dynamic>.from(saved))
              : Movie(
                  tmdbId: (data['tmdbId'] as num?)?.toInt() ??
                      int.tryParse(doc.id.replaceFirst('tv-', '')) ??
                      0,
                  title: (data['title'] ?? 'Кино').toString(),
                  genreIds: const [],
                  year: 0,
                  description: '',
                  poster: (data['poster'] ?? '').toString(),
                  rating: 0,
                  mediaType: isTv ? MediaType.tv : MediaType.movie,
                );
          return HistoryEntry(
            movie,
            watchedAt is Timestamp ? watchedAt.toDate() : null,
          );
        }).toList());
  }

  Future<void> add(Movie movie) {
    return _collection.doc(movie.id).set({
      'tmdbId': movie.tmdbId,
      'title': movie.title,
      'poster': movie.poster,
      'movie': movie.toTmdbJson(),
      'watchedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> remove(String movieId) => _collection.doc(movieId).delete();
}
