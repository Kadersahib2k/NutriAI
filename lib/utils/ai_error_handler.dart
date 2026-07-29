import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';

enum AIErrorType {
  noInternet,
  timeout,
  emptyResponse,
  invalidRequest,
  quotaExceeded,
  firestoreSyncFailure,
  unknown,
}

class AIErrorResult {
  final AIErrorType type;
  final String title;
  final String message;
  final IconData icon;
  final Color color;
  final bool canRetry;

  AIErrorResult({
    required this.type,
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    this.canRetry = true,
  });
}

class AIErrorHandler {
  AIErrorHandler._();

  /// Map raw exception or error code into a structured, user-friendly AIErrorResult
  static AIErrorResult parseError(dynamic error) {
    if (error is SocketException) {
      return AIErrorResult(
        type: AIErrorType.noInternet,
        title: 'No Internet Connection',
        message: '📡 No Internet Connection. Please check your Wi-Fi or cellular network and try again.',
        icon: Icons.wifi_off_rounded,
        color: AppColors.red,
      );
    }

    if (error is TimeoutException) {
      return AIErrorResult(
        type: AIErrorType.timeout,
        title: 'Response Timed Out',
        message: '⏱️ AI Coach response timed out. The server is taking longer than expected. Please try again.',
        icon: Icons.timer_off_rounded,
        color: AppColors.warning,
      );
    }

    if (error is FirebaseException) {
      return AIErrorResult(
        type: AIErrorType.firestoreSyncFailure,
        title: 'Cloud Sync Issue',
        message: '💾 Firestore Sync Warning. Cloud chat sync failed, but your local conversation remains saved.',
        icon: Icons.cloud_off_rounded,
        color: AppColors.warning,
      );
    }

    final str = error.toString().toLowerCase();

    if (str.contains('quota') || str.contains('429') || str.contains('too many requests')) {
      return AIErrorResult(
        type: AIErrorType.quotaExceeded,
        title: 'Request Limit Exceeded',
        message: '⏳ API Quota Exceeded. You have reached your temporary AI request limit. Please wait a few moments.',
        icon: Icons.hourglass_empty_rounded,
        color: AppColors.warning,
        canRetry: true,
      );
    }

    if (str.contains('400') || str.contains('invalid') || str.contains('bad request')) {
      return AIErrorResult(
        type: AIErrorType.invalidRequest,
        title: 'Invalid Request',
        message: '⚠️ Invalid Request. Please check your question input and try again.',
        icon: Icons.warning_amber_rounded,
        color: AppColors.red,
      );
    }

    if (str.contains('empty') || str.contains('null response')) {
      return AIErrorResult(
        type: AIErrorType.emptyResponse,
        title: 'Empty Response',
        message: '❓ The AI Coach was unable to generate a response for this query. Please rephrase your question.',
        icon: Icons.help_outline_rounded,
        color: AppColors.info,
      );
    }

    return AIErrorResult(
      type: AIErrorType.unknown,
      title: 'AI Service Notice',
      message: '⚠️ An unexpected error occurred while communicating with AI Coach. Please try again in a moment.',
      icon: Icons.error_outline_rounded,
      color: AppColors.warning,
    );
  }
}
