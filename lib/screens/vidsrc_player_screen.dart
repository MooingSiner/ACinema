import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/media_item.dart';
import '../services/vidsrc_service.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/tv_focusable.dart';
import '../widgets/vidsrc_embed_view.dart';

/// Plays a title through the VidSrc embed player inside an in-app WebView.
/// On platforms without WebView support (e.g. Windows desktop), it offers to
/// open the same embed link in the system browser.
class VidsrcPlayerScreen extends StatefulWidget {
  const VidsrcPlayerScreen({
    super.key,
    required this.appState,
    required this.item,
    this.initialSeason = 1,
    this.initialEpisode = 1,
  });

  final AppState appState;
  final MediaItem item;
  final int initialSeason;
  final int initialEpisode;

  @override
  State<VidsrcPlayerScreen> createState() => _VidsrcPlayerScreenState();
}

class _VidsrcPlayerScreenState extends State<VidsrcPlayerScreen> {
  WebViewController? _controller;
  late int _season;
  late int _episode;
  bool _loading = true;
  String? _error;
  bool _webviewSupported = true;
  int _reloadToken = 0;
  final FocusNode _focusNode = FocusNode();

  bool get _inlineSupported => _webviewSupported || kIsWeb;

  String get _embedUrl => VidsrcService.embedUrlFor(
    widget.item,
    season: _season,
    episode: _episode,
  );

  @override
  void initState() {
    super.initState();
    _season = widget.initialSeason < 1 ? 1 : widget.initialSeason;
    _episode = widget.initialEpisode < 1 ? 1 : widget.initialEpisode;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable().catchError((_) {});
    _recordHistory();

    _webviewSupported = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (_webviewSupported) {
      _initWebView();
    } else {
      // On web the embed player loads inside an iframe.
      _loading = kIsWeb;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    WakelockPlus.disable().catchError((_) {});
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _initWebView() {
    try {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (mounted) {
                setState(() {
                  _loading = true;
                  _error = null;
                });
              }
            },
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onWebResourceError: (error) {
              if (!mounted) return;
              if (error.isForMainFrame ?? true) {
                setState(() {
                  _loading = false;
                  _error = 'Could not load VidSrc player.\n\n${error.description}';
                });
              }
            },
            onNavigationRequest: (request) {
              final uri = Uri.tryParse(request.url);
              if (uri == null) return NavigationDecision.prevent;
              if (uri.scheme == 'http' || uri.scheme == 'https') {
                return NavigationDecision.navigate;
              }
              return NavigationDecision.prevent;
            },
          ),
        )
        ..loadRequest(Uri.parse(_embedUrl));
      _controller = controller;
    } catch (e) {
      _webviewSupported = false;
      _loading = false;
      _error = 'WebView is not available on this device.\n\n$e';
    }
  }

  void _reload() {
    if (kIsWeb) {
      setState(() {
        _reloadToken++;
        _loading = true;
        _error = null;
      });
      return;
    }
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    controller.loadRequest(Uri.parse(_embedUrl));
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(_embedUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _error = 'Could not open the browser for $_embedUrl');
    }
  }

  void _recordHistory() {
    final item = widget.item;
    Episode? episode;
    if (item.isSeries) {
      for (final candidate in item.episodesForSeason(_season)) {
        if (candidate.episodeNumber == _episode) {
          episode = candidate;
          break;
        }
      }
    }
    widget.appState.recordWatchHistory(
      item,
      episode: episode,
      seasonNumber: item.isSeries ? _season : null,
      episodeNumber: item.isSeries ? _episode : null,
    );
  }

  void _changeEpisode({int seasonDelta = 0, int episodeDelta = 0}) {
    setState(() {
      if (seasonDelta != 0) {
        _season = (_season + seasonDelta).clamp(1, 100);
      }
      if (episodeDelta != 0) {
        _episode = (_episode + episodeDelta).clamp(1, 300);
      }
    });
    _recordHistory();
    _reload();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String get _displayTitle {
    if (widget.item.isSeries) {
      return '${widget.item.title}  ·  S$_season E$_episode';
    }
    return widget.item.title;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                color: const Color(0xFF0E0F1A),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    TvActionButton(
                      label: 'Go Back',
                      icon: Icons.arrow_back_rounded,
                      onDarkBackdrop: true,
                      compact: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Playing inside ACinema · vidsrc.sh',
                            style: TextStyle(
                              color: ACinemaColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.item.isSeries) ...[
                      TvActionButton(
                        label: 'Prev Ep',
                        icon: Icons.skip_previous_rounded,
                        onDarkBackdrop: true,
                        compact: true,
                        onPressed: () => _changeEpisode(episodeDelta: -1),
                      ),
                      const SizedBox(width: 8),
                      TvActionButton(
                        label: 'Next Ep',
                        icon: Icons.skip_next_rounded,
                        onDarkBackdrop: true,
                        compact: true,
                        onPressed: () => _changeEpisode(episodeDelta: 1),
                      ),
                      const SizedBox(width: 8),
                      TvActionButton(
                        label: 'Prev S',
                        icon: Icons.keyboard_double_arrow_left_rounded,
                        onDarkBackdrop: true,
                        compact: true,
                        onPressed: () {
                          if (_season > 1) {
                            _changeEpisode(seasonDelta: -1);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      TvActionButton(
                        label: 'Next S',
                        icon: Icons.keyboard_double_arrow_right_rounded,
                        onDarkBackdrop: true,
                        compact: true,
                        onPressed: () => _changeEpisode(seasonDelta: 1),
                      ),
                      const SizedBox(width: 8),
                    ],
                    TvActionButton(
                      label: 'Reload',
                      icon: Icons.refresh_rounded,
                      onDarkBackdrop: true,
                      compact: true,
                      onPressed: _reload,
                    ),
                    const SizedBox(width: 8),
                    TvActionButton(
                      label: 'Browser',
                      icon: Icons.open_in_new_rounded,
                      onDarkBackdrop: true,
                      compact: true,
                      onPressed: _openInBrowser,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_webviewSupported && _controller != null)
                      WebViewWidget(controller: _controller!),
                    if (_loading && _error == null)
                      const Center(
                        child: CircularProgressIndicator(
                          color: ACinemaColors.primary,
                          strokeWidth: 4,
                        ),
                      ),
                    if (kIsWeb && _error == null)
                      VidsrcEmbedView(
                        url: _embedUrl,
                        reloadToken: _reloadToken,
                        onLoaded: () {
                          if (mounted) setState(() => _loading = false);
                        },
                        onError: () {
                          if (!mounted) return;
                          setState(() {
                            _loading = false;
                            _error = 'Could not load VidSrc player.';
                          });
                        },
                      ),
                    if (!_inlineSupported || _error != null)
                      Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 540),
                          margin: const EdgeInsets.all(24),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: ACinemaColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.ondemand_video_rounded,
                                color: ACinemaColors.primary,
                                size: 48,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _inlineSupported
                                    ? 'VidSrc Playback Error'
                                    : 'Open VidSrc Player',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _error ??
                                    'In-app WebView is not supported on this platform. Open the VidSrc embed player in your browser.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ACinemaColors.textSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 12,
                                runSpacing: 10,
                                alignment: WrapAlignment.center,
                                children: [
                                  TvActionButton(
                                    label: 'Open in Browser',
                                    icon: Icons.open_in_new_rounded,
                                    isPrimary: true,
                                    autofocus: true,
                                    onPressed: _openInBrowser,
                                  ),
                                  if (_inlineSupported)
                                    TvActionButton(
                                      label: 'Retry',
                                      icon: Icons.refresh_rounded,
                                      onPressed: _reload,
                                    ),
                                  TvActionButton(
                                    label: 'Back',
                                    icon: Icons.arrow_back_rounded,
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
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
            ],
          ),
        ),
      ),
    );
  }
}
