import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreErrorMapper {
  const FirestoreErrorMapper._();

  static String message(
    Object error, {
    String fallback = 'Something went wrong.',
  }) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Save was blocked by the database rules. Sign out and in once, '
              'then try again. If it repeats, tell the developer.';
        case 'failed-precondition':
          return 'This action needs a Firestore index or valid connection.';
        case 'unavailable':
          return 'Firestore is temporarily unavailable. Check your connection and retry.';
        case 'not-found':
          return 'The requested item could not be found.';
      }
    }
    return fallback;
  }
}
