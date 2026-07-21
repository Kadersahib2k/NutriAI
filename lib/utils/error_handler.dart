import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';

class ErrorHandler {
  ErrorHandler._();

  static String getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'network-request-failed':
          return 'No internet connection. Please check your network and try again.';
        case 'user-not-found':
          return 'No account found with this email address.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'email-already-in-use':
          return 'The email address is already in use by another account.';
        case 'weak-password':
          return 'The password is too weak. Please use at least 6 characters with numbers or symbols.';
        case 'invalid-email':
          return 'The email address entered is not valid.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'This operation is not enabled. Please contact support.';
        default:
          return error.message ?? 'An authentication error occurred. Please try again.';
      }
    } else if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'You do not have permission to perform this action.';
      } else if (error.code == 'unavailable') {
        return 'The service is temporarily unavailable. Please try again later.';
      }
      return error.message ?? 'A database error occurred. Please try again.';
    } else if (error is SocketException) {
      return 'No internet connection. Please check your connection and try again.';
    } else if (error is TimeoutException) {
      return 'The request timed out. Please check your network connection and try again.';
    } else if (error is Exception) {
      final str = error.toString();
      if (str.startsWith('Exception: ')) {
        return str.substring(11);
      }
      return str;
    }
    
    return 'An unexpected error occurred. Please try again.';
  }
}
