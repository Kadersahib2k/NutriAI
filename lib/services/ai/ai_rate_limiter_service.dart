import 'dart:async';

class AIRateLimiterService {
  static final AIRateLimiterService _instance = AIRateLimiterService._internal();
  factory AIRateLimiterService() => _instance;
  AIRateLimiterService._internal();

  final List<DateTime> _requestTimestamps = [];
  final int maxRequestsPerMinute = 12;

  /// Check if request can proceed or is rate limited
  bool canMakeRequest() {
    final now = DateTime.now();
    _requestTimestamps.removeWhere((ts) => now.difference(ts).inSeconds > 60);

    if (_requestTimestamps.length >= maxRequestsPerMinute) {
      return false;
    }
    _requestTimestamps.add(now);
    return true;
  }

  /// Execute an AI request with exponential backoff retry and rate limit handling
  Future<String> executeWithRetry(
    Future<String> Function() action, {
    int maxRetries = 3,
  }) async {
    if (!canMakeRequest()) {
      return '⚠️ AI Coach rate limit reached. Please wait a few seconds before asking another question.';
    }

    int retryCount = 0;
    int delaySeconds = 1;

    while (retryCount <= maxRetries) {
      try {
        return await action();
      } catch (e) {
        retryCount++;
        if (retryCount > maxRetries) {
          return '⚠️ The AI service is currently busy. Please try again in a moment.';
        }
        await Future.delayed(Duration(seconds: delaySeconds));
        delaySeconds *= 2; // Exponential backoff
      }
    }

    return '⚠️ Unable to process query. Please retry.';
  }
}

final aiRateLimiterService = AIRateLimiterService();
