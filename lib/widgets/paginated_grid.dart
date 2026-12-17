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

  Widget _pager(BuildContext context) {
    final palette = context.acinemaColors;
    final start = _page * widget.pageSize + 1;
    final end = ((_page + 1) * widget.pageSize) < widget.items.length
        ? (_page + 1) * widget.pageSize
        : widget.items.length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Opacity(
            opacity: _page > 0 ? 1 : 0.4,
            child: TvActionButton(
              label: 'Previous Page',
              icon: Icons.chevron_left_rounded,
              compact: true,
              onPressed: _page > 0 ? () => _goToPage(_page - 1) : () {},
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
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
          const SizedBox(width: 10),
          Opacity(
            opacity: _page < _pageCount - 1 ? 1 : 0.4,
            child: TvActionButton(
              label: 'Next Page',
              icon: Icons.chevron_right_rounded,
              compact: true,
              onPressed: _page < _pageCount - 1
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_pageCount > 1) _pager(context),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = (constraints.maxWidth / 210).floor().clamp(2, 6);
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        childAspectRatio: 0.65,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 20,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = pageItems[index];
                          return PosterCard(
                            item: item,
                            progress: widget.appState.progressFor(item.id),
                            onPressed: () => widget.onSelect(item),
                          );
                        },
                        childCount: pageItems.length,
                      ),
                    ),
                  ),
                  if (_pageCount > 1)
                    SliverToBoxAdapter(child: _pager(context)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
