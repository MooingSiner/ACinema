import 'dart:convert';
import 'package:acinema/main.dart';
import 'package:acinema/models/media_item.dart';
import 'package:acinema/models/server_config.dart';
import 'package:acinema/screens/detail_screen.dart';
import 'package:acinema/screens/vidsrc_player_screen.dart';
import 'package:acinema/services/tmdb_service.dart';
import 'package:acinema/services/vidsrc_service.dart';
import 'package:acinema/widgets/paginated_grid.dart';
import 'package:acinema/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

MockClient _vidsrcMock() {
  return MockClient((request) async {
    final path = request.url.path;
    if (path == '/movies/latest/page-1.json') {
      return http.Response(
        jsonEncode({
          'result': [
            {
              'imdb_id': 'tt1111111',
              'tmdb_id': '111',
              'title': 'Test Movie 2024',
              'embed_url': 'https://vidsrc.sh/embed/movie?imdb=tt1111111',
              'quality': '1080p',
            },
          ],
          'pages': 1,
        }),
        200,
      );
    }
    if (path == '/tvshows/latest/page-1.json') {
      return http.Response(
        jsonEncode({
          'result': [
            {
              'imdb_id': 'tt2222222',
              'tmdb_id': '222',
              'title': 'Test Show 2023',
              'embed_url': 'https://vidsrc.sh/embed/tv?imdb=tt2222222',
            },
          ],
          'pages': 1,
        }),
        200,
      );
    }
    if (path.startsWith('/movies/latest/') || path.startsWith('/tvshows/latest/')) {
      return http.Response(jsonEncode({'result': [], 'pages': 1}), 200);
    }
    if (path == '/info/movie/tt1111111.json') {
      return http.Response(
        jsonEncode({
          'status_code': 200,
          'type': 'movie',
          'imdb_id': 'tt1111111',
          'tmdb_id': '111',
          'title': 'Test Movie',
          'year': 2024,
          'quality': '1080p',
          'poster': 'https://image.tmdb.org/t/p/w500/test.jpg',
          'imdb_rating': 8.1,
        }),
        200,
      );
    }
    if (path == '/info/tv/tt2222222.json') {
      return http.Response(
        jsonEncode({
          'status_code': 200,
          'type': 'tv',
          'imdb_id': 'tt2222222',
          'tmdb_id': '222',
          'title': 'Test Show',
          'year': 2023,
          'quality': '1080p',
          'poster': 'https://image.tmdb.org/t/p/w500/show.jpg',
          'imdb_rating': 9.0,
          'seasons': [
            {
              'season': 1,
              'episodes': 2,
              'first_episode': 1,
              'last_episode': 2,
              'quality': '1080p',
            },
            {
              'season': 2,
              'episodes': 1,
              'first_episode': 1,
              'last_episode': 1,
              'quality': '720p',
            },
          ],
        }),
        200,
      );
    }
    return http.Response('Not found', 404);
  });
}

Future<AppState> _loadedState() async {
  final state = AppState(
    vidsrcService: VidsrcService(client: _vidsrcMock()),
    tmdbService: TmdbService(
      client: MockClient((_) async => http.Response('{}', 404)),
    ),
    autoLoadRemote: false,
  );
  await state.initialize();
  await state.refreshVidsrcCatalog();
  return state;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Profile selector opens Home and supports Kids filtering', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    await tester.pumpWidget(ACinemaApp(initialState: state));
    await tester.pumpAndSettle();

    expect(find.text("Who's Watching?"), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Kids'), findsOneWidget);

    await tester.tap(find.text('Kids'));
    await tester.pumpAndSettle();

    expect(find.text('Kids Mode · Switch'), findsOneWidget);
    // VidSrc titles are never shown to Kids profiles.
    expect(state.allCatalogItems, isEmpty);
  });

  test('Per-profile My List and Continue Watching progress', () async {
    final state = await _loadedState();
    await state.selectProfile('profile_family');

    const movieId = 'vidsrc_mv_tt1111111';
    expect(state.isInMyList(movieId), isFalse);
    await state.toggleMyList(movieId);
    expect(state.isInMyList(movieId), isTrue);
    expect(state.myListItems.map((e) => e.id), contains(movieId));

    await state.saveWatchProgress(
      mediaId: movieId,
      positionSeconds: 120,
      durationSeconds: 900,
    );
    expect(state.continueWatching.length, 1);
    expect(state.continueWatching.first.item.id, movieId);

    await state.selectProfile('profile_parents');
    expect(state.isInMyList(movieId), isFalse);
    expect(state.continueWatching, isEmpty);

    await state.selectProfile('profile_family');
    await state.saveWatchProgress(
      mediaId: movieId,
      positionSeconds: 880,
      durationSeconds: 900,
    );
    expect(state.continueWatching, isEmpty);
  });

  test('Series nextEpisodeAfter advances across seasons', () {
    const series = MediaItem(
      id: 's1',
      title: 'Test Show',
      overview: 'Overview',
      type: MediaType.series,
      genres: ['VidSrc'],
      year: 2025,
      maturityRating: 'PG-13',
      durationMinutes: 60,
      rating: 9.0,
      accentColorValue: 0xFF6F70B4,
      episodes: [
        Episode(
          id: 'e1',
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Ep 1',
          overview: '',
          durationMinutes: 20,
          streamUrl: '',
        ),
        Episode(
          id: 'e2',
          seasonNumber: 2,
          episodeNumber: 1,
          title: 'Ep 2',
          overview: '',
          durationMinutes: 20,
          streamUrl: '',
        ),
      ],
    );

    final next = series.nextEpisodeAfter(series.episodes.first);
    expect(next?.id, 'e2');
    expect(series.nextEpisodeAfter(series.episodes.last), isNull);
  });

  testWidgets('Dark mode is default and toggles to Light mode with persistence',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    expect(state.themeMode, ThemeMode.dark);
    expect(state.isDarkMode, isTrue);

    await tester.pumpWidget(ACinemaApp(initialState: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Switch to Light Mode'));
    await tester.pumpAndSettle();

    expect(state.themeMode, ThemeMode.light);
    expect(find.text('Switch to Dark Mode'), findsOneWidget);

    SharedPreferences.setMockInitialValues({
      'acinema_theme_mode_v1': 'light',
    });
    final reloaded = AppState(autoLoadRemote: false);
    await reloaded.initialize();
    expect(reloaded.themeMode, ThemeMode.light);

    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('Dark Mode'), findsOneWidget);
  });

  test('VidSrc service parses vidsrc.sh lists, info, episodes and embed URLs',
      () async {
    final service = VidsrcService(client: _vidsrcMock());
    final items = await service.fetchCatalog();

    expect(items.length, 2);
    final movie = items.firstWhere((e) => e.vidsrcId == 'tt1111111');
    expect(movie.title, 'Test Movie');
    expect(movie.year, 2024);
    expect(movie.rating, 8.1);
    expect(movie.posterUrl, 'https://image.tmdb.org/t/p/w500/test.jpg');
    expect(
      VidsrcService.embedUrlFor(movie),
      'https://vidsrc.sh/embed/movie/tt1111111',
    );

    final show = items.firstWhere((e) => e.vidsrcId == 'tt2222222');
    expect(show.title, 'Test Show');
    expect(show.isSeries, isTrue);
    expect(show.episodes.length, 3);
    expect(show.seasonNumbers, [1, 2]);
    expect(
      VidsrcService.embedUrlFor(show, season: 2, episode: 1),
      'https://vidsrc.sh/embed/tv/tt2222222/2/1',
    );
  });

  test('VidSrc switch off clears the catalog', () async {
    final state = await _loadedState();
    expect(state.allCatalogItems, isNotEmpty);

    await state.updateServerConfig(const ServerConfig(includeVidsrc: false));
    expect(state.vidsrcItems, isEmpty);
    expect(state.allCatalogItems, isEmpty);

    await state.updateServerConfig(const ServerConfig(includeVidsrc: true));
    expect(state.allCatalogItems, isNotEmpty);
  });

  testWidgets('VidSrc title shows a message when the switch is off', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    await state.selectProfile('profile_family');
    final movie = state.allCatalogItems.first;
    await state.updateServerConfig(const ServerConfig(includeVidsrc: false));

    await tester.pumpWidget(
      MaterialApp(home: DetailScreen(appState: state, item: movie)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Watch Now'));
    await tester.pumpAndSettle();

    expect(
      find.text('VidSrc is off. Turn it on in Settings to play this title.'),
      findsOneWidget,
    );
    expect(find.byType(VidsrcPlayerScreen), findsNothing);
  });

  testWidgets('Adding a new profile works without errors', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    await tester.pumpWidget(ACinemaApp(initialState: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Add Family Profile'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Grandma');
    await tester.tap(find.text('Create Profile'));
    await tester.pumpAndSettle();

    expect(state.profiles.any((p) => p.name == 'Grandma'), isTrue);
    expect(find.text('Grandma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paginated grid moves between pages', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    final items = List.generate(
      60,
      (i) => MediaItem(
        id: 'item_$i',
        title: 'Title $i',
        overview: 'Overview',
        type: MediaType.movie,
        genres: const ['Test'],
        year: 2025,
        maturityRating: 'PG',
        durationMinutes: 100,
        rating: 7.0,
        accentColorValue: 0xFF6F70B4,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaginatedGrid(items: items, appState: state, onSelect: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Page 1 of 3'), findsWidgets);
    await tester.tap(find.text('Next Page').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 of 3'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Previous Page').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 1 of 3'), findsWidgets);
  });

  testWidgets('Compact layout shows profile header and new nav order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    await state.selectProfile('profile_family');
    await tester.pumpWidget(ACinemaApp(initialState: state));
    await tester.pumpAndSettle();

    expect(find.text('Switch Person'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Movies'), findsOneWidget);
    expect(find.text('TV Shows'), findsOneWidget);
    expect(find.text('My List'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zero layout overflow on compact viewport in Light + Large Text',
      (tester) async {
    tester.view.physicalSize = const Size(960, 580);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _loadedState();
    await state.setThemeMode(ThemeMode.light);
    await state.setLargeTextMode(true);
    await state.selectProfile('profile_family');

    await tester.pumpWidget(ACinemaApp(initialState: state));
    await tester.pumpAndSettle();

    expect(find.text('Family Setup'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
  });
}
