class ServerConfig {
  const ServerConfig({
    this.includeVidsrc = true,
    this.tmdbApiKey = defaultTmdbApiKey,
  });

  static const String defaultTmdbApiKey = '40635e59adfe9c5ba40689dbf5220aea';

  final bool includeVidsrc;
  final String tmdbApiKey;

  bool get hasTmdbKey => tmdbApiKey.trim().isNotEmpty;

  ServerConfig copyWith({
    bool? includeVidsrc,
    String? tmdbApiKey,
  }) {
    return ServerConfig(
      includeVidsrc: includeVidsrc ?? this.includeVidsrc,
      tmdbApiKey: tmdbApiKey ?? this.tmdbApiKey,
    );
  }

  factory ServerConfig.fromJson(Map<String, dynamic> json) {
    final savedKey = (json['tmdbApiKey'] ?? '').toString().trim();
    return ServerConfig(
      includeVidsrc: json['includeVidsrc'] != false,
      tmdbApiKey: savedKey.isEmpty ? defaultTmdbApiKey : savedKey,
    );
  }

  Map<String, dynamic> toJson() => {
    'includeVidsrc': includeVidsrc,
    'tmdbApiKey': tmdbApiKey,
  };
}
