import 'package:flutter/widgets.dart';

/// Placeholder for platforms that use a native WebView instead of an iframe.
class VidsrcEmbedView extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}
