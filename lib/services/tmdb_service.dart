import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/media_item.dart';

class TmdbMetadata {
  const TmdbMetadata({
    required this.title,
    required this.overview,
    this.posterUrl,
    this.backdropUrl,
    this.rating,
    this.year,
    this.genres = const [],
  });

  final String title;
  final String overview;
  final String? posterUrl;
  final String? backdropUrl;
  final double? rating;
  final int? year;
  final List<String> genres;
}

class TmdbWatchProvider {
  const TmdbWatchProvider({required this.name, this.logoUrl});

  final String name;
  final String? logoUrl;
}

class TmdbWatchExtras {
  const TmdbWatchExtras({
    this.trailerUrl,
    this.watchLink,
    this.providers = const [],
  });

  final String? trailerUrl;
  final String? watchLink;
  final List<TmdbWatchProvider> providers;
}

/// TMDB (The Movie Database) catalog discovery, metadata enrichment,
/// official trailer lookup, and "Where to Watch" streaming provider service.
class TmdbService {
  TmdbService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, TmdbMetadata?> _cache = {};
  final Map<String, TmdbWatchExtras> _extrasCache = {};

  static const Duration _timeout = Duration(seconds: 10);
  static const String _imgBase = 'https://image.tmdb.org/t/p';

  static const Map<int, String> _genreNames = {
    28: 'Action',
    12: 'Adventure',
    16: 'Animation',
    35: 'Comedy',
    80: 'Crime',
    99: 'Documentary',
    18: 'Drama',
    10751: 'Family',
    14: 'Fantasy',
    36: 'History',
    27: 'Horror',
    10402: 'Music',
    9648: 'Mystery',
    10749: 'Romance',
    878: 'Sci-Fi',
    53: 'Thriller',
    10752: 'War',
    37: 'Western',
    10759: 'Action & Adventure',
    10762: 'Kids',
    10765: 'Sci-Fi & Fantasy',
  };

  Future<bool> testApiKey(String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) return false;
    try {
      final uri = Uri.https('api.themoviedb.org', '/3/configuration', {
        'api_key': key,
      });
      final res = await _client.get(uri).timeout(_timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Fetches curated live TMDB collections: New Releases, Trending, Studio Ghibli,
  /// Disney & Pixar, and Popular TV Shows.
  Future<Map<String, List<MediaItem>>> fetchDiscoveryRows(String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) return const {};

    final results = await Future.wait([
      _fetchEndpoint(
        apiKey: key,
        path: '/3/movie/now_playing',
        rowLabel: 'New Releases',
        isSeries: false,
        defaultKids: false,
        markFirstFeatured: true,
      ),
      _fetchEndpoint(
        apiKey: key,
        path: '/3/trending/movie/week',
        rowLabel: 'Trending Now',
        isSeries: false,
        defaultKids: false,
        markFirstFeatured: true,
      ),
      _fetchEndpoint(
        apiKey: key,
        path: '/3/discover/movie',
        extraParams: {'with_companies': '10342', 'sort_by': 'popularity.desc'},
        rowLabel: 'Studio Ghibli',
        isSeries: false,
        defaultKids: true,
        markFirstFeatured: true,
      ),
      _fetchEndpoint(
        apiKey: key,
        path: '/3/discover/movie',
        extraParams: {'with_companies': '2|3', 'sort_by': 'popularity.desc'},
        rowLabel: 'Disney & Pixar',
        isSeries: false,
        defaultKids: true,
      ),
      _fetchEndpoint(
        apiKey: key,
        path: '/3/tv/popular',
        rowLabel: 'Popular TV Shows',
        isSeries: true,
        defaultKids: false,
      ),
    ]);

    final map = <String, List<MediaItem>>{};
    final labels = [
      'New Releases',
      'Trending Now',
      'Studio Ghibli',
      'Disney & Pixar',
      'Popular TV Shows',
    ];
    for (var i = 0; i < labels.length; i++) {
      if (results[i].isNotEmpty) {
        map[labels[i]] = results[i];
      }
    }
    return map;
  }

  Future<List<MediaItem>> searchAll(
    String apiKey,
    String query, {
    bool kidsOnly = false,
  }) async {
    final key = apiKey.trim();
    final q = query.trim();
    if (key.isEmpty || q.isEmpty) return const [];

    try {
      final uri = Uri.https('api.themoviedb.org', '/3/search/multi', {
        'api_key': key,
        'query': q,
        'include_adult': 'false',
      });
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final decoded = jsonDecode(res.body);
      final raw = decoded is Map && decoded['results'] is List
          ? (decoded['results'] as List)
          : const [];

      final items = <MediaItem>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        final mediaType = (entry['media_type'] ?? '').toString();
        if (mediaType != 'movie' && mediaType != 'tv') continue;
        final item = _parseTmdbItem(
          Map<String, dynamic>.from(entry),
          isSeries: mediaType == 'tv',
          rowLabel: 'TMDB',
          defaultKids: false,
        );
        if (item == null) continue;
        if (kidsOnly && !item.isKidsFriendly) continue;
        items.add(item);
      }

      // If the query matches a person (actor, director, creator), add the
      // titles that person is known for.
      final persons = <int>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        if ((entry['media_type'] ?? '').toString() != 'person') continue;
        final pid = (entry['id'] as num?)?.toInt();
        if (pid != null && pid > 0 && !persons.contains(pid)) persons.add(pid);
        if (persons.length >= 3) break;
      }
      if (persons.isNotEmpty) {
        final seen = {for (final item in items) item.id};
        final creditLists = await Future.wait(
          persons.map((id) => _fetchPersonCredits(apiKey: key, personId: id)),
        );
        for (final list in creditLists) {
          for (final item in list) {
            if (!seen.add(item.id)) continue;
            if (kidsOnly && !item.isKidsFriendly) continue;
            items.add(item);
          }
        }
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  /// Fetches movies and shows for a TMDB person (cast and crew credits).
  Future<List<MediaItem>> _fetchPersonCredits({
    required String apiKey,
    required int personId,
  }) async {
    try {
      final uri = Uri.https(
        'api.themoviedb.org',
        '/3/person/$personId/combined_credits',
        {'api_key': apiKey, 'language': 'en-US'},
      );
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return const [];
      final credits = <Map<String, dynamic>>[];
      for (final bucket in ['cast', 'crew']) {
        final list = decoded[bucket];
        if (list is! List) continue;
        for (final raw in list) {
          if (raw is! Map) continue;
          final mediaType = (raw['media_type'] ?? '').toString();
          if (mediaType != 'movie' && mediaType != 'tv') continue;
          credits.add(Map<String, dynamic>.from(raw));
        }
      }
      credits.sort((a, b) {
        final pa = (a['popularity'] as num?)?.toDouble() ?? 0;
        final pb = (b['popularity'] as num?)?.toDouble() ?? 0;
        return pb.compareTo(pa);
      });
      final items = <MediaItem>[];
      final seen = <String>{};
      for (final credit in credits) {
        final item = _parseTmdbItem(
          credit,
          isSeries: (credit['media_type'] ?? '').toString() == 'tv',
          rowLabel: 'TMDB',
          defaultKids: false,
        );
        if (item == null) continue;
        if (!seen.add(item.id)) continue;
        items.add(item);
        if (items.length >= 24) break;
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  final Map<String, List<MediaItem>> _recommendationsCache = {};

  /// Fetches TMDB recommendations for one title. Falls back to similar titles.
  Future<List<MediaItem>> fetchRecommendations({
    required String apiKey,
    required int tmdbId,
    required bool isSeries,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || tmdbId <= 0) return const [];
    final cacheKey = '${isSeries ? 'tv' : 'movie'}|recs|$tmdbId';
    final cached = _recommendationsCache[cacheKey];
    if (cached != null) return cached;
    final kind = isSeries ? 'tv' : 'movie';
    for (final path in ['recommendations', 'similar']) {
      try {
        final uri = Uri.https('api.themoviedb.org', '/3/$kind/$tmdbId/$path', {
          'api_key': key,
          'language': 'en-US',
          'page': '1',
        });
        final res = await _client.get(uri).timeout(_timeout);
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(res.body);
        final raw = decoded is Map && decoded['results'] is List
            ? (decoded['results'] as List)
            : const [];
        final items = <MediaItem>[];
        for (final entry in raw) {
          if (entry is! Map) continue;
          final item = _parseTmdbItem(
            Map<String, dynamic>.from(entry),
            isSeries: isSeries,
            rowLabel: 'Recommended',
            defaultKids: false,
          );
          if (item != null) items.add(item);
          if (items.length >= 12) break;
        }
        if (items.isNotEmpty) {
          _recommendationsCache[cacheKey] = items;
          return items;
        }
      } catch (_) {
        // Try the next endpoint.
      }
    }
    _recommendationsCache[cacheKey] = const [];
    return const [];
  }

  /// Fetches official YouTube trailer URL and "Where to Watch" providers for a TMDB title.
  Future<TmdbWatchExtras> fetchWatchExtras({
    required String apiKey,
    required int tmdbId,
    required bool isSeries,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) return const TmdbWatchExtras();

    final cacheKey = '${isSeries ? 'tv' : 'movie'}_$tmdbId';
    final cached = _extrasCache[cacheKey];
    if (cached != null) return cached;

    final kind = isSeries ? 'tv' : 'movie';
    String? trailerUrl;
    String? watchLink;
    final providers = <TmdbWatchProvider>[];

    try {
      final responses = await Future.wait([
        _client
            .get(
              Uri.https('api.themoviedb.org', '/3/$kind/$tmdbId/videos', {
                'api_key': key,
              }),
            )
            .timeout(_timeout),
        _client
            .get(
              Uri.https(
                'api.themoviedb.org',
                '/3/$kind/$tmdbId/watch/providers',
                {'api_key': key},
              ),
            )
            .timeout(_timeout),
      ]);

      // Parse official YouTube trailer
      if (responses[0].statusCode == 200) {
        final vData = jsonDecode(responses[0].body);
        final videos = vData is Map && vData['results'] is List
            ? (vData['results'] as List).whereType<Map>().toList()
            : const <Map>[];
        Map? best;
        for (final v in videos) {
          if ((v['site'] ?? '').toString().toLowerCase() != 'youtube') continue;
          final type = (v['type'] ?? '').toString().toLowerCase();
          if (type == 'trailer') {
            best = v;
            if (v['official'] == true) break;
          }
          best ??= v;
        }
        final ytKey = best?['key']?.toString();
        if (ytKey != null && ytKey.isNotEmpty) {
          trailerUrl = 'https://www.youtube.com/watch?v=$ytKey';
        }
      }

      // Parse streaming providers (prefer PH, then US, then first available region)
      if (responses[1].statusCode == 200) {
        final pData = jsonDecode(responses[1].body);
        final regions = pData is Map && pData['results'] is Map
            ? Map<String, dynamic>.from(pData['results'] as Map)
            : const <String, dynamic>{};
        Map<String, dynamic>? region;
        for (final code in ['PH', 'US', 'GB']) {
          if (regions[code] is Map) {
            region = Map<String, dynamic>.from(regions[code] as Map);
            break;
          }
        }
        if (region == null && regions.isNotEmpty) {
          final firstVal = regions.values.first;
          if (firstVal is Map) {
            region = Map<String, dynamic>.from(firstVal);
          }
        }
        if (region != null) {
          watchLink = region['link']?.toString();
          final seen = <String>{};
          for (final bucket in ['flatrate', 'free', 'ads', 'rent']) {
            final list = region[bucket];
            if (list is! List) continue;
            for (final entry in list) {
              if (entry is! Map) continue;
              final name = (entry['provider_name'] ?? '').toString().trim();
              if (name.isEmpty || !seen.add(name)) continue;
              final logoPath = entry['logo_path']?.toString();
              providers.add(
                TmdbWatchProvider(
                  name: name,
                  logoUrl: logoPath != null && logoPath.isNotEmpty
                      ? '$_imgBase/w92$logoPath'
                      : null,
                ),
              );
              if (providers.length >= 6) break;
            }
            if (providers.length >= 6) break;
          }
        }
      }
    } catch (_) {
      // Non-fatal: return whatever we got.
    }

    final extras = TmdbWatchExtras(
      trailerUrl: trailerUrl,
      watchLink: watchLink,
      providers: providers,
    );
    _extrasCache[cacheKey] = extras;
    return extras;
  }

  Future<List<MediaItem>> _fetchEndpoint({
    required String apiKey,
    required String path,
    required String rowLabel,
    required bool isSeries,
    required bool defaultKids,
    Map<String, String> extraParams = const {},
    bool markFirstFeatured = false,
  }) async {
    try {
      final uri = Uri.https('api.themoviedb.org', path, {
        'api_key': apiKey,
        'include_adult': 'false',
        'language': 'en-US',
        ...extraParams,
      });
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final decoded = jsonDecode(res.body);
      final raw = decoded is Map && decoded['results'] is List
          ? (decoded['results'] as List)
          : const [];

      final items = <MediaItem>[];
      for (final entry in raw.take(18)) {
        if (entry is! Map) continue;
        final item = _parseTmdbItem(
          Map<String, dynamic>.from(entry),
          isSeries: isSeries,
          rowLabel: rowLabel,
          defaultKids: defaultKids,
          isFeatured: markFirstFeatured && items.length < 2,
        );
        if (item != null) items.add(item);
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  MediaItem? _parseTmdbItem(
    Map<String, dynamic> map, {
    required bool isSeries,
    required String rowLabel,
    required bool defaultKids,
    bool isFeatured = false,
  }) {
    final tmdbId = (map['id'] as num?)?.toInt();
    final title = (map['title'] ?? map['name'] ?? '').toString().trim();
    if (tmdbId == null || title.isEmpty) return null;

    final posterPath = map['poster_path']?.toString();
    final backdropPath = map['backdrop_path']?.toString();
    final date = (map['release_date'] ?? map['first_air_date'] ?? '').toString();
    final year = date.length >= 4
        ? (int.tryParse(date.substring(0, 4)) ?? 2025)
        : 2025;
    final rating = ((map['vote_average'] as num?)?.toDouble() ?? 7.5);
    final rawGenreIds = (map['genre_ids'] as List?) ?? const [];
    final genres = <String>[rowLabel];
    for (final gid in rawGenreIds) {
      final name = _genreNames[(gid as num?)?.toInt()];
      if (name != null && !genres.contains(name)) {
        genres.add(name);
      }
    }

    final isFamilyGenre = rawGenreIds.any((g) => g == 16 || g == 10751 || g == 10762);
    final kidsFriendly = defaultKids || isFamilyGenre;

    return MediaItem(
      id: 'tmdb_${isSeries ? 'tv' : 'mv'}_$tmdbId',
      tmdbId: tmdbId,
      title: title,
      overview: (map['overview'] ?? '').toString().trim().isNotEmpty
          ? (map['overview'] ?? '').toString().trim()
          : 'Featured on TMDB. Open Details to watch the official trailer or see where to stream.',
      type: isSeries ? MediaType.series : MediaType.movie,
      genres: genres,
      year: year,
      maturityRating: kidsFriendly ? 'PG' : 'PG-13',
      durationMinutes: isSeries ? 45 : 112,
      rating: double.parse(rating.toStringAsFixed(1)),
      accentColorValue: 0xFF6F70B4,
      posterUrl: posterPath != null && posterPath.isNotEmpty
          ? '$_imgBase/w500$posterPath'
          : null,
      backdropUrl: backdropPath != null && backdropPath.isNotEmpty
          ? '$_imgBase/w1280$backdropPath'
          : (posterPath != null && posterPath.isNotEmpty
              ? '$_imgBase/w780$posterPath'
              : null),
      isKidsFriendly: kidsFriendly,
      isFeatured: isFeatured,
      sourceLabel: 'TMDB',
    );
  }

  Future<TmdbMetadata?> lookupMovie({
    required String apiKey,
    required String title,
    int? year,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || title.trim().isEmpty) return null;

    final cacheKey = '${title.toLowerCase()}|${year ?? ''}';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey];
    }

    try {
      final params = <String, String>{
        'api_key': key,
        'query': title,
        'include_adult': 'false',
        if (year != null && year > 1900) 'year': year.toString(),
      };
      final uri = Uri.https('api.themoviedb.org', '/3/search/movie', params);
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) {
        _cache[cacheKey] = null;
        return null;
      }

      final decoded = jsonDecode(res.body);
      final results = decoded is Map && decoded['results'] is List
          ? (decoded['results'] as List)
          : const [];
      if (results.isEmpty || results.first is! Map) {
        _cache[cacheKey] = null;
        return null;
      }

      final first = Map<String, dynamic>.from(results.first as Map);
      final posterPath = first['poster_path']?.toString();
      final backdropPath = first['backdrop_path']?.toString();
      final releaseDate = (first['release_date'] ?? '').toString();
      final parsedYear = releaseDate.length >= 4
          ? int.tryParse(releaseDate.substring(0, 4))
          : null;

      final metadata = TmdbMetadata(
        title: (first['title'] ?? title).toString(),
        overview: (first['overview'] ?? '').toString(),
        posterUrl: posterPath != null && posterPath.isNotEmpty
            ? '$_imgBase/w500$posterPath'
            : null,
        backdropUrl: backdropPath != null && backdropPath.isNotEmpty
            ? '$_imgBase/w1280$backdropPath'
            : null,
        rating: (first['vote_average'] as num?)?.toDouble(),
        year: parsedYear,
      );
      _cache[cacheKey] = metadata;
      return metadata;
    } catch (_) {
      return null;
    }
  }

  /// Looks up a TMDB title by its TMDB id (accurate for both movies and TV).
  Future<TmdbMetadata?> lookupById({
    required String apiKey,
    required int tmdbId,
    required bool isSeries,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || tmdbId <= 0) return null;

    final cacheKey = '${isSeries ? 'tv' : 'movie'}|id|$tmdbId';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey];
    }

    try {
      final kind = isSeries ? 'tv' : 'movie';
      final uri = Uri.https('api.themoviedb.org', '/3/$kind/$tmdbId', {
        'api_key': key,
        'language': 'en-US',
      });
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) {
        _cache[cacheKey] = null;
        return null;
      }
      final data = jsonDecode(res.body);
      if (data is! Map) {
        _cache[cacheKey] = null;
        return null;
      }
      final first = Map<String, dynamic>.from(data);
      final metadata = _metadataFromTmdbMap(first);
      _cache[cacheKey] = metadata;
      return metadata;
    } catch (_) {
      return null;
    }
  }

  Future<TmdbMetadata?> lookupShow({
    required String apiKey,
    required String title,
    int? year,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || title.trim().isEmpty) return null;

    final cacheKey = 'tv|${title.toLowerCase()}|${year ?? ''}';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey];

    try {
      final params = <String, String>{
        'api_key': key,
        'query': title,
        'include_adult': 'false',
        if (year != null && year > 1900) 'first_air_date_year': year.toString(),
      };
      final uri = Uri.https('api.themoviedb.org', '/3/search/tv', params);
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) {
        _cache[cacheKey] = null;
        return null;
      }
      final decoded = jsonDecode(res.body);
      final results = decoded is Map && decoded['results'] is List
          ? (decoded['results'] as List)
          : const [];
      if (results.isEmpty || results.first is! Map) {
        _cache[cacheKey] = null;
        return null;
      }
      final metadata = _metadataFromTmdbMap(
        Map<String, dynamic>.from(results.first as Map),
      );
      _cache[cacheKey] = metadata;
      return metadata;
    } catch (_) {
      return null;
    }
  }

  TmdbMetadata _metadataFromTmdbMap(Map<String, dynamic> first) {
    final posterPath = first['poster_path']?.toString();
    final backdropPath = first['backdrop_path']?.toString();
    final date = (first['release_date'] ?? first['first_air_date'] ?? '')
        .toString();
    final parsedYear = date.length >= 4
        ? int.tryParse(date.substring(0, 4))
        : null;
    final rawGenres = first['genres'];
    final genres = <String>[];
    if (rawGenres is List) {
      for (final entry in rawGenres) {
        if (entry is! Map) continue;
        final name = (entry['name'] ?? '').toString().trim();
        if (name.isNotEmpty && !genres.contains(name)) genres.add(name);
      }
    }
    return TmdbMetadata(
      title: (first['title'] ?? first['name'] ?? '').toString(),
      overview: (first['overview'] ?? '').toString(),
      posterUrl: posterPath != null && posterPath.isNotEmpty
          ? '$_imgBase/w500$posterPath'
          : null,
      backdropUrl: backdropPath != null && backdropPath.isNotEmpty
          ? '$_imgBase/w1280$backdropPath'
          : null,
      rating: (first['vote_average'] as num?)?.toDouble(),
      year: parsedYear,
      genres: genres,
    );
  }

  final Map<String, List<Episode>> _episodesCache = {};

  /// Fetches the episode list with season numbers, titles, overviews and
  /// still images for a TV show from TMDB.
  Future<List<Episode>> fetchTvEpisodes({
    required String apiKey,
    required int tmdbId,
    required String vidsrcId,
    int maxSeasons = 10,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || tmdbId <= 0) return const [];

    final cacheKey = 'tv|episodes|$tmdbId';
    final cached = _episodesCache[cacheKey];
    if (cached != null) return cached;

    try {
      final uri = Uri.https('api.themoviedb.org', '/3/tv/$tmdbId', {
        'api_key': key,
        'language': 'en-US',
      });
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final data = jsonDecode(res.body);
      if (data is! Map || data['seasons'] is! List) return const [];

      final seasonNumbers = <int>[];
      for (final raw in (data['seasons'] as List)) {
        if (raw is! Map) continue;
        final n = (raw['season_number'] as num?)?.toInt() ?? 0;
        if (n > 0) seasonNumbers.add(n);
      }
      seasonNumbers.sort();
      final seasons = seasonNumbers.take(maxSeasons).toList();
      if (seasons.isEmpty) return const [];

      final episodes = <Episode>[];
      const batchSize = 4;
      for (var start = 0; start < seasons.length; start += batchSize) {
        final end = (start + batchSize) < seasons.length
            ? start + batchSize
            : seasons.length;
        final batches = await Future.wait(
          List.generate(end - start, (i) async {
            final seasonNumber = seasons[start + i];
            try {
              final sUri = Uri.https(
                'api.themoviedb.org',
                '/3/tv/$tmdbId/season/$seasonNumber',
                {'api_key': key, 'language': 'en-US'},
              );
              final sRes = await _client.get(sUri).timeout(_timeout);
              if (sRes.statusCode != 200) return const <Episode>[];
              final sData = jsonDecode(sRes.body);
              if (sData is! Map || sData['episodes'] is! List) {
                return const <Episode>[];
              }
              final list = <Episode>[];
              for (final raw in (sData['episodes'] as List)) {
                if (raw is! Map) continue;
                final ep = (raw['episode_number'] as num?)?.toInt() ?? 0;
                if (ep <= 0) continue;
                final name = (raw['name'] ?? '').toString().trim();
                final overview = (raw['overview'] ?? '').toString().trim();
                final runtime = (raw['runtime'] as num?)?.toInt();
                final stillPath = raw['still_path']?.toString();
                list.add(
                  Episode(
                    id: 'vidsrc_${vidsrcId}_s${seasonNumber}e$ep',
                    seasonNumber: seasonNumber,
                    episodeNumber: ep,
                    title: name.isEmpty ? 'Episode $ep' : name,
                    overview: overview,
                    durationMinutes: (runtime != null && runtime > 0)
                        ? runtime
                        : 45,
                    streamUrl: '',
                    thumbnailUrl:
                        stillPath != null && stillPath.isNotEmpty
                        ? '$_imgBase/w300$stillPath'
                        : null,
                  ),
                );
              }
              return list;
            } catch (_) {
              return const <Episode>[];
            }
          }),
        );
        for (final part in batches) {
          episodes.addAll(part);
        }
      }

      episodes.sort((a, b) {
        final s = a.seasonNumber.compareTo(b.seasonNumber);
        return s != 0 ? s : a.episodeNumber.compareTo(b.episodeNumber);
      });
      _episodesCache[cacheKey] = episodes;
      return episodes;
    } catch (_) {
      return const [];
    }
  }

  Future<List<MediaItem>> enrichCatalog(
    List<MediaItem> items, {
    required String apiKey,
    int maxItems = 18,
    void Function(List<MediaItem> items)? onPartial,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty || items.isEmpty) return items;

    final updated = List<MediaItem>.from(items);
    final limit = items.length < maxItems ? items.length : maxItems;

    Future<void> enrichOne(int index) async {
      final item = items[index];
      final isSeries = item.type == MediaType.series;
      TmdbMetadata? meta;
      if (item.tmdbId != null && item.tmdbId! > 0) {
        meta = await lookupById(
          apiKey: key,
          tmdbId: item.tmdbId!,
          isSeries: isSeries,
        );
      }
      meta ??= isSeries
          ? await lookupShow(apiKey: key, title: item.title, year: item.year)
          : await lookupMovie(apiKey: key, title: item.title, year: item.year);
      if (meta == null) return;
      updated[index] = item.copyWith(
        posterUrl: meta.posterUrl ?? item.posterUrl,
        backdropUrl: meta.backdropUrl ?? meta.posterUrl ?? item.backdropUrl,
        overview: meta.overview.isNotEmpty ? meta.overview : item.overview,
        rating: (meta.rating != null && meta.rating! > 0)
            ? double.parse(meta.rating!.toStringAsFixed(1))
            : item.rating,
        year: meta.year ?? item.year,
        genres: meta.genres.isNotEmpty ? meta.genres : item.genres,
      );
    }

    // Small batches keep us under the TMDB rate limit.
    const batchSize = 8;
    for (var start = 0; start < limit; start += batchSize) {
      final end = (start + batchSize) < limit ? start + batchSize : limit;
      await Future.wait(
        List.generate(end - start, (i) => enrichOne(start + i)),
      );
      onPartial?.call(List<MediaItem>.from(updated));
    }

    return updated;
  }
}
