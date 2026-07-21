import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/auth_service.dart';
import '../repositories/user_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserRepository _userRepository = UserRepository();

  User? _user;
  bool _isProfileCompleted = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _onboardingCompleted = false;
  StreamSubscription<User?>? _authSubscription;

  AuthController();

  // Getters
  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _user?.emailVerified ?? false;
  bool get isProfileCompleted => _isProfileCompleted;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get onboardingCompleted => _onboardingCompleted;

  // Set onboarding completion state
  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    _onboardingCompleted = true;
    notifyListeners();
  }

  // Load onboarding and check profile state
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 0. Setup subscription
      if (_authSubscription == null) {
        _user = _authService.currentUser;
        _authSubscription = _authService.authStateChanges.listen(_onAuthStateChanged);
      }
      // Initialize Google Sign-In
      try {
        await GoogleSignIn.instance.initialize();
      } catch (e) {
        debugPrint('Google Sign-In initialization error: $e');
      }

      // 1. Check Onboarding
      final prefs = await SharedPreferences.getInstance();
      _onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

      // 2. Check User Session
      _user = _authService.currentUser;
      if (_user != null) {
        // Reload user to ensure email verification status is accurate
        await _user!.reload();
        _user = _authService.currentUser;

        // Check profile
        _isProfileCompleted = await _userRepository.isProfileCompleted(_user!.uid);
      }
    } catch (e) {
      debugPrint('Initialization error: $e');
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  // Auth state change handler
  void _onAuthStateChanged(User? user) {
    _user = user;
    if (user == null) {
      _isProfileCompleted = false;
    }
    notifyListeners();
  }

  // Sign up
  Future<void> signUp(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.signUpWithEmail(email, password);
      _isProfileCompleted = false; // New users always have incomplete profile
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Sign in
  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _authService.signInWithEmail(email, password);
      if (credential.user != null) {
        _isProfileCompleted = await _userRepository.isProfileCompleted(credential.user!.uid);
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Sign in with Google
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential != null && credential.user != null) {
        _isProfileCompleted = await _userRepository.isProfileCompleted(credential.user!.uid);
        return true;
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Sign out
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.signOut();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Resend email verification
  Future<void> sendEmailVerification() async {
    await _authService.sendEmailVerification();
  }

  // Refresh user state
  Future<void> refresh() async {
    if (_user != null) {
      await _user!.reload();
      _user = _authService.currentUser;
      _isProfileCompleted = await _userRepository.isProfileCompleted(_user!.uid);
      notifyListeners();
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.sendPasswordResetEmail(email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Complete user profile
  Future<void> completeProfileData(Map<String, dynamic> profileData) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (_user != null) {
        await _userRepository.saveUserProfile(_user!.uid, _user!.email ?? '', profileData);
        _isProfileCompleted = true;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

final AuthController authController = AuthController();
