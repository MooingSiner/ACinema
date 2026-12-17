import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import 'media_card.dart';
import 'tv_focusable.dart';

/// Grid of poster cards with Previous Page / Next Page controls at the top
/// and bottom, so users do not need to scroll a long list.
class PaginatedGrid extends StatefulWidget {
  const PaginatedGrid({
    super.key,
    required this.items,
    required this.appState,
    required this.onSelect,
    this.pageSize = 24,
  });

  final List<MediaItem> items;
  final AppState appState;
  final ValueChanged<MediaItem> onSelect;
  final int pageSize;

  @override
  State<PaginatedGrid> createState() => _PaginatedGridState();
}

class _PaginatedGridState extends State<PaginatedGrid> {
  int _page = 0;

  int get _pageCount =>
      widget.items.isEmpty ? 1 : ((widget.items.length - 1) ~/ widget.pageSize) + 1;

  @override
  void didUpdateWidget(covariant PaginatedGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length &&
        _page >= _pageCount) {
      _page = _pageCount - 1;
    }
  }

  void _goToPage(int page) {
    final next = page.clamp(0, _pageCount - 1);
    if (next == _page) return;
    setState(() => _page = next);
  }

  Widget _pager(BuildContext context, {required bool narrow}) {
    final palette = context.acinemaColors;
    final start = _page * widget.pageSize + 1;
    final end = ((_page + 1) * widget.pageSize) < widget.items.length
        ? (_page + 1) * widget.pageSize
        : widget.items.length;
    final prevEnabled = _page > 0;
    final nextEnabled = _page < _pageCount - 1;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: narrow ? 4 : 8),
      child: Row(
        children: [
          Opacity(
            opacity: prevEnabled ? 1 : 0.4,
            child: narrow
                ? _PagerIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous Page',
                    onPressed: prevEnabled
                        ? () => _goToPage(_page - 1)
                        : () {},
                  )
                : TvActionButton(
                    label: 'Previous Page',
                    icon: Icons.chevron_left_rounded,
                    compact: true,
                    onPressed: prevEnabled
                        ? () => _goToPage(_page - 1)
                        : () {},
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: narrow
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Page ${_page + 1} of $_pageCount',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '$start-$end of ${widget.items.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : Text(
                    'Page ${_page + 1} of $_pageCount  ·  $start-$end of ${widget.items.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Opacity(
            opacity: nextEnabled ? 1 : 0.4,
            child: narrow
                ? _PagerIconButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next Page',
                    onPressed: nextEnabled
                        ? () => _goToPage(_page + 1)
                        : () {},
                  )
                : TvActionButton(
                    label: 'Next Page',
                    icon: Icons.chevron_right_rounded,
                    compact: true,
                    onPressed: nextEnabled
                        ? () => _goToPage(_page + 1)
                        : () {},
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    if (widget.items.isEmpty) {
      return Center(
        child: Text(
          'No titles here yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textSecondary, fontSize: 15),
        ),
      );
    }

    final start = _page * widget.pageSize;
    final end = (start + widget.pageSize) < widget.items.length
        ? start + widget.pageSize
        : widget.items.length;
    final pageItems = widget.items.sublist(start, end);

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final cols = (constraints.maxWidth / 210).floor().clamp(2, 6);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_pageCount > 1) _pager(context, narrow: narrow),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.02, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<int>(_page),
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                childAspectRatio: narrow ? 0.56 : 0.65,
                                crossAxisSpacing: narrow ? 12 : 18,
                                mainAxisSpacing: narrow ? 16 : 20,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = pageItems[index];
                              return PosterCard(
                                item: item,
                                progress: widget.appState.progressFor(
                                  item.id,
                                ),
                                onPressed: () => widget.onSelect(item),
                              );
                            },
                            childCount: pageItems.length,
                          ),
                        ),
                      ),
                      if (_pageCount > 1)
                        SliverToBoxAdapter(
                          child: _pager(context, narrow: narrow),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Compact square button used for paging on phone screens.
class _PagerIconButton extends StatelessWidget {
  const _PagerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: TvFocusable(
          onPressed: onPressed,
          borderRadius: BorderRadius.circular(12),
          focusScale: 1.06,
          child: Container(
            width: 46,
            height: 42,
            decoration: BoxDecoration(
              color: palette.secondaryButtonBg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: palette.secondaryButtonText),
          ),
        ),
      ),
    );
  }
}
