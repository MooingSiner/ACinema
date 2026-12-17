enum MediaType { movie, series }

class Episode {
  const Episode({
    required this.id,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.title,
    required this.overview,
    required this.durationMinutes,
    required this.streamUrl,
    this.thumbnailUrl,
    this.subtitleUrl,
    this.youtubeVideoId,
  });

  final String id;
  final int seasonNumber;
  final int episodeNumber;
  final String title;
  final String overview;
  final int durationMinutes;
  final String streamUrl;
  final String? thumbnailUrl;
  final String? subtitleUrl;
  final String? youtubeVideoId;

  bool get isYoutubePlayable =>
      youtubeVideoId != null && youtubeVideoId!.trim().isNotEmpty;

  String get code =>
      'S${seasonNumber.toString().padLeft(2, '0')}E${episodeNumber.toString().padLeft(2, '0')}';

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: (json['id'] ?? '').toString(),
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 1,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? 'Episode').toString(),
      overview: (json['overview'] ?? '').toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 20,
      streamUrl: (json['streamUrl'] ?? '').toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      subtitleUrl: json['subtitleUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'seasonNumber': seasonNumber,
    'episodeNumber': episodeNumber,
    'title': title,
    'overview': overview,
    'durationMinutes': durationMinutes,
    'streamUrl': streamUrl,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    if (subtitleUrl != null) 'subtitleUrl': subtitleUrl,
  };
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.title,
    required this.overview,
    required this.type,
    required this.genres,
    required this.year,
    required this.maturityRating,
    required this.durationMinutes,
    required this.rating,
    required this.accentColorValue,
    this.posterUrl,
    this.backdropUrl,
    this.streamUrl,
    this.subtitleUrl,
    this.episodes = const [],
    this.isKidsFriendly = false,
    this.isFeatured = false,
    this.sourceLabel = 'Demo',
    this.tagline,
    this.archiveIdentifier,
    this.youtubeVideoId,
    this.tmdbId,
    this.vidsrcId,
    this.trailerUrl,
  });

  final String id;
  final String title;
  final String overview;
  final MediaType type;
  final List<String> genres;
  final int year;
  final String maturityRating;
  final int durationMinutes;
  final double rating;
  final int accentColorValue;
  final String? posterUrl;
  final String? backdropUrl;
  final String? streamUrl;
  final String? subtitleUrl;
  final List<Episode> episodes;
  final bool isKidsFriendly;
  final bool isFeatured;
  final String sourceLabel;
  final String? tagline;
  final String? archiveIdentifier;
  final String? youtubeVideoId;
  final int? tmdbId;
  final String? vidsrcId;
  final String? trailerUrl;

  bool get isYoutubePlayable =>
      youtubeVideoId != null && youtubeVideoId!.trim().isNotEmpty;

  bool get isVidsrcPlayable =>
      (vidsrcId != null && vidsrcId!.trim().isNotEmpty) ||
      (tmdbId != null && tmdbId! > 0);

  bool get hasDirectStream =>
      isYoutubePlayable ||
      isVidsrcPlayable ||
      (streamUrl != null && streamUrl!.trim().isNotEmpty) ||
      (archiveIdentifier != null && archiveIdentifier!.trim().isNotEmpty) ||
      episodes.isNotEmpty;

  MediaItem copyWith({
    String? title,
    String? overview,
    List<String>? genres,
    int? year,
    String? maturityRating,
    int? durationMinutes,
    double? rating,
    String? posterUrl,
    String? backdropUrl,
    String? streamUrl,
    List<Episode>? episodes,
    String? tagline,
    bool? isFeatured,
    bool? isKidsFriendly,
    String? sourceLabel,
    String? youtubeVideoId,
    int? tmdbId,
    String? vidsrcId,
    String? trailerUrl,
  }) {
    return MediaItem(
      id: id,
      title: title ?? this.title,
      overview: overview ?? this.overview,
      type: type,
      genres: genres ?? this.genres,
      year: year ?? this.year,
      maturityRating: maturityRating ?? this.maturityRating,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      rating: rating ?? this.rating,
      accentColorValue: accentColorValue,
      posterUrl: posterUrl ?? this.posterUrl,
      backdropUrl: backdropUrl ?? this.backdropUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      subtitleUrl: subtitleUrl,
      episodes: episodes ?? this.episodes,
      isKidsFriendly: isKidsFriendly ?? this.isKidsFriendly,
      isFeatured: isFeatured ?? this.isFeatured,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      tagline: tagline ?? this.tagline,
      archiveIdentifier: archiveIdentifier,
      youtubeVideoId: youtubeVideoId ?? this.youtubeVideoId,
      tmdbId: tmdbId ?? this.tmdbId,
      vidsrcId: vidsrcId ?? this.vidsrcId,
      trailerUrl: trailerUrl ?? this.trailerUrl,
    );
  }

  bool get isSeries => type == MediaType.series;

  List<int> get seasonNumbers {
    final seasons = episodes.map((e) => e.seasonNumber).toSet().toList()
      ..sort();
    return seasons;
  }

  List<Episode> episodesForSeason(int season) {
    final list = episodes.where((e) => e.seasonNumber == season).toList()
      ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    return list;
  }

  Episode? findEpisode(String? episodeId) {
    if (episodeId == null) return null;
    for (final ep in episodes) {
      if (ep.id == episodeId) return ep;
    }
    return null;
  }

  Episode? nextEpisodeAfter(Episode current) {
    final ordered = [...episodes]
      ..sort((a, b) {
        final s = a.seasonNumber.compareTo(b.seasonNumber);
        if (s != 0) return s;
        return a.episodeNumber.compareTo(b.episodeNumber);
      });
    final index = ordered.indexWhere((e) => e.id == current.id);
    if (index == -1 || index + 1 >= ordered.length) return null;
    return ordered[index + 1];
  }

  String get durationLabel {
    if (isSeries) {
      if (episodes.isEmpty) return 'TV Series';
      final count = seasonNumbers.length;
      if (count <= 1) {
        return '${episodes.length} ${episodes.length == 1 ? 'Episode' : 'Episodes'}';
      }
      return '$count Seasons';
    }
    if (durationMinutes < 60) return '${durationMinutes}m';
    final h = durationMinutes ~/ 60;
    final m = durationMinutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  factory MediaItem.fromJson(
    Map<String, dynamic> json, {
    String defaultSourceLabel = 'Home Server',
  }) {
    final rawType = (json['type'] ?? 'movie').toString().toLowerCase();
    final type = rawType == 'series' ? MediaType.series : MediaType.movie;
    final rawGenres = json['genres'];
    final genres = rawGenres is List
        ? rawGenres.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>['Family'];
    final rawEpisodes = json['episodes'];
    final episodes = rawEpisodes is List
        ? rawEpisodes
            .whereType<Map<String, dynamic>>()
            .map(Episode.fromJson)
            .toList()
        : <Episode>[];

    final maturity = (json['maturityRating'] ?? 'PG').toString();
    final kids = json['isKidsFriendly'] is bool
        ? json['isKidsFriendly'] as bool
        : ['G', 'TV-Y', 'TV-G', 'PG'].contains(maturity.toUpperCase());

    return MediaItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled').toString(),
      overview: (json['overview'] ?? '').toString(),
      type: type,
      genres: genres.isEmpty ? ['Family'] : genres,
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      maturityRating: maturity,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 90,
      rating: (json['rating'] as num?)?.toDouble() ?? 8.0,
      accentColorValue:
          (json['accentColorValue'] as num?)?.toInt() ?? 0xFF6F70B4,
      posterUrl: json['posterUrl']?.toString(),
      backdropUrl: json['backdropUrl']?.toString(),
      streamUrl: json['streamUrl']?.toString(),
      subtitleUrl: json['subtitleUrl']?.toString(),
      episodes: episodes,
      isKidsFriendly: kids,
      isFeatured: json['isFeatured'] == true,
      sourceLabel: (json['sourceLabel'] ?? defaultSourceLabel).toString(),
      tagline: json['tagline']?.toString(),
      tmdbId: (json['tmdbId'] as num?)?.toInt(),
      vidsrcId: json['vidsrcId']?.toString(),
    );
  }
}
