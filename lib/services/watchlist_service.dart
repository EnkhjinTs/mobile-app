import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/movie.dart';

/// "Хадгалах" дарсан кинонууд: users/{uid}/watchlist/{movie.id}
class WatchlistService {
  WatchlistService(this.uid);

  final String uid;

  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('watchlist');

  Stream<List<Movie>> watch() {
    return _collection
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => d.data()['movie'])
            .whereType<Map>()
            .map((m) => Movie.fromTmdb(Map<String, dynamic>.from(m)))
            .toList());
  }

  Stream<bool> isSaved(Movie movie) =>
      _collection.doc(movie.id).snapshots().map((doc) => doc.exists);

  Future<void> add(Movie movie) {
    return _collection.doc(movie.id).set({
      'movie': movie.toTmdbJson(),
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> remove(Movie movie) => _collection.doc(movie.id).delete();
}
