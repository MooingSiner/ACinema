import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/media_item.dart';

/// VidSrc (https://vidsrc.sh) embed link builder and catalog service.
///
/// Embed URLs:
///   Movie:  https://vidsrc.sh/embed/movie/{imdb-or-tmdb-id}
///   Series: https://vidsrc.sh/embed/tv/{id}/{season}/{episode}
///
/// Catalog sources (no API key needed):
///   Latest movies:  /movies/latest/page-{N}.json
///   Latest TV:      /tvshows/latest/page-{N}.json
///   Info:           /info/movie/{id}.json, /info/tv/{id}.json
class VidsrcService {
  VidsrcService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 12);
  static const String base = 'https://vidsrc.sh';

  static String movieEmbedUrl(String id) => '$base/embed/movie/$id';

  static String episodeEmbedUrl(
    String id, {
    int? season,
    int? episode,
  }) {
    final path = StringBuffer('$base/embed/tv/$id');
    if (season != null && season > 0) {
      path.write('/$season');
      if (episode != null && episode > 0) {
        path.write('/$episode');
      }
    }
    return path.toString();
  }

  static String embedUrlFor(
    MediaItem item, {
    int season = 1,
    int episode = 1,
  }) {
    final id = item.vidsrcId ?? item.tmdbId?.toString() ?? '';
    if (!item.isSeries) return movieEmbedUrl(id);
    return episodeEmbedUrl(id, season: season, episode: episode);
  }

  /// Fetches the latest movies and TV shows from vidsrc.sh.
  /// Top items are enriched with /info (poster, year, rating, seasons).
  Future<List<MediaItem>> fetchCatalog({
    int moviePages = 20,
    int tvPages = 20,
    int maxMovies = 250,
    int maxShows = 250,
    int maxInfoRequests = 50,
    int maxShowInfoRequests = 40,
  }) async {
    final movies = await _fetchLatest(
      '/movies/latest/page-',
      isSeries: false,
      pages: moviePages,
    );
    final shows = await _fetchLatest(
      '/tvshows/latest/page-',
      isSeries: true,
      pages: tvPages,
    );

    final movieList = movies.take(maxMovies).toList();
    final showList = shows.take(maxShows).toList();
    final combined = <MediaItem>[...movieList, ...showList];
    final enriched = [...combined];

    Future<void> enrichRange(
      int start,
      int count,
      int budget,
    ) async {
      if (budget <= 0 || count <= 0) return;
      final limit = count < budget ? count : budget;
      final indices = <int>[
        for (var i = start; i < start + limit; i++)
          if ((combined[i].vidsrcId ?? '').isNotEmpty) i,
      ];
      const batchSize = 8;
      for (var b = 0; b < indices.length; b += batchSize) {
        final end = (b + batchSize) < indices.length
            ? b + batchSize
            : indices.length;
        await Future.wait(
          List.generate(end - b, (k) async {
            final idx = indices[b + k];
            final result = await _fetchInfo(
              combined[idx],
              combined[idx].vidsrcId!,
            );
            if (result != null) enriched[idx] = result;
          }),
        );
      }
    }

    await enrichRange(0, movieList.length, maxInfoRequests);
    await enrichRange(
      movieList.length,
      showList.length,
      maxShowInfoRequests,
    );
    return enriched;
  }

  Future<List<MediaItem>> _fetchLatest(
    String pathPrefix, {
    required bool isSeries,
    required int pages,
  }) async {
    final items = <MediaItem>[];
    final seen = <String>{};
    var totalPages = pages;
    for (var page = 1; page <= totalPages; page++) {
      try {
        final uri = Uri.parse('$base$pathPrefix$page.json');
        final res = await _client.get(uri).timeout(_timeout);
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(res.body);
        if (decoded is! Map) continue;
        if (page == 1) {
          final reported = (decoded['pages'] as num?)?.toInt() ?? 0;
          if (reported > 0 && reported < totalPages) totalPages = reported;
        }
        final rawList = decoded['result'];
        if (rawList is! List) continue;
        if (rawList.isEmpty) break;
        for (final raw in rawList) {
          if (raw is! Map) continue;
          final item = _parseListEntry(
            Map<String, dynamic>.from(raw),
            isSeries: isSeries,
          );
          if (item == null) continue;
          if (seen.add(item.id)) items.add(item);
        }
      } catch (_) {
        // Ignore a failed page; other pages may still load.
      }
    }
    return items;
  }

  /// Fetches full show info (seasons and episodes) for one TV show.
  Future<MediaItem?> fetchShowInfo(MediaItem item) async {
    final id = item.vidsrcId;
    if (id == null || id.isEmpty) return null;
    return _fetchInfo(item, id);
  }

  MediaItem? _parseListEntry(
    Map<String, dynamic> map, {
    required bool isSeries,
  }) {
    final imdb = map['imdb_id']?.toString().trim();
    final tmdb = map['tmdb_id']?.toString().trim();
    final id = (imdb != null && imdb.startsWith('tt'))
        ? imdb
        : (tmdb != null && tmdb.isNotEmpty && tmdb != 'null' ? tmdb : null);
    if (id == null) return null;

    final rawTitle = (map['title'] ?? map['name'] ?? '').toString().trim();
    if (rawTitle.isEmpty) return null;

    final parsed = _splitTitleAndYear(rawTitle);
    final quality = (map['quality'] ?? '').toString().trim();
    final rating = _toDouble(map['imdb_rating']);

    return MediaItem(
      id: 'vidsrc_${isSeries ? 'tv' : 'mv'}_$id',
      tmdbId: int.tryParse(tmdb ?? ''),
      vidsrcId: id,
      title: parsed.title,
      overview: quality.isEmpty
          ? 'Streaming on VidSrc.'
          : 'Streaming on VidSrc · $quality quality.',
      type: isSeries ? MediaType.series : MediaType.movie,
      genres: const ['VidSrc'],
      year: parsed.year ?? DateTime.now().year,
      maturityRating: 'PG-13',
      durationMinutes: isSeries ? 45 : 105,
      rating: rating ?? 7.5,
      accentColorValue: 0xFF6F70B4,
      isKidsFriendly: false,
      sourceLabel: 'VidSrc',
    );
  }

  Future<MediaItem?> _fetchInfo(MediaItem item, String id) async {
    try {
      final path = item.isSeries ? '/info/tv/$id.json' : '/info/movie/$id.json';
      final res = await _client.get(Uri.parse('$base$path')).timeout(_timeout);
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);

      final rawInfoTitle = (map['title'] ?? map['show_title'] ?? '')
          .toString()
          .trim();
      final title = rawInfoTitle.isEmpty
          ? ''
          : _splitTitleAndYear(rawInfoTitle).title;
      final poster = map['poster']?.toString().trim();
      final year = (map['year'] as num?)?.toInt();
      final rating = _toDouble(map['imdb_rating']);
      final quality = (map['quality'] ?? '').toString().trim();

      final episodes = <Episode>[];
      if (item.isSeries && map['seasons'] is List) {
        final seasons = (map['seasons'] as List).whereType<Map>().toList()
          ..sort(
            (a, b) => ((a['season'] as num?)?.toInt() ?? 0).compareTo(
              (b['season'] as num?)?.toInt() ?? 0,
            ),
          );
        for (final seasonMap in seasons.take(30)) {
          final season = (seasonMap['season'] as num?)?.toInt() ?? 0;
          if (season <= 0) continue;
          final first = (seasonMap['first_episode'] as num?)?.toInt() ?? 1;
          final last =
              (seasonMap['last_episode'] as num?)?.toInt() ??
              (seasonMap['episodes'] as num?)?.toInt() ??
              first;
          final seasonQuality = (seasonMap['quality'] ?? '').toString().trim();
          for (
            var ep = first.clamp(1, 100);
            ep <= last && ep < first + 40;
            ep++
          ) {
            episodes.add(
              Episode(
                id: 'vidsrc_${item.vidsrcId}_s${season}e$ep',
                seasonNumber: season,
                episodeNumber: ep,
                title: 'Episode $ep',
                overview: seasonQuality.isEmpty
                    ? item.title
                    : '${item.title} · $seasonQuality',
                durationMinutes: 45,
                streamUrl: '',
              ),
            );
          }
        }
      }

      final overviewParts = <String>[
        if (quality.isNotEmpty) 'Quality: $quality',
        'Streams from VidSrc.',
      ];

      return item.copyWith(
        title: title.isEmpty ? item.title : title,
        year: year ?? item.year,
        rating: rating ?? item.rating,
        posterUrl: poster != null && poster.startsWith('http')
            ? poster
            : item.posterUrl,
        backdropUrl: poster != null && poster.startsWith('http')
            ? poster
            : item.backdropUrl,
        overview: overviewParts.join(' · '),
        episodes: episodes.isEmpty ? item.episodes : episodes,
        isKidsFriendly: false,
        sourceLabel: 'VidSrc',
      );
    } catch (_) {
      return null;
    }
  }

  static double? _toDouble(dynamic value) {
    if (value is num) {
      return double.parse(value.toDouble().toStringAsFixed(1));
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return double.parse(parsed.toStringAsFixed(1));
    }
    return null;
  }

  /// Splits "Title 2024", "Title (TV Series 2024– ) 2024" or
  /// "Title (2026) 2026" into a clean title + year.
  static ({String title, int? year}) _splitTitleAndYear(String raw) {
    var text = raw.trim();

    // Remove labels like "(TV Series 2026– )" anywhere in the title.
    text = text
        .replaceAll(
          RegExp(
            r'\s*\((?:TV\s+)?(?:Mini\s+)?Series[^)]*\)',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\s*\((?:TV\s+)?(?:Mini\s+)?Series.*$',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    int? year;
    final trailing = RegExp(
      r'[\s\(\[]*((?:19|20)\d{2})(?:\s*[–\-]\s*(?:(?:19|20)\d{2})?)?\s*[\)\]]?\s*$',
    ).firstMatch(text);
    if (trailing != null) {
      year = int.tryParse(trailing.group(1)!);
      text = text.substring(0, trailing.start).trim();
    } else {
      final matches = RegExp(r'(19|20)\d{2}').allMatches(text).toList();
      if (matches.isNotEmpty) {
        final last = matches.last;
        year = int.tryParse(last.group(0)!);
        text = text.substring(0, last.start).trim();
      }
    }

    // Remove a leftover parenthesized year, e.g. "Alice (2026)".
    text = text
        .replaceAll(RegExp(r'\s*\((?:19|20)\d{2}\)$'), '')
        .replaceAll(RegExp(r'[\s\(\)–\-:,\.]+$'), '')
        .trim();
    if (text.isEmpty) text = raw.trim();
    return (title: text, year: year);
  }
}
