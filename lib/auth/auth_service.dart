import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/app_config.dart';
import '../models/app_role.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    http.Client? httpClient,
  }) : _authOverride = auth,
       _firestoreOverride = firestore,
       _httpClientOverride = httpClient;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final http.Client? _httpClientOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  http.Client get _httpClient => _httpClientOverride ?? http.Client();

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<AppRole?> resolveRole(String uid) async {
    final docRef = _firestore.collection('users').doc(uid);
    var snapshot = await docRef.get();
    var data = snapshot.data();

    if (data == null) {
      await _bootstrapOwnerIfEligible(uid);
      snapshot = await docRef.get();
      data = snapshot.data();
      if (data == null) {
        return null;
      }
    }

    final isActiveRaw = data['active'];
    final isActive = isActiveRaw is bool
        ? isActiveRaw
        : isActiveRaw is String
        ? isActiveRaw.trim().toLowerCase() == 'true'
        : false;
    if (!isActive) {
      return null;
    }

    final roleRaw = data['role'];
    final role = roleRaw is String ? roleRaw.trim().toLowerCase() : null;
    switch (role) {
      case 'owner':
      case 'admin':
        return AppRole.owner;
      case 'servant':
        return AppRole.servant;
      default:
        return null;
    }
  }

  Future<void> _bootstrapOwnerIfEligible(String uid) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      return;
    }

    final docRef = _firestore.collection('users').doc(uid);
    final snapshot = await docRef.get();

    // If user document exists, role is already set; no bootstrapping needed.
    if (snapshot.exists) {
      return;
    }

    // If there is at least one active owner/admin, do not auto-bootstrap.
    final existingOwners = await _firestore
        .collection('users')
        .where('active', isEqualTo: true)
        .where('role', whereIn: ['owner', 'admin'])
        .limit(1)
        .get();

    if (existingOwners.docs.isNotEmpty) {
      return;
    }

    final email = user.email?.trim().toLowerCase();
    final displayName = user.displayName?.trim();

    await docRef.set({
      'uid': uid,
      'name': (displayName == null || displayName.isEmpty)
          ? 'Owner'
          : displayName,
      'email': email,
      'role': 'owner',
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> createServantAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty) {
      throw StateError('Servant name is required.');
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw StateError('A valid servant email is required.');
    }
    if (password.length < 6) {
      throw StateError('Servant password must be at least 6 characters.');
    }
    if (!AppConfig.hasCreateServantApiUrl) {
      throw StateError(
        'Servant account creation is not configured. Start the app with --dart-define=CREATE_SERVANT_API_URL=https://your-project.vercel.app/api/create-servant',
      );
    }

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw StateError('Login required.');
      }

      final idToken = await currentUser.getIdToken();
      final response = await _httpClient.post(
        Uri.parse(AppConfig.createServantApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'name': trimmedName,
          'email': trimmedEmail,
          'password': password,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }

      final body = response.body.trim();
      String? errorMessage;
      if (body.isNotEmpty) {
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map<String, dynamic>) {
            final message = decoded['error'];
            if (message is String && message.trim().isNotEmpty) {
              errorMessage = message.trim();
            }
          }
        } catch (_) {
          errorMessage = body;
        }
      }

      throw StateError(
        errorMessage == null || errorMessage.isEmpty
            ? 'Servant account creation failed with HTTP ${response.statusCode}.'
            : 'Servant account creation failed: $errorMessage',
      );
    } catch (error) {
      if (error is StateError) {
        rethrow;
      }
      throw StateError('Servant account creation failed: $error');
    }
  }
}
