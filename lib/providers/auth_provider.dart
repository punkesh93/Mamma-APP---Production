import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:prega_ai/core/services/firestore_service.dart';
import 'package:prega_ai/models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? _firebaseUser;
  UserModel? _userData;
  bool _isLoading = true;

  User? get firebaseUser => _firebaseUser;
  UserModel? get userData => _userData;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await dotenv.load(fileName: ".env");
    _auth.authStateChanges().listen((user) async {
      _firebaseUser = user;
      if (user != null) {
        try {
          await _loadUserData(user.uid);
        } catch (e) {
          debugPrint("Error loading user data: $e");
          _userData = null;
        }
      } else {
        _userData = null;
      }
      _isLoading = false;
      notifyListeners();
    });

    // Set a timeout to prevent infinite loading if the stream doesn't emit quickly
    Future.delayed(const Duration(seconds: 3), () {
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _userData = UserModel.fromJson(doc.data()!);
      }
    } catch (e) {
      debugPrint("Error in _loadUserData: $e");
      _userData = null;
    }
  }

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _firebaseUser = result.user;

      if (result.user != null) {
        await _loadUserData(result.user!.uid);
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      _firebaseUser = result.user;

      if (result.user != null) {
        _userData = UserModel(
          uid: result.user!.uid,
          email: email,
          name: name,
          isPremium: false,
          isPartnerAccount: false,
          onboardingComplete: false,
          currentWeek: 0,
          country: '',
          language: 'en',
          streakDays: 0,
          totalPoints: 0,
          plan: 'trial',
          quietMode: false,
          units: 'metric',
          createdAt: DateTime.now().toIso8601String(),
          region: 'US',
          kicksToday: 0,
        );
        await saveUserData(_userData!);
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      _isLoading = true;
      notifyListeners();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw 'Google sign-in cancelled';
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      _firebaseUser = result.user;

      if (result.user != null) {
        // Check if user exists in Firestore
        final doc = await _firestore.collection('users').doc(result.user!.uid).get();
        if (!doc.exists) {
          _userData = UserModel(
            uid: result.user!.uid,
            email: result.user!.email ?? '',
            name: result.user!.displayName ?? 'Mama',
            isPremium: false,
            isPartnerAccount: false,
            onboardingComplete: false,
            currentWeek: 0,
            country: '',
            language: 'en',
            streakDays: 0,
            totalPoints: 0,
            plan: 'trial',
            quietMode: false,
            units: 'metric',
            createdAt: DateTime.now().toIso8601String(),
            region: 'US',
            kicksToday: 0,
          );
          await saveUserData(_userData!);
        } else {
          await _loadUserData(result.user!.uid);
        }
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw 'Google sign-in failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInAnonymously() async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _auth.signInAnonymously();
      _firebaseUser = result.user;

      if (result.user != null) {
        _userData = UserModel(
          uid: result.user!.uid,
          email: '',
          name: 'Guest User',
          isPremium: false,
          isPartnerAccount: false,
          onboardingComplete: false,
          currentWeek: 0,
          country: '',
          language: 'en',
          streakDays: 0,
          totalPoints: 0,
          plan: 'trial',
          quietMode: false,
          units: 'metric',
          createdAt: DateTime.now().toIso8601String(),
          region: 'US',
          kicksToday: 0,
        );
        await saveUserData(_userData!);
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveUserData(UserModel userData) async {
    try {
      _userData = userData;
      await _firestore.collection('users').doc(userData.uid).set(
        userData.toJson(),
        SetOptions(merge: true),
      );
      notifyListeners();
    } catch (e) {
      debugPrint("Error saving user data: $e");
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _googleSignIn.signOut();
      _firebaseUser = null;
      _userData = null;
      notifyListeners();
    } catch (e) {
      debugPrint("Error signing out: $e");
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }

  Future<bool> linkPartner(String code) async {
    if (_userData == null) return false;
    try {
      final updatedUser = _userData!.copyWith(partnerId: code);
      await saveUserData(updatedUser);
      return true;
    } catch (e) {
      debugPrint("Error linking partner: $e");
      return false;
    }
  }

  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email. Please sign up.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Please use at least 6 characters.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check your email and password.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email. Try a different sign-in method.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
