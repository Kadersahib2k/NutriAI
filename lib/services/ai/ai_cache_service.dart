class CachedAIResponse {
  final String response;
  final DateTime cachedAt;
  final Duration ttl;

  CachedAIResponse({
    required this.response,
    required this.cachedAt,
    this.ttl = const Duration(minutes: 30),
  });

  bool get isExpired => DateTime.now().difference(cachedAt) > ttl;
}

class AICacheService {
  static final AICacheService _instance = AICacheService._internal();
  factory AICacheService() => _instance;
  AICacheService._internal();

  final Map<String, CachedAIResponse> _responseCache = {};
  final Map<String, String> _promptMemoizer = {};

  /// Retrieve cached AI response if available and not expired
  String? getCachedResponse(String key) {
    final cleanKey = key.trim().toLowerCase();
    final cached = _responseCache[cleanKey];
    if (cached != null && !cached.isExpired) {
      return cached.response;
    }
    _responseCache.remove(cleanKey);
    return null;
  }

  /// Store AI response in cache (30-minute TTL)
  void cacheResponse(String key, String response, {Duration ttl = const Duration(minutes: 30)}) {
    final cleanKey = key.trim().toLowerCase();
    _responseCache[cleanKey] = CachedAIResponse(
      response: response,
      cachedAt: DateTime.now(),
      ttl: ttl,
    );
  }

  /// Check or get memoized system prompt to avoid duplicate generation
  String? getMemoizedPrompt(String key) {
    return _promptMemoizer[key];
  }

  /// Store generated prompt in memoizer
  void memoizePrompt(String key, String prompt) {
    _promptMemoizer[key] = prompt;
  }

  /// Invalidate all caches
  void clearAllCache() {
    _responseCache.clear();
    _promptMemoizer.clear();
  }
}

final aiCacheService = AICacheService();
