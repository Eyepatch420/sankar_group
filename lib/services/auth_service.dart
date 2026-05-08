import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  static const String _userKey = 'cached_user';

  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(_userKey);
    if (userStr != null) {
      return UserModel.fromJson(json.decode(userStr));
    }
    return null;
  }

  Future<void> _cacheUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, json.encode(user.toJson()));
  }

  Future<UserModel> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    await userCredential.user?.updateDisplayName(displayName);
    
    final user = UserModel(
      uid: userCredential.user!.uid,
      email: email,
      displayName: displayName,
      createdAt: DateTime.now(),
    );
    
    await _cacheUser(user);
    return user;
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final firebaseUser = userCredential.user!;
    final user = UserModel(
      uid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: firebaseUser.displayName ?? 'User',
      createdAt: DateTime.now(), // Simplified
    );
    
    await _cacheUser(user);
    return user;
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await _firebaseAuth.signOut();
  }

  Future<void> updateProfile({
    required String uid,
    required String displayName,
  }) async {
    await _firebaseAuth.currentUser?.updateDisplayName(displayName);
    final cached = await getCachedUser();
    if (cached != null && cached.uid == uid) {
      await _cacheUser(UserModel(
        uid: uid,
        email: cached.email,
        displayName: displayName,
        createdAt: cached.createdAt,
      ));
    }
  }

  Future<void> resetPassword(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }
}
