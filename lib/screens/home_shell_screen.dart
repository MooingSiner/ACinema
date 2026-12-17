import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/filter_sort_bar.dart';
import '../widgets/media_artwork.dart';
import '../widgets/media_card.dart';
import '../widgets/paginated_grid.dart';
import '../widgets/tv_focusable.dart';
import 'detail_screen.dart';
import 'search_screen.dart';
import 'server_settings_screen.dart';
import 'vidsrc_player_screen.dart';

enum _NavTab { home, search, movies, series, myList, settings }

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  _NavTab _activeTab = _NavTab.home;

  void _openDetail(MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailScreen(appState: widget.appState, item: item),
      ),
    );
  }

  void _playDirectly(
    MediaItem item, {
    Episode? episode,
    int startSeconds = 0,
    int? seasonNumber,
    int? episodeNumber,
  }) {
    if (!item.isVidsrcPlayable) {
      _openDetail(item);
      return;
    }
    if (!widget.appState.serverConfig.includeVidsrc) {
      _showVidsrcOffMessage();
      return;
    }
    final targetEpisode =
        episode ??
        (item.isSeries && item.episodes.isNotEmpty ? item.episodes.first : null);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VidsrcPlayerScreen(
          appState: widget.appState,
          item: item,
          initialSeason:
              targetEpisode?.seasonNumber ?? seasonNumber ?? 1,
          initialEpisode:
              targetEpisode?.episodeNumber ?? episodeNumber ?? 1,
        ),
      ),
    );
  }

  void _showVidsrcOffMessage() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'VidSrc is off. Turn it on in Settings to play this title.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final width = MediaQuery.sizeOf(context).width;
    final isWideTv = width >= 720;
    final profile = widget.appState.activeProfile!;
    final isDark = widget.appState.isDarkMode;
    final isLargeText = widget.appState.largeTextMode;

    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<_NavTab>(_activeTab),
        child: _buildTabBody(),
      ),
    );

    if (!isWideTv) {
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 12,
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ACinemaBrandLogo(fontSize: 19),
          ),
          actions: [
            // Profile header: tap to switch person.
            TvFocusable(
              onPressed: () => widget.appState.clearActiveProfile(),
              borderRadius: BorderRadius.circular(20),
              focusScale: 1.04,
              focusBorderWidth: 2,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                decoration: BoxDecoration(
                  color: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ProfileAvatar(
                      profile: profile,
                      size: 28,
                      showKidsBadge: false,
                    ),
                    const SizedBox(width: 7),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 84),
                          child: Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          profile.isKids ? 'Kids · Switch' : 'Switch Person',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: profile.isKids
                                ? ACinemaColors.kidsAccent
                                : palette.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              icon: Icon(
                Icons.tune_rounded,
                color: _activeTab == _NavTab.settings
                    ? palette.primaryStrong
                    : palette.textSecondary,
              ),
              onPressed: () =>
                  setState(() => _activeTab = _NavTab.settings),
            ),
          ],
        ),
        body: body,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(top: BorderSide(color: palette.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                _BottomNavItem(
                  label: 'Home',
                  icon: Icons.home_rounded,
                  selected: _activeTab == _NavTab.home,
                  onPressed: () => setState(() => _activeTab = _NavTab.home),
                ),
                _BottomNavItem(
                  label: 'Search',
                  icon: Icons.search_rounded,
                  selected: _activeTab == _NavTab.search,
                  onPressed: () => setState(() => _activeTab = _NavTab.search),
                ),
                _BottomNavItem(
                  label: 'Movies',
                  icon: Icons.movie_rounded,
                  selected: _activeTab == _NavTab.movies,
                  onPressed: () => setState(() => _activeTab = _NavTab.movies),
                ),
                _BottomNavItem(
                  label: 'TV Shows',
                  icon: Icons.tv_rounded,
                  selected: _activeTab == _NavTab.series,
                  onPressed: () => setState(() => _activeTab = _NavTab.series),
                ),
                _BottomNavItem(
                  label: 'My List',
                  icon: Icons.bookmark_rounded,
                  selected: _activeTab == _NavTab.myList,
                  onPressed: () => setState(() => _activeTab = _NavTab.myList),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          // Scroll-safe TV Left Navigation Rail (never overflows at any height or text scale)
          Container(
            width: 248,
            decoration: BoxDecoration(
              color: palette.railBackground,
              border: Border(
                right: BorderSide(color: palette.border, width: 1),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 14,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 32).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: ACinemaBrandLogo(fontSize: 21),
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Switch Profile Tile
                            TvFocusable(
                              onPressed: () =>
                                  widget.appState.clearActiveProfile(),
                              borderRadius: BorderRadius.circular(14),
                              focusScale: 1.03,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: palette.border),
                                ),
                                child: Row(
                                  children: [
                                    ProfileAvatar(
                                      profile: profile,
                                      size: 38,
                                      showKidsBadge: false,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            profile.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14.5,
                                              color: palette.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            profile.isKids
                                                ? 'Kids Mode · Switch'
                                                : 'Switch Person',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: profile.isKids
                                                  ? ACinemaColors.kidsAccent
                                                  : palette.textSecondary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _RailItem(
                              label: 'Home',
                              icon: Icons.home_rounded,
                              selected: _activeTab == _NavTab.home,
                              onPressed: () =>
                                  setState(() => _activeTab = _NavTab.home),
                            ),
                            _RailItem(
                              label: 'Search',
                              icon: Icons.search_rounded,
                              selected: _activeTab == _NavTab.search,
                              onPressed: () =>
                                  setState(() => _activeTab = _NavTab.search),
                            ),
                            _RailItem(
                              label: 'Movies',
                              icon: Icons.movie_creation_rounded,
                              selected: _activeTab == _NavTab.movies,
                              onPressed: () =>
                                  setState(() => _activeTab = _NavTab.movies),
                            ),
                            _RailItem(
                              label: 'TV Shows',
                              icon: Icons.live_tv_rounded,
                              selected: _activeTab == _NavTab.series,
                              onPressed: () =>
                                  setState(() => _activeTab = _NavTab.series),
                            ),
                            _RailItem(
                              label: 'My List',
                              icon: Icons.bookmark_rounded,
                              selected: _activeTab == _NavTab.myList,
                              onPressed: () =>
                                  setState(() => _activeTab = _NavTab.myList),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 12),
                            Divider(color: palette.border, height: 1),
                            const SizedBox(height: 10),
                            _RailItem(
                              label: isLargeText
                                  ? 'Text: Large'
                                  : 'Text: Normal',
                              icon: Icons.text_fields_rounded,
                              selected: isLargeText,
                              onPressed: () =>
                                  widget.appState.toggleLargeTextMode(),
                            ),
                            _RailItem(
                              label: isDark ? 'Light Mode' : 'Dark Mode',
                              icon: isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              selected: false,
                              onPressed: () =>
                                  widget.appState.toggleThemeMode(),
                            ),
                            _RailItem(
                              label: 'Family Setup',
                              icon: Icons.tune_rounded,
                              selected: _activeTab == _NavTab.settings,
                              onPressed: () => setState(
                                () => _activeTab = _NavTab.settings,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_activeTab) {
      case _NavTab.home:
        return _buildHomeFeed();
      case _NavTab.search:
        return SearchView(
          appState: widget.appState,
          onSelectMedia: _openDetail,
        );
      case _NavTab.myList:
        return _CatalogGridSection(
          title: 'My List',
          emptyMessage:
              'Press "Save to My List" on any movie or show and it will appear here for ${widget.appState.activeProfile?.name ?? 'you'}.',
          items: widget.appState.myListItems,
          appState: widget.appState,
          onSelect: _openDetail,
        );
      case _NavTab.movies:
        return _CatalogGridSection(
          title: 'Movies',
          emptyMessage: 'No movies available yet.',
          items: widget.appState.movies,
          appState: widget.appState,
          onSelect: _openDetail,
        );
      case _NavTab.series:
        return _CatalogGridSection(
          title: 'TV Shows',
          emptyMessage: 'No TV shows available yet.',
          items: widget.appState.series,
          appState: widget.appState,
          onSelect: _openDetail,
        );
      case _NavTab.settings:
        return ServerSettingsView(appState: widget.appState);
    }
  }

  Widget _buildHomeFeed() {
    final palette = context.acinemaColors;
    final profile = widget.appState.activeProfile!;
    final allItems = widget.appState.allCatalogItems;

    if (allItems.isEmpty) {
      if (widget.appState.isLoadingVidsrc && !profile.isKids) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 18),
                Text(
                  widget.appState.serverStatus,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textSecondary, fontSize: 15),
                ),
              ],
            ),
          ),
        );
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                profile.isKids
                    ? Icons.family_restroom_rounded
                    : Icons.cloud_off_rounded,
                size: 54,
                color: palette.textMuted,
              ),
              const SizedBox(height: 14),
              Text(
                profile.isKids
                    ? 'No family titles yet'
                    : 'Could not load movies and TV shows',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                profile.isKids
                    ? 'Switch to another profile to see more titles.'
                    : widget.appState.serverStatus,
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textSecondary, fontSize: 14.5),
              ),
              if (!profile.isKids) ...[
                const SizedBox(height: 18),
                TvActionButton(
                  label: 'Try Again',
                  icon: Icons.refresh_rounded,
                  isPrimary: true,
                  autofocus: true,
                  onPressed: () => widget.appState.refreshVidsrcCatalog(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final featuredList = widget.appState.featuredItems;
    final hero = featuredList.isEmpty ? null : featuredList.first;
    final continueWatching = widget.appState.continueWatching;
    final watchHistory = widget.appState.watchHistory;
    final movies = widget.appState.movies;
    final series = widget.appState.series;
    final topPicks = widget.appState.topPicksForProfile;
    final because = widget.appState.becauseYouWatched;

    List<MediaItem> withAnyGenre(Set<String> genres) {
      final list = allItems
          .where((i) => i.genres.any(genres.contains))
          .toList()
        ..sort((a, b) => b.rating.compareTo(a.rating));
      return list.take(18).toList();
    }

    // Trending Now: top rated movies and shows mixed together.
    final moviesByRating = [...movies]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final seriesByRating = [...series]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final mixedTrending = <MediaItem>[];
    for (var i = 0; i < moviesByRating.length || i < seriesByRating.length; i++) {
      if (i < moviesByRating.length) mixedTrending.add(moviesByRating[i]);
      if (i < seriesByRating.length) mixedTrending.add(seriesByRating[i]);
      if (mixedTrending.length >= 36) break;
    }
    final trendingRow = mixedTrending.take(18).toList();

    // Recently Added: newest movies and shows mixed together.
    final mixedRecent = <MediaItem>[];
    for (var i = 0; i < movies.length || i < series.length; i++) {
      if (i < movies.length) mixedRecent.add(movies[i]);
      if (i < series.length) mixedRecent.add(series[i]);
      if (mixedRecent.length >= 36) break;
    }
    final recentRow = mixedRecent.take(18).toList();

    final topRatedRow = ([...allItems]
          ..sort((a, b) => b.rating.compareTo(a.rating)))
        .where((i) => i.rating > 0)
        .take(18)
        .toList();

    final actionRow = withAnyGenre({
      'Action',
      'Adventure',
      'Action & Adventure',
      'Sci-Fi & Fantasy',
      'War',
      'Western',
    });
    final familyRow = withAnyGenre({'Family', 'Animation', 'Kids'});
    final comedySciFiRow = withAnyGenre({'Comedy', 'Sci-Fi'});

    final rowSlivers = <Widget>[];
    void addRow(Widget row) {
      if (rowSlivers.length >= 8) return;
      rowSlivers.add(SliverToBoxAdapter(child: row));
    }

    // Continue Watching first: only when the profile has unfinished titles.
    if (continueWatching.isNotEmpty) {
      addRow(
        _SectionContainer(
          title: 'Continue Watching for ${profile.name}',
          child: SizedBox(
            height: 204,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              scrollDirection: Axis.horizontal,
              itemCount: continueWatching.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (context, index) {
                final entry = continueWatching[index];
                return ContinueWatchingCard(
                  item: entry.item,
                  progress: entry.progress,
                  episode: entry.episode,
                  onPressed: () => _playDirectly(
                    entry.item,
                    episode: entry.episode,
                    startSeconds: entry.progress.positionSeconds,
                  ),
                );
              },
            ),
          ),
        ),
      );
    }

    // Watch History: last watched titles and episodes, kept after restart.
    if (watchHistory.isNotEmpty) {
      addRow(
        _SectionContainer(
          title: 'Watch History',
          child: SizedBox(
            height: 204,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              scrollDirection: Axis.horizontal,
              itemCount: watchHistory.length > 18 ? 18 : watchHistory.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (context, index) {
                final entry = watchHistory[index];
                final season = entry.entry.seasonNumber;
                final episodeNumber = entry.entry.episodeNumber;
                final subtitle = entry.episode != null
                    ? '${entry.episode!.code} · ${entry.episode!.title}'
                    : (season != null && episodeNumber != null
                          ? 'S${season.toString().padLeft(2, '0')}E${episodeNumber.toString().padLeft(2, '0')}'
                          : (entry.item.isSeries ? 'TV Series' : 'Movie'));
                return HistoryCard(
                  item: entry.item,
                  subtitle: subtitle,
                  onPressed: () => _playDirectly(
                    entry.item,
                    episode: entry.episode,
                    seasonNumber: season,
                    episodeNumber: episodeNumber,
                  ),
                );
              },
            ),
          ),
        ),
      );
    }

    if (topPicks.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Top Picks for ${profile.name}',
          items: topPicks,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (because != null) {
      addRow(
        _PosterRow(
          title: 'Because You Watched ${because.seed.title}',
          items: because.items,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (trendingRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Trending Now',
          items: trendingRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (recentRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Recently Added',
          items: recentRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (actionRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Action & Adventure',
          items: actionRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (familyRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Family & Animation',
          items: familyRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (topRatedRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Critically Acclaimed · Top Rated',
          items: topRatedRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    if (comedySciFiRow.isNotEmpty) {
      addRow(
        _PosterRow(
          title: 'Comedy & Sci-Fi',
          items: comedySciFiRow,
          appState: widget.appState,
          onSelect: _openDetail,
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        if (hero != null)
          SliverToBoxAdapter(
            child: _HeroBillboard(
              item: hero,
              inMyList: widget.appState.isInMyList(hero.id),
              progress: widget.appState.progressFor(hero.id),
              onPlay: () {
                final progress = widget.appState.progressFor(hero.id);
                _playDirectly(
                  hero,
                  episode: hero.findEpisode(progress?.episodeId),
                  startSeconds: progress?.isInProgress == true
                      ? progress!.positionSeconds
                      : 0,
                );
              },
              onMoreInfo: () => _openDetail(hero),
              onToggleMyList: () => widget.appState.toggleMyList(hero.id),
            ),
          ),
        ...rowSlivers,
        const SliverToBoxAdapter(child: SizedBox(height: 44)),
      ],
    );
  }

}

/// Paginated poster grid with genre filter chips and sort options.
class _CatalogGridSection extends StatefulWidget {
  const _CatalogGridSection({
    required this.title,
    required this.emptyMessage,
    required this.items,
    required this.appState,
    required this.onSelect,
  });

  final String title;
  final String emptyMessage;
  final List<MediaItem> items;
  final AppState appState;
  final ValueChanged<MediaItem> onSelect;

  @override
  State<_CatalogGridSection> createState() => _CatalogGridSectionState();
}

class _CatalogGridSectionState extends State<_CatalogGridSection> {
  String _selectedFilter = 'All';
  MediaSort _sort = MediaSort.newest;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final items = widget.items;
    final filters = ['All', ...availableGenres(items)];
    if (!filters.contains(_selectedFilter)) {
      _selectedFilter = 'All';
    }
    final visible = filterAndSortMedia(
      items,
      filter: _selectedFilter,
      sort: _sort,
    );

    final narrow = MediaQuery.sizeOf(context).width < 600;
    final hPad = narrow ? 16.0 : 24.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, narrow ? 14 : 24, hPad, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontSize: narrow ? 24 : 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: narrow ? 10 : 14),
          if (items.isEmpty)
            Expanded(
              child: widget.appState.isLoadingVidsrc && widget.title != 'My List'
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 18),
                          Text(
                            'Loading movies and shows...',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Center(
                      child: Text(
                        widget.emptyMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 16.5,
                        ),
                      ),
                    ),
            )
          else ...[
            FilterSortBar(
              filters: filters,
              selectedFilter: _selectedFilter,
              onFilterChanged: (value) =>
                  setState(() => _selectedFilter = value),
              sort: _sort,
              onSortChanged: (value) => setState(() => _sort = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        'No titles match this filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 16.5,
                        ),
                      ),
                    )
                  : PaginatedGrid(
                      key: ValueKey(
                        '${widget.title}|$_selectedFilter|${_sort.name}|${visible.length}',
                      ),
                      items: visible,
                      appState: widget.appState,
                      onSelect: widget.onSelect,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return Expanded(
      child: TvFocusable(
        onPressed: onPressed,
        borderRadius: BorderRadius.circular(12),
        focusScale: 1.04,
        focusBorderWidth: 2,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: selected
                ? palette.primary.withValues(alpha: palette.isDark ? 0.3 : 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? palette.primaryStrong : palette.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? palette.textPrimary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: TvFocusable(
        onPressed: onPressed,
        borderRadius: BorderRadius.circular(11),
        focusScale: 1.02,
        focusBorderWidth: 2.5,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? palette.primary.withValues(alpha: palette.isDark ? 0.28 : 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? palette.primaryStrong : palette.textSecondary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? palette.textPrimary
                        : palette.textSecondary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Framed rounded cinema hero card that looks cohesive in BOTH Dark and Light Mode
/// and keeps the rows below visible above the fold.
class _HeroBillboard extends StatelessWidget {
  const _HeroBillboard({
    required this.item,
    required this.inMyList,
    required this.progress,
    required this.onPlay,
    required this.onMoreInfo,
    required this.onToggleMyList,
  });

  final MediaItem item;
  final bool inMyList;
  final dynamic progress;
  final VoidCallback onPlay;
  final VoidCallback onMoreInfo;
  final VoidCallback onToggleMyList;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final isInProgress = progress != null && progress.isInProgress == true;
    final compact = MediaQuery.sizeOf(context).width < 620;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 12 : 18,
        compact ? 16 : 24,
        4,
      ),
      child: Container(
        height: compact ? 420 : 332,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: palette.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : palette.border,
          ),
          boxShadow: [
            BoxShadow(
              color: palette.isDark
                  ? Colors.black.withValues(alpha: 0.45)
                  : palette.primary.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MediaArtwork(
                title: item.title,
                accentColorValue: item.accentColorValue,
                imageUrl: item.backdropUrl ?? item.posterUrl,
                showTitleFallback: false,
              ),
              // Rich periwinkle-midnight cinema scrim (harmonized with logo)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.55, 1.0],
                    colors: [
                      Color(0x40141526),
                      Color(0x88141526),
                      Color(0xEB101120),
                    ],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: [0.0, 0.65, 1.0],
                    colors: [
                      Color(0xEE121324),
                      Color(0x88121324),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: compact ? 18 : 28,
                right: compact ? 18 : 28,
                bottom: compact ? 16 : 24,
                top: compact ? 16 : 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'FEATURED PICK',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            heroMetaLine(item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFE0E1F4),
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 25 : 36,
                        fontWeight: FontWeight.w900,
                        height: 1.06,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Text(
                        item.overview,
                        maxLines: compact ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFFDADBF0),
                          fontSize: compact ? 13.5 : 15,
                          height: 1.38,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        TvActionButton(
                          label: isInProgress ? 'Continue' : 'Play',
                          icon: Icons.play_arrow_rounded,
                          isPrimary: true,
                          onDarkBackdrop: true,
                          compact: true,
                          autofocus: true,
                          onPressed: onPlay,
                        ),
                        TvActionButton(
                          label: inMyList ? 'Saved' : '+ My List',
                          icon: inMyList
                              ? Icons.check_rounded
                              : Icons.bookmark_add_outlined,
                          onDarkBackdrop: true,
                          compact: true,
                          onPressed: onToggleMyList,
                        ),
                        TvActionButton(
                          label: 'Details',
                          icon: Icons.info_outline_rounded,
                          onDarkBackdrop: true,
                          compact: true,
                          onPressed: onMoreInfo,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Year, maturity rating, runtime or seasons, and up to 2 genre tags.
String heroMetaLine(MediaItem item) {
  const ignored = {'VidSrc', 'TMDB', 'Featured'};
  final genres = item.genres
      .where((g) => !ignored.contains(g))
      .take(2)
      .toList();
  final parts = <String>[
    '${item.year}',
    item.maturityRating,
    item.durationLabel,
    if (genres.isNotEmpty) genres.join(' / '),
  ];
  return parts.join('  ·  ');
}

class _SectionContainer extends StatelessWidget {
  const _SectionContainer({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _PosterRow extends StatelessWidget {
  const _PosterRow({
    required this.title,
    required this.items,
    required this.appState,
    required this.onSelect,
  });

  final String title;
  final List<MediaItem> items;
  final AppState appState;
  final ValueChanged<MediaItem> onSelect;

  @override
  Widget build(BuildContext context) {
    return _SectionContainer(
      title: title,
      child: SizedBox(
        height: 304,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 16),
          itemBuilder: (context, index) {
            final item = items[index];
            return PosterCard(
              item: item,
              progress: appState.progressFor(item.id),
              onPressed: () => onSelect(item),
            );
          },
        ),
      ),
    );
  }
}
