import 'dart:async';

import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/filter_sort_bar.dart';
import '../widgets/paginated_grid.dart';

class SearchView extends StatefulWidget {
  const SearchView({
    super.key,
    required this.appState,
    required this.onSelectMedia,
  });

  final AppState appState;
  final ValueChanged<MediaItem> onSelectMedia;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final TextEditingController _controller = TextEditingController();
  String _selectedFilter = 'All';
  MediaSort _sort = MediaSort.newest;
  List<MediaItem> _onlineResults = const [];
  Timer? _debounce;
  int _searchSeq = 0;
  bool _isSearching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final q = value.trim();
    _debounce?.cancel();
    if (q.isEmpty) {
      _searchSeq++;
      setState(() {
        _onlineResults = const [];
        _isSearching = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _runOnlineSearch(q);
    });
  }

  Future<void> _runOnlineSearch(String q) async {
    final seq = ++_searchSeq;
    final results = await widget.appState.searchOnline(q);
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _onlineResults = results;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final genres = widget.appState.genreRows.keys
        .where((g) => !ignoredFilterLabels.contains(g))
        .toList()
      ..sort();
    final filters = ['All', 'Movies', 'Series', ...genres];
    if (!filters.contains(_selectedFilter)) {
      _selectedFilter = 'All';
    }

    var results = widget.appState.search(_controller.text);
    if (_onlineResults.isNotEmpty) {
      final localTmdb = <String>{
        for (final r in results)
          if (r.tmdbId != null) '${r.isSeries ? 'tv' : 'mv'}_${r.tmdbId}',
      };
      final extra = _onlineResults.where((o) {
        final key = '${o.isSeries ? 'tv' : 'mv'}_${o.tmdbId}';
        return !localTmdb.contains(key);
      });
      results = [...results, ...extra];
    }
    results = filterAndSortMedia(
      results,
      filter: _selectedFilter,
      sort: _sort,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        narrow ? 16 : 28,
        narrow ? 14 : 24,
        narrow ? 16 : 28,
        narrow ? 8 : 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find Movies & Shows',
            style: TextStyle(
              fontSize: narrow ? 24 : 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: narrow ? 10 : 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: _onQueryChanged,
                  decoration: InputDecoration(
                    hintText: 'Search movies, shows, or people...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _controller.clear();
                              _debounce?.cancel();
                              _searchSeq++;
                              setState(() {
                                _onlineResults = const [];
                                _isSearching = false;
                              });
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: narrow ? 10 : 14),
          FilterSortBar(
            filters: filters,
            selectedFilter: _selectedFilter,
            onFilterChanged: (value) => setState(() => _selectedFilter = value),
            sort: _sort,
            onSortChanged: (value) => setState(() => _sort = value),
          ),
          SizedBox(height: narrow ? 8 : 12),
          Expanded(
            child: results.isEmpty
                ? (_isSearching
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 16),
                            Text(
                              'Searching...',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )
                    : (widget.appState.isLoadingVidsrc &&
                          _controller.text.trim().isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.movie_filter_outlined,
                                size: 56,
                                color: palette.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No matches. Try another name.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        )))
                : PaginatedGrid(
                    key: ValueKey(
                      'search|${_controller.text}|$_selectedFilter|${_sort.name}|${results.length}',
                    ),
                    items: results,
                    appState: widget.appState,
                    onSelect: widget.onSelectMedia,
                  ),
          ),
        ],
      ),
    );
  }
}
