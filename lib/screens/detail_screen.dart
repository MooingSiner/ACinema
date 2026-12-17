import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/media_artwork.dart';
import '../widgets/media_card.dart';
import '../widgets/tv_focusable.dart';
import 'vidsrc_player_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.appState,
    required this.item,
  });

  final AppState appState;
  final MediaItem item;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late int _selectedSeason;
  late MediaItem _item;
  bool _loadingEpisodes = false;
  List<MediaItem>? _recommendations;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    final seasons = _item.seasonNumbers;
    final progress = widget.appState.progressFor(_item.id);
    final resumeEp = _item.findEpisode(progress?.episodeId);
    _selectedSeason =
        resumeEp?.seasonNumber ?? (seasons.isNotEmpty ? seasons.first : 1);
    if (_item.isSeries && _item.episodes.isEmpty) {
      _loadingEpisodes = true;
      _loadEpisodes();
    }
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    final items = await widget.appState.recommendationsFor(_item);
    if (!mounted) return;
    setState(() => _recommendations = items);
  }

  Future<void> _loadEpisodes() async {
    final updated = await widget.appState.withSeriesEpisodes(_item);
    if (!mounted) return;
    setState(() {
      _loadingEpisodes = false;
      if (updated.episodes.isNotEmpty) {
        _item = updated;
        final seasons = updated.seasonNumbers;
        final progress = widget.appState.progressFor(updated.id);
        final resumeEp = updated.findEpisode(progress?.episodeId);
        if (resumeEp != null) {
          _selectedSeason = resumeEp.seasonNumber;
        } else if (seasons.contains(_selectedSeason) == false &&
            seasons.isNotEmpty) {
          _selectedSeason = seasons.first;
        }
      }
    });
  }

  void _openPlayer({Episode? episode, bool startFromBeginning = false}) {
    final progress = widget.appState.progressFor(_item.id);
    Episode? targetEpisode = episode;
    if (_item.isSeries && targetEpisode == null) {
      final history = widget.appState.historyFor(_item.id);
      Episode? historyEpisode = _item.findEpisode(history?.episodeId);
      if (historyEpisode == null &&
          history?.seasonNumber != null &&
          history?.episodeNumber != null) {
        for (final candidate in _item.episodesForSeason(
          history!.seasonNumber!,
        )) {
          if (candidate.episodeNumber == history.episodeNumber) {
            historyEpisode = candidate;
            break;
          }
        }
      }
      targetEpisode =
          _item.findEpisode(progress?.episodeId) ??
          historyEpisode ??
          (_item.episodes.isNotEmpty ? _item.episodes.first : null);
    }

    if (!_item.isVidsrcPlayable) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('No stream available for this title.')),
      );
      return;
    }
    if (!widget.appState.serverConfig.includeVidsrc) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'VidSrc is off. Turn it on in Settings to play this title.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VidsrcPlayerScreen(
          appState: widget.appState,
          item: _item,
          initialSeason: targetEpisode?.seasonNumber ?? 1,
          initialEpisode: targetEpisode?.episodeNumber ?? 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;

    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final item = _item;
        final inMyList = widget.appState.isInMyList(item.id);
        final progress = widget.appState.progressFor(item.id);
        final resumeEpisode = item.findEpisode(progress?.episodeId);
        final canResume = progress != null && progress.isInProgress;

        final related = _recommendations;

        final playLabel = canResume
            ? (resumeEpisode != null
                ? 'Resume ${resumeEpisode.code}'
                : 'Continue (${progress.remainingLabel})')
            : (item.isSeries ? 'Watch Episode 1' : 'Watch Now');

        return Scaffold(
          backgroundColor: palette.background,
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 410,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MediaArtwork(
                        title: item.title,
                        accentColorValue: item.accentColorValue,
                        imageUrl: item.backdropUrl ?? item.posterUrl,
                        showTitleFallback: false,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.45, 0.9, 1.0],
                            colors: [
                              const Color(0x990B0B12),
                              const Color(0x660B0B12),
                              const Color(0xCC0B0B12),
                              palette.background,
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
                              Color(0xEA0B0B14),
                              Color(0x700B0B14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 24,
                        left: 24,
                        child: SafeArea(
                          child: TvActionButton(
                            label: 'Go Back',
                            icon: Icons.arrow_back_rounded,
                            onDarkBackdrop: true,
                            compact: true,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 32,
                        right: 32,
                        bottom: 24,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 740),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  _MetaPill(
                                    item.sourceLabel.toUpperCase(),
                                    color: palette.primary,
                                    textColor: Colors.white,
                                  ),
                                  const SizedBox(width: 8),
                                  const _MetaPill(
                                    '',
                                    overrideLabel: null,
                                  ).copyWithLabel(
                                    item.maturityRating,
                                    color: Color(0x44FFFFFF),
                                    textColor: Colors.white,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${item.year}  ·  ${item.durationLabel}  ·  ★ ${item.rating.toStringAsFixed(1)}',
                                    style: const TextStyle(
                                      color: Color(0xFFD6D7EA),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 1.06,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              if (item.tagline != null &&
                                  item.tagline!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  item.tagline!,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 15,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Text(
                                item.overview,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFD2D3E6),
                                  fontSize: 15,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  TvActionButton(
                                    label: playLabel,
                                    icon: Icons.play_arrow_rounded,
                                    isPrimary: true,
                                    onDarkBackdrop: true,
                                    autofocus: true,
                                    onPressed: () => _openPlayer(),
                                  ),
                                  if (canResume)
                                    TvActionButton(
                                      label: 'Start Over',
                                      icon: Icons.replay_rounded,
                                      onDarkBackdrop: true,
                                      onPressed: () => _openPlayer(
                                        episode: resumeEpisode,
                                        startFromBeginning: true,
                                      ),
                                    ),
                                  TvActionButton(
                                    label: inMyList ? 'Saved' : 'Save to My List',
                                    icon: inMyList
                                        ? Icons.check_rounded
                                        : Icons.bookmark_add_outlined,
                                    onDarkBackdrop: true,
                                    onPressed: () =>
                                        widget.appState.toggleMyList(item.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Genre tags
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 8, 32, 20),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: item.genres
                        .where((g) => g != 'Featured')
                        .map((g) => _MetaPill(g))
                        .toList(),
                  ),
                ),
              ),

              if (item.isSeries &&
                  item.episodes.isEmpty &&
                  _loadingEpisodes)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 4, 32, 20),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Loading seasons and episodes...',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Episodes section for Series
              if (item.isSeries && item.episodes.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 4, 32, 14),
                    child: Row(
                      children: [
                        const Text(
                          'Episodes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 20),
                        for (final season in item.seasonNumbers) ...[
                          TvFocusable(
                            onPressed: () =>
                                setState(() => _selectedSeason = season),
                            borderRadius: BorderRadius.circular(20),
                            focusScale: 1.05,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedSeason == season
                                    ? palette.primary
                                    : palette.surfaceElevated,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Season $season',
                                style: TextStyle(
                                  color: _selectedSeason == season
                                      ? Colors.white
                                      : palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  sliver: SliverList.separated(
                    itemCount: item.episodesForSeason(_selectedSeason).length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final ep = item.episodesForSeason(_selectedSeason)[index];
                      final isCurrentResume =
                          canResume && progress.episodeId == ep.id;
                      return TvFocusable(
                        onPressed: () => _openPlayer(episode: ep),
                        borderRadius: BorderRadius.circular(12),
                        focusScale: 1.02,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: palette.border),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 170,
                                height: 96,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      MediaArtwork(
                                        title: ep.title,
                                        accentColorValue: item.accentColorValue,
                                        imageUrl:
                                            ep.thumbnailUrl ?? item.backdropUrl,
                                        showTitleFallback: false,
                                      ),
                                      Center(
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          ep.code,
                                          style: TextStyle(
                                            color: palette.primaryStrong,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            ep.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${ep.durationMinutes}m',
                                          style: TextStyle(
                                            color: palette.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      ep.overview,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: palette.textSecondary,
                                        fontSize: 13.5,
                                        height: 1.35,
                                      ),
                                    ),
                                    if (isCurrentResume) ...[
                                      const SizedBox(height: 8),
                                      LinearProgressIndicator(
                                        value: progress.fraction,
                                        minHeight: 4,
                                        backgroundColor: palette.border,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          palette.primary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],

              // More Like This
              if (related == null || related.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(32, 4, 32, 14),
                        child: Text(
                          'More Like This',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (related == null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Loading recommendations...',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          height: 312,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            scrollDirection: Axis.horizontal,
                            itemCount: related.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 16),
                            itemBuilder: (context, index) {
                              final other = related[index];
                              return PosterCard(
                                item: other,
                                progress: widget.appState.progressFor(other.id),
                                onPressed: () {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute<void>(
                                      builder: (_) => DetailScreen(
                                        appState: widget.appState,
                                        item: other,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill(
    this.label, {
    this.color,
    this.textColor,
    this.overrideLabel,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final String? overrideLabel;

  _MetaPill copyWithLabel(
    String nextLabel, {
    Color? color,
    Color? textColor,
  }) {
    return _MetaPill(
      nextLabel,
      color: color ?? this.color,
      textColor: textColor ?? this.textColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? palette.badgeBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        overrideLabel ?? label,
        style: TextStyle(
          color: textColor ?? palette.badgeText,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
