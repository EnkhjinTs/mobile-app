import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/movie.dart';
import '../models/rental.dart';

/// Демо түрээс, сарын багцыг Firestore-д хадгална:
///   users/{uid}/rentals/{tmdbId}  — { movie: {...}, until: Timestamp }
///   users/{uid}/plan/monthly      — { until: Timestamp }
class RentalService {
  RentalService(this.uid);

  final String uid;

  DocumentReference<Map<String, dynamic>> get _user =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get _rentals =>
      _user.collection('rentals');

  DocumentReference<Map<String, dynamic>> get _plan =>
      _user.collection('plan').doc('monthly');

  Stream<List<Rental>> watchRentals() {
    return _rentals.snapshots().map((snap) {
      final list = <Rental>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final until = data['until'];
        final movie = data['movie'];
        if (until is! Timestamp || movie is! Map) continue;
        try {
          list.add(
            Rental(
              Movie.fromTmdb(Map<String, dynamic>.from(movie)),
              until.toDate(),
            ),
          );
        } catch (e) {
          // Нэг бичлэг эвдэрсэн ч бусад нь харагдана.
          debugPrint('Түрээс ${doc.id} уншиж чадсангүй: $e');
        }
      }
      list.sort((a, b) => a.until.compareTo(b.until));
      return list;
    });
  }

  Stream<DateTime?> watchPlan() {
    return _plan.snapshots().map((doc) {
      final until = doc.data()?['until'];
      return until is Timestamp ? until.toDate() : null;
    });
  }

  Future<void> rent(Movie movie, DateTime until) {
    return _rentals.doc(movie.id).set({
      'movie': movie.toTmdbJson(),
      'until': Timestamp.fromDate(until),
    });
  }

  Future<void> buyPlan(DateTime until) {
    return _plan.set({'until': Timestamp.fromDate(until)});
  }
}
