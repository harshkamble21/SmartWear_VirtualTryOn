import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(firebaseAuthProvider)),
);

final authSessionProvider = StreamProvider<AuthSession?>((ref) {
  return ref.watch(authRepositoryProvider).watchSession();
});

class AuthSession {
  const AuthSession({
    required this.uid,
    required this.email,
    required this.isAdmin,
  });

  final String uid;
  final String? email;
  final bool isAdmin;
}

class AuthRepository {
  const AuthRepository(this.auth);

  final FirebaseAuth auth;

  Stream<AuthSession?> watchSession() {
    return auth.idTokenChanges().asyncMap((user) async {
      if (user == null) return null;
      final token = await user.getIdTokenResult();
      return AuthSession(
        uid: user.uid,
        email: user.email,
        isAdmin: token.claims?['admin'] == true,
      );
    });
  }

  Future<void> signIn({required String email, required String password}) async {
    final normalizedEmail = email.trim();
    await auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    if (auth.currentUser?.email == normalizedEmail) return;
    await auth.authStateChanges().firstWhere(
      (user) => user?.email == normalizedEmail,
    );
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<bool> refreshAdminClaim() async {
    final user = auth.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult(true);
    return token.claims?['admin'] == true;
  }

  Future<void> signOut() => auth.signOut();
}
