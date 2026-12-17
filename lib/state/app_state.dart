import 'package:flutter/material.dart';
import '../models/family_profile.dart';
import '../models/media_item.dart';
import '../models/server_config.dart';
import '../services/storage_service.dart';
import '../services/tmdb_service.dart';
import '../services/vidsrc_service.dart';

class ContinueWatchingEntry {
  const ContinueWatchingEntry({
    required this.item,
    required this.progress,
    this.episode,
  });

  final MediaItem item;
  final WatchProgress progress;
  final Episode? episode;
}

class AppState extends ChangeNotifier {
  AppState({
    StorageService? storage,
    TmdbService? tmdbService,
    VidsrcService? vidsrcService,
    this.autoLoadRemote = true,
  }) : _storage = storage ?? StorageService(),
       _tmdbService = tmdbService ?? TmdbService(),
       _vidsrcService = vidsrcService ?? VidsrcService();

  final StorageService _storage;
  final TmdbService _tmdbService;
  final VidsrcService _vidsrcService;
  final bool autoLoadRemote;

  bool _isInitialized = false;
  bool _isLoadingVidsrc = false;
  List<FamilyProfile> _profiles = FamilyProfile.defaultProfiles();
  String? _activeProfileId;
  ServerConfig _serverConfig = const ServerConfig();
  List<MediaItem> _vidsrcItems = const [];
  String _serverStatus = 'VidSrc is ready';
  ThemeMode _themeMode = ThemeMode.dark;
  bool _largeTextMode = false;

  bool get isInitialized => _isInitialized;
  bool get isLoadingVidsrc => _isLoadingVidsrc;
  List<FamilyProfile> get profiles => List.unmodifiable(_profiles);
  ServerConfig get serverConfig => _serverConfig;
  String get serverStatus => _serverStatus;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode != ThemeMode.light;
  bool get largeTextMode => _largeTextMode;
  int get vidsrcMovieCount => _vidsrcItems.length;

  List<MediaItem> get vidsrcItems {
    if (!_serverConfig.includeVidsrc) return const [];
    final kidsOnly = activeProfile?.isKids ?? false;
    return kidsOnly ? const [] : List.unmodifiable(_vidsrcItems);
  }

  FamilyProfile? get activeProfile {
    if (_activeProfileId == null) return null;
    for (final profile in _profiles) {
      if (profile.id == _activeProfileId) return profile;
    }
    return null;
  }

  List<MediaItem> get allCatalogItems {
    final combined = <MediaItem>[];
    final seen = <String>{};
    void addAllUnique(Iterable<MediaItem> list) {
      for (final item in list) {
        if (seen.add(item.id)) combined.add(item);
      }
    }

    if (_serverConfig.includeVidsrc) {
      addAllUnique(_vidsrcItems);
    }

    final profile = activeProfile;
    if (profile != null && profile.isKids) {
      return combined.where((item) => item.isKidsFriendly).toList();
    }
    return combined;
  }

  List<MediaItem> get featuredItems {
    final items = allCatalogItems;
    final featured = items.where((i) => i.isFeatured).toList();
    return featured.isNotEmpty ? featured : items.take(4).toList();
  }

  List<MediaItem> get movies =>
      allCatalogItems.where((i) => i.type == MediaType.movie).toList();

  static const Set<String> _ignoredHomeGenres = {
    'VidSrc',
    'TMDB',
    'Featured',
  };

  List<String> _homeGenresOf(MediaItem item) =>
      item.genres.where((g) => !_ignoredHomeGenres.contains(g)).toList();

  /// Personalized picks for the active profile, based on its saved titles,
  /// watch history and the genres of those titles.
  List<MediaItem> get topPicksForProfile {
    final profile = activeProfile;
    if (profile == null) return const [];
    final items = allCatalogItems;
    if (items.isEmpty) return const [];

    final savedIds = profile.myListIds.toSet();
    final watchedIds = profile.watchProgress.keys.toSet();
    final seedGenres = <String>{};
    for (final item in items) {
      if (savedIds.contains(item.id) || watchedIds.contains(item.id)) {
        seedGenres.addAll(_homeGenresOf(item));
      }
    }

    final picks = <MediaItem>[];
    final used = <String>{};
    if (seedGenres.isNotEmpty) {
      final matched = items
          .where(
            (i) =>
                !savedIds.contains(i.id) &&
                _homeGenresOf(i).any(seedGenres.contains),
          )
          .toList()
        ..sort((a, b) => b.rating.compareTo(a.rating));
      for (final item in matched) {
        if (used.add(item.id)) picks.add(item);
        if (picks.length >= 18) break;
      }
    }
    if (picks.length < 12) {
      final fallback = items.where((i) => !used.contains(i.id)).toList()
        ..sort((a, b) => b.rating.compareTo(a.rating));
      for (final item in fallback) {
        if (used.add(item.id)) picks.add(item);
        if (picks.length >= 18) break;
      }
    }
    return picks;
  }

  /// Latest watched or saved title plus similar titles to recommend.
  ({MediaItem seed, List<MediaItem> items})? get becauseYouWatched {
    final profile = activeProfile;
    if (profile == null) return null;
    final items = allCatalogItems;
    if (items.isEmpty) return null;
    final byId = {for (final item in items) item.id: item};

    MediaItem? seed;
    final progressEntries = profile.watchProgress.values.toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    for (final progress in progressEntries) {
      final match = byId[progress.mediaId];
      if (match != null) {
        seed = match;
        break;
      }
    }
    if (seed == null) {
      for (final id in profile.myListIds) {
        final match = byId[id];
        if (match != null) {
          seed = match;
          break;
        }
      }
    }
    if (seed == null) return null;
    final seedItem = seed;
    final seedGenres = _homeGenresOf(seedItem).toSet();
    if (seedGenres.isEmpty) return null;

    final similar = items
        .where(
          (i) =>
              i.id != seedItem.id &&
              _homeGenresOf(i).any(seedGenres.contains),
        )
        .toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    if (similar.isEmpty) return null;
    return (seed: seedItem, items: similar.take(18).toList());
  }

  List<MediaItem> get series =>
      allCatalogItems.where((i) => i.type == MediaType.series).toList();

  List<MediaItem> get myListItems {
    final profile = activeProfile;
    if (profile == null) return const [];
    final byId = {for (final item in allCatalogItems) item.id: item};
    return profile.myListIds
        .map((id) => byId[id])
        .whereType<MediaItem>()
        .toList();
  }

  List<ContinueWatchingEntry> get continueWatching {
    final profile = activeProfile;
    if (profile == null) return const [];
    final byId = {for (final item in allCatalogItems) item.id: item};
    final entries = <ContinueWatchingEntry>[];
    for (final progress in profile.watchProgress.values) {
      if (!progress.isInProgress) continue;
      final item = byId[progress.mediaId];
      if (item == null) continue;
      entries.add(
        ContinueWatchingEntry(
          item: item,
          progress: progress,
          episode: item.findEpisode(progress.episodeId),
        ),
      );
    }
    entries.sort(
      (a, b) => b.progress.updatedAtMs.compareTo(a.progress.updatedAtMs),
    );
    return entries;
  }

  Map<String, List<MediaItem>> get genreRows {
    final rows = <String, List<MediaItem>>{};
    for (final item in allCatalogItems) {
      for (final genre in item.genres) {
        if (genre == 'Featured' || genre == 'VidSrc') continue;
        rows.putIfAbsent(genre, () => []).add(item);
      }
    }
    return rows;
  }

  bool isInMyList(String mediaId) {
    return activeProfile?.myListIds.contains(mediaId) ?? false;
  }

  WatchProgress? progressFor(String mediaId) {
    return activeProfile?.watchProgress[mediaId];
  }

  List<MediaItem> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return allCatalogItems;
    return allCatalogItems.where((item) {
      if (item.title.toLowerCase().contains(q)) return true;
      if (item.overview.toLowerCase().contains(q)) return true;
      if (item.genres.any((g) => g.toLowerCase().contains(q))) return true;
      if (item.year.toString().contains(q)) return true;
      return false;
    }).toList();
  }

  Future<bool> testTmdbKey(String apiKey) {
    return _tmdbService.testApiKey(apiKey);
  }

  Future<void> initialize() async {
    _profiles = await _storage.loadProfiles();
    _serverConfig = await _storage.loadServerConfig();
    _themeMode = await _storage.loadThemeMode();
    _largeTextMode = await _storage.loadLargeTextMode();
    _isInitialized = true;
    notifyListeners();

    if (!autoLoadRemote) return;

    if (_serverConfig.includeVidsrc) {
      refreshVidsrcCatalog();
    }
  }

  Future<void> refreshVidsrcCatalog() async {
    if (!_serverConfig.includeVidsrc) {
      _vidsrcItems = const [];
      _serverStatus = 'VidSrc is off. Turn it on to load titles.';
      notifyListeners();
      return;
    }
    _isLoadingVidsrc = true;
    _serverStatus = 'Loading VidSrc titles...';
    notifyListeners();

    var loaded = await _vidsrcService.fetchCatalog(
      maxInfoRequests: 0,
      maxShowInfoRequests: 0,
    );
    _vidsrcItems = loaded;
    _serverStatus = loaded.isEmpty
        ? 'No VidSrc titles loaded. Check the internet and try Reload VidSrc.'
        : 'Loaded ${loaded.length} VidSrc titles';
    notifyListeners();

    if (_serverConfig.hasTmdbKey && loaded.isNotEmpty) {
      loaded = await _tmdbService.enrichCatalog(
        loaded,
        apiKey: _serverConfig.tmdbApiKey,
        maxItems: loaded.length,
        onPartial: (partial) {
          _vidsrcItems = partial;
          notifyListeners();
        },
      );
      _vidsrcItems = loaded;
    }
    _isLoadingVidsrc = false;
    notifyListeners();
  }

  /// Loads seasons and episodes for a TV show when the user opens it.
  Future<MediaItem> withSeriesEpisodes(MediaItem item) async {
    if (!item.isSeries || item.episodes.isNotEmpty) return item;
    final tmdbId = item.tmdbId;
    final vidsrcId = item.vidsrcId ?? tmdbId?.toString() ?? '';
    if (vidsrcId.isEmpty) return item;

    var episodes = <Episode>[];
    if (tmdbId != null && tmdbId > 0 && _serverConfig.hasTmdbKey) {
      episodes = await _tmdbService.fetchTvEpisodes(
        apiKey: _serverConfig.tmdbApiKey,
        tmdbId: tmdbId,
        vidsrcId: vidsrcId,
      );
    }
    if (episodes.isEmpty && (item.vidsrcId ?? '').isNotEmpty) {
      final info = await _vidsrcService.fetchShowInfo(item);
      episodes = info?.episodes ?? const [];
    }
    if (episodes.isEmpty) return item;

    final updated = item.copyWith(episodes: episodes);
    final idx = _vidsrcItems.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      _vidsrcItems = [..._vidsrcItems]
        ..[idx] = _vidsrcItems[idx].copyWith(episodes: episodes);
      notifyListeners();
    }
    return updated;
  }

  /// Searches TMDB for titles that are not in the loaded catalog.
  Future<List<MediaItem>> searchOnline(String query) async {
    if (!_serverConfig.hasTmdbKey) return const [];
    return _tmdbService.searchAll(
      _serverConfig.tmdbApiKey,
      query,
      kidsOnly: activeProfile?.isKids ?? false,
    );
  }

  /// Similar titles from the catalog plus TMDB recommendations for a title.
  Future<List<MediaItem>> recommendationsFor(MediaItem item) async {
    const ignored = {'VidSrc', 'TMDB', 'Featured', 'Recommended'};
    final seedGenres = item.genres.where((g) => !ignored.contains(g)).toSet();
    final related = allCatalogItems
        .where(
          (other) =>
              other.id != item.id &&
              other.genres.any(seedGenres.contains),
        )
        .take(8)
        .toList();
    final result = [...related];
    final seen = {item.id, ...result.map((e) => e.id)};
    final tmdbId = item.tmdbId;
    if (tmdbId != null && tmdbId > 0 && _serverConfig.hasTmdbKey) {
      final remote = await _tmdbService.fetchRecommendations(
        apiKey: _serverConfig.tmdbApiKey,
        tmdbId: tmdbId,
        isSeries: item.isSeries,
      );
      final kidsOnly = activeProfile?.isKids ?? false;
      for (final rec in remote) {
        if (kidsOnly && !rec.isKidsFriendly) continue;
        if (!seen.add(rec.id)) continue;
        result.add(rec);
        if (result.length >= 16) break;
      }
    }
    return result;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    await _storage.saveThemeMode(mode);
    notifyListeners();
  }

  Future<void> toggleThemeMode() {
    return setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setLargeTextMode(bool enabled) async {
    if (_largeTextMode == enabled) return;
    _largeTextMode = enabled;
    await _storage.saveLargeTextMode(enabled);
    notifyListeners();
  }

  Future<void> toggleLargeTextMode() => setLargeTextMode(!_largeTextMode);

  Future<void> selectProfile(String profileId) async {
    _activeProfileId = profileId;
    await _storage.saveActiveProfileId(profileId);
    notifyListeners();
  }

  Future<void> clearActiveProfile() async {
    _activeProfileId = null;
    await _storage.saveActiveProfileId(null);
    notifyListeners();
  }

  Future<void> addProfile({
    required String name,
    required int avatarColorValue,
    required String avatarIconKey,
    required bool isKids,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final profile = FamilyProfile(
      id: 'profile_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      avatarColorValue: avatarColorValue,
      avatarIconKey: avatarIconKey,
      isKids: isKids,
    );
    _profiles = [..._profiles, profile];
    await _storage.saveProfiles(_profiles);
    notifyListeners();
  }

  Future<void> deleteProfile(String profileId) async {
    if (_profiles.length <= 1) return;
    _profiles = _profiles.where((p) => p.id != profileId).toList();
    if (_activeProfileId == profileId) {
      _activeProfileId = null;
    }
    await _storage.saveProfiles(_profiles);
    notifyListeners();
  }

  Future<void> toggleMyList(String mediaId) async {
    final current = activeProfile;
    if (current == null) return;
    final updatedIds = [...current.myListIds];
    if (updatedIds.contains(mediaId)) {
      updatedIds.remove(mediaId);
    } else {
      updatedIds.insert(0, mediaId);
    }
    await _updateProfile(current.copyWith(myListIds: updatedIds));
  }

  Future<void> saveWatchProgress({
    required String mediaId,
    required int positionSeconds,
    required int durationSeconds,
    String? episodeId,
  }) async {
    final current = activeProfile;
    if (current == null || durationSeconds <= 0) return;
    final updated = Map<String, WatchProgress>.from(current.watchProgress);
    final fraction = positionSeconds / durationSeconds;
    if (fraction >= 0.94) {
      updated.remove(mediaId);
    } else if (positionSeconds >= 3) {
      updated[mediaId] = WatchProgress(
        mediaId: mediaId,
        positionSeconds: positionSeconds,
        durationSeconds: durationSeconds,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        episodeId: episodeId,
      );
    }
    await _updateProfile(current.copyWith(watchProgress: updated));
  }

  /// Saves the title and episode the user just opened in the player.
  Future<void> recordWatchHistory(
    MediaItem item, {
    Episode? episode,
    int? seasonNumber,
    int? episodeNumber,
  }) async {
    final current = activeProfile;
    if (current == null) return;
    final entry = WatchHistoryEntry(
      mediaId: item.id,
      title: item.title,
      isSeries: item.isSeries,
      year: item.year,
      watchedAtMs: DateTime.now().millisecondsSinceEpoch,
      posterUrl: item.posterUrl,
      backdropUrl: item.backdropUrl,
      vidsrcId: item.vidsrcId,
      tmdbId: item.tmdbId,
      episodeId: episode?.id,
      seasonNumber: seasonNumber ?? episode?.seasonNumber,
      episodeNumber: episodeNumber ?? episode?.episodeNumber,
    );
    final updated = [
      entry,
      ...current.watchHistory.where((e) => e.mediaId != item.id),
    ].take(40).toList();
    await _updateProfile(current.copyWith(watchHistory: updated));
  }

  WatchHistoryEntry? historyFor(String mediaId) {
    final profile = activeProfile;
    if (profile == null) return null;
    for (final entry in profile.watchHistory) {
      if (entry.mediaId == mediaId) return entry;
    }
    return null;
  }

  /// Watch history for the active profile, newest first.
  List<({MediaItem item, WatchHistoryEntry entry, Episode? episode})>
  get watchHistory {
    final profile = activeProfile;
    if (profile == null) return const [];
    final byId = {for (final item in allCatalogItems) item.id: item};
    final list = <
      ({MediaItem item, WatchHistoryEntry entry, Episode? episode})
    >[];
    for (final entry in profile.watchHistory) {
      final item = byId[entry.mediaId] ?? entry.toMediaItem();
      if (profile.isKids && !item.isKidsFriendly) continue;
      Episode? episode;
      if (item.isSeries) {
        episode = item.findEpisode(entry.episodeId);
        if (episode == null &&
            entry.seasonNumber != null &&
            entry.episodeNumber != null) {
          for (final candidate in item.episodesForSeason(
            entry.seasonNumber!,
          )) {
            if (candidate.episodeNumber == entry.episodeNumber) {
              episode = candidate;
              break;
            }
          }
        }
      }
      list.add((item: item, entry: entry, episode: episode));
    }
    return list;
  }

  Future<void> clearWatchHistory() async {
    final current = activeProfile;
    if (current == null) return;
    await _updateProfile(current.copyWith(watchHistory: const []));
  }

  Future<void> removeContinueWatching(String mediaId) async {
    final current = activeProfile;
    if (current == null) return;
    final updated = Map<String, WatchProgress>.from(current.watchProgress)
      ..remove(mediaId);
    await _updateProfile(current.copyWith(watchProgress: updated));
  }

  Future<void> _updateProfile(FamilyProfile updated) async {
    _profiles = _profiles
        .map((p) => p.id == updated.id ? updated : p)
        .toList();
    await _storage.saveProfiles(_profiles);
    notifyListeners();
  }

  Future<void> updateServerConfig(ServerConfig config) async {
    _serverConfig = config;
    await _storage.saveServerConfig(config);
    if (config.includeVidsrc) {
      await refreshVidsrcCatalog();
    } else {
      _vidsrcItems = const [];
      _serverStatus = 'VidSrc is off. Turn it on to load titles.';
      notifyListeners();
    }
  }
}
