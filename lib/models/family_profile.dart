import 'media_item.dart';

class WatchHistoryEntry {
  const WatchHistoryEntry({
    required this.mediaId,
    required this.title,
    required this.isSeries,
    required this.year,
    required this.watchedAtMs,
    this.posterUrl,
    this.backdropUrl,
    this.vidsrcId,
    this.tmdbId,
    this.episodeId,
    this.seasonNumber,
    this.episodeNumber,
  });

  final String mediaId;
  final String title;
  final bool isSeries;
  final int year;
  final int watchedAtMs;
  final String? posterUrl;
  final String? backdropUrl;
  final String? vidsrcId;
  final int? tmdbId;
  final String? episodeId;
  final int? seasonNumber;
  final int? episodeNumber;

  /// Rebuilds a playable item when the title is not in the loaded catalog.
  MediaItem toMediaItem() => MediaItem(
    id: mediaId,
    title: title,
    overview: '',
    type: isSeries ? MediaType.series : MediaType.movie,
    genres: const [],
    year: year,
    maturityRating: 'PG-13',
    durationMinutes: isSeries ? 45 : 105,
    rating: 0,
    accentColorValue: 0xFF6F70B4,
    posterUrl: posterUrl,
    backdropUrl: backdropUrl,
    tmdbId: tmdbId,
    vidsrcId: vidsrcId,
    sourceLabel: 'VidSrc',
  );

  factory WatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return WatchHistoryEntry(
      mediaId: (json['mediaId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      isSeries: json['isSeries'] == true,
      year: (json['year'] as num?)?.toInt() ?? 0,
      watchedAtMs: (json['watchedAtMs'] as num?)?.toInt() ?? 0,
      posterUrl: json['posterUrl']?.toString(),
      backdropUrl: json['backdropUrl']?.toString(),
      vidsrcId: json['vidsrcId']?.toString(),
      tmdbId: (json['tmdbId'] as num?)?.toInt(),
      episodeId: json['episodeId']?.toString(),
      seasonNumber: (json['seasonNumber'] as num?)?.toInt(),
      episodeNumber: (json['episodeNumber'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'mediaId': mediaId,
    'title': title,
    'isSeries': isSeries,
    'year': year,
    'watchedAtMs': watchedAtMs,
    if (posterUrl != null) 'posterUrl': posterUrl,
    if (backdropUrl != null) 'backdropUrl': backdropUrl,
    if (vidsrcId != null) 'vidsrcId': vidsrcId,
    if (tmdbId != null) 'tmdbId': tmdbId,
    if (episodeId != null) 'episodeId': episodeId,
    if (seasonNumber != null) 'seasonNumber': seasonNumber,
    if (episodeNumber != null) 'episodeNumber': episodeNumber,
  };
}

class WatchProgress {
  const WatchProgress({
    required this.mediaId,
    required this.positionSeconds,
    required this.durationSeconds,
    required this.updatedAtMs,
    this.episodeId,
  });

  final String mediaId;
  final int positionSeconds;
  final int durationSeconds;
  final int updatedAtMs;
  final String? episodeId;

  double get fraction {
    if (durationSeconds <= 0) return 0;
    return (positionSeconds / durationSeconds).clamp(0.0, 1.0);
  }

  bool get isInProgress => positionSeconds >= 5 && fraction < 0.94;

  String get remainingLabel {
    final remainingSeconds = (durationSeconds - positionSeconds).clamp(0, 86400);
    final mins = (remainingSeconds / 60).ceil();
    if (mins <= 1) return '1m left';
    return '${mins}m left';
  }

  factory WatchProgress.fromJson(Map<String, dynamic> json) {
    return WatchProgress(
      mediaId: (json['mediaId'] ?? '').toString(),
      positionSeconds: (json['positionSeconds'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      episodeId: json['episodeId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'mediaId': mediaId,
    'positionSeconds': positionSeconds,
    'durationSeconds': durationSeconds,
    'updatedAtMs': updatedAtMs,
    if (episodeId != null) 'episodeId': episodeId,
  };
}

class FamilyProfile {
  const FamilyProfile({
    required this.id,
    required this.name,
    required this.avatarColorValue,
    required this.avatarIconKey,
    this.isKids = false,
    this.myListIds = const [],
    this.watchProgress = const {},
    this.watchHistory = const [],
  });

  final String id;
  final String name;
  final int avatarColorValue;
  final String avatarIconKey;
  final bool isKids;
  final List<String> myListIds;
  final Map<String, WatchProgress> watchProgress;
  final List<WatchHistoryEntry> watchHistory;

  FamilyProfile copyWith({
    String? name,
    int? avatarColorValue,
    String? avatarIconKey,
    bool? isKids,
    List<String>? myListIds,
    Map<String, WatchProgress>? watchProgress,
    List<WatchHistoryEntry>? watchHistory,
  }) {
    return FamilyProfile(
      id: id,
      name: name ?? this.name,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      avatarIconKey: avatarIconKey ?? this.avatarIconKey,
      isKids: isKids ?? this.isKids,
      myListIds: myListIds ?? this.myListIds,
      watchProgress: watchProgress ?? this.watchProgress,
      watchHistory: watchHistory ?? this.watchHistory,
    );
  }

  factory FamilyProfile.fromJson(Map<String, dynamic> json) {
    final rawList = json['myListIds'];
    final myList = rawList is List
        ? rawList.map((e) => e.toString()).toList()
        : <String>[];

    final rawProgress = json['watchProgress'];
    final progressMap = <String, WatchProgress>{};
    if (rawProgress is Map) {
      rawProgress.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          progressMap[key.toString()] = WatchProgress.fromJson(value);
        } else if (value is Map) {
          progressMap[key.toString()] = WatchProgress.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    final history = <WatchHistoryEntry>[];
    final rawHistory = json['watchHistory'];
    if (rawHistory is List) {
      for (final value in rawHistory) {
        if (value is Map) {
          history.add(
            WatchHistoryEntry.fromJson(Map<String, dynamic>.from(value)),
          );
        }
      }
    }

    return FamilyProfile(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Family').toString(),
      avatarColorValue:
          (json['avatarColorValue'] as num?)?.toInt() ?? 0xFF6F70B4,
      avatarIconKey: (json['avatarIconKey'] ?? 'smile').toString(),
      isKids: json['isKids'] == true,
      myListIds: myList,
      watchProgress: progressMap,
      watchHistory: history,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatarColorValue': avatarColorValue,
    'avatarIconKey': avatarIconKey,
    'isKids': isKids,
    'myListIds': myListIds,
    'watchProgress': watchProgress.map((k, v) => MapEntry(k, v.toJson())),
    'watchHistory': watchHistory.map((e) => e.toJson()).toList(),
  };

  static List<FamilyProfile> defaultProfiles() => const [
    FamilyProfile(
      id: 'profile_family',
      name: 'Family',
      avatarColorValue: 0xFF6F70B4,
      avatarIconKey: 'movie',
    ),
    FamilyProfile(
      id: 'profile_parents',
      name: 'Mom & Dad',
      avatarColorValue: 0xFF2563EB,
      avatarIconKey: 'star',
    ),
    FamilyProfile(
      id: 'profile_kids',
      name: 'Kids',
      avatarColorValue: 0xFF16A34A,
      avatarIconKey: 'kids',
      isKids: true,
    ),
    FamilyProfile(
      id: 'profile_guest',
      name: 'Guest',
      avatarColorValue: 0xFF9333EA,
      avatarIconKey: 'smile',
    ),
  ];
}
