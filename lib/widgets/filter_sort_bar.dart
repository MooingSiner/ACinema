import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../theme/acinema_theme.dart';
import 'tv_focusable.dart';

enum MediaSort { newest, topRated, titleAZ }

extension MediaSortLabel on MediaSort {
  String get label => switch (this) {
    MediaSort.newest => 'Newest',
    MediaSort.topRated => 'Top Rated',
    MediaSort.titleAZ => 'A to Z',
  };
}

/// Labels that are not real genres and must not show as filters.
const Set<String> ignoredFilterLabels = {
  'VidSrc',
  'TMDB',
  'Featured',
  'Recommended',
};

/// Genre names found in the given items, sorted alphabetically.
List<String> availableGenres(List<MediaItem> items) {
  final genres = <String>{};
  for (final item in items) {
    for (final genre in item.genres) {
      if (ignoredFilterLabels.contains(genre)) continue;
      genres.add(genre);
    }
  }
  final list = genres.toList()..sort();
  return list;
}

/// Applies one filter ('All', 'Movies', 'Series' or a genre name) and a sort.
List<MediaItem> filterAndSortMedia(
  List<MediaItem> items, {
  String filter = 'All',
  MediaSort sort = MediaSort.newest,
}) {
  Iterable<MediaItem> result = items;
  if (filter == 'Movies') {
    result = result.where((e) => e.type == MediaType.movie);
  } else if (filter == 'Series') {
    result = result.where((e) => e.type == MediaType.series);
  } else if (filter != 'All') {
    result = result.where((e) => e.genres.contains(filter));
  }
  final list = result.toList();
  switch (sort) {
    case MediaSort.newest:
      list.sort((a, b) {
        final year = b.year.compareTo(a.year);
        return year != 0 ? year : b.rating.compareTo(a.rating);
      });
    case MediaSort.topRated:
      list.sort((a, b) {
        final rating = b.rating.compareTo(a.rating);
        return rating != 0 ? rating : b.year.compareTo(a.year);
      });
    case MediaSort.titleAZ:
      list.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
  }
  return list;
}

/// Horizontal filter chips (type or genre) plus sort chips.
class FilterSortBar extends StatelessWidget {
  const FilterSortBar({
    super.key,
    required this.filters,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.sort,
    required this.onSortChanged,
  });

  final List<String> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final MediaSort sort;
  final ValueChanged<MediaSort> onSortChanged;

  Widget _chip(
    BuildContext context, {
    required String label,
    required bool active,
    required VoidCallback onPressed,
  }) {
    final palette = context.acinemaColors;
    return TvFocusable(
      onPressed: onPressed,
      borderRadius: BorderRadius.circular(22),
      focusScale: 1.04,
              child: AnimatedContainer(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: active ? palette.primary : palette.surfaceElevated,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : palette.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = filters[index];
              return _chip(
                context,
                label: filter,
                active: filter == selectedFilter,
                onPressed: () => onFilterChanged(filter),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              'Sort',
              style: TextStyle(
                color: palette.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: MediaSort.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final option = MediaSort.values[index];
                    return _chip(
                      context,
                      label: option.label,
                      active: option == sort,
                      onPressed: () => onSortChanged(option),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
