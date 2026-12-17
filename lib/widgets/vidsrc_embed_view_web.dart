import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _viewCounter = 0;

/// Shows the VidSrc embed player inside the app on Flutter web with an iframe.
class VidsrcEmbedView extends StatefulWidget {
  const VidsrcEmbedView({
    super.key,
    required this.url,
    this.reloadToken = 0,
    this.onLoaded,
    this.onError,
  });

  final String url;
  final int reloadToken;
  final VoidCallback? onLoaded;
  final VoidCallback? onError;

  @override
  State<VidsrcEmbedView> createState() => _VidsrcEmbedViewState();
}

class _VidsrcEmbedViewState extends State<VidsrcEmbedView> {
  String? _viewType;
  web.HTMLIFrameElement? _iframe;

  @override
  void initState() {
    super.initState();
    _mount();
  }

  @override
  void didUpdateWidget(VidsrcEmbedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.reloadToken != widget.reloadToken) {
      _mount();
    }
  }

  void _mount() {
    _iframe?.src = 'about:blank';
    final iframe =
        web.document.createElement('iframe') as web.HTMLIFrameElement;
    iframe.src = widget.url;
    iframe.style
      ..border = 'none'
      ..width = '100%'
      ..height = '100%'
      ..backgroundColor = '#000000';
    iframe.setAttribute(
      'allow',
      'autoplay; fullscreen; encrypted-media; picture-in-picture',
    );
    iframe.setAttribute('allowfullscreen', 'true');
    iframe.setAttribute('referrerpolicy', 'origin');
    iframe.onload = ((web.Event _) {
      widget.onLoaded?.call();
    }).toJS;
    iframe.onerror = ((web.Event _) {
      widget.onError?.call();
    }).toJS;

    final viewType = 'vidsrc-embed-${_viewCounter++}';
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) => iframe);
    _iframe = iframe;
    _viewType = viewType;
  }

  @override
  void dispose() {
    _iframe?.src = 'about:blank';
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewType = _viewType;
    if (viewType == null) return const SizedBox.shrink();
    return HtmlElementView(viewType: viewType);
  }
}
