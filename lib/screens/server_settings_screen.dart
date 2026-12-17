import 'package:flutter/material.dart';
import '../models/server_config.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/tv_focusable.dart';

class ServerSettingsView extends StatefulWidget {
  const ServerSettingsView({super.key, required this.appState});

  final AppState appState;

  @override
  State<ServerSettingsView> createState() => _ServerSettingsViewState();
}

class _ServerSettingsViewState extends State<ServerSettingsView> {
  late TextEditingController _tmdbKeyController;
  late bool _includeVidsrc;
  bool _saving = false;
  bool _testingTmdb = false;
  String? _feedback;
  bool _feedbackError = false;

  @override
  void initState() {
    super.initState();
    final cfg = widget.appState.serverConfig;
    _tmdbKeyController = TextEditingController(text: cfg.tmdbApiKey);
    _includeVidsrc = cfg.includeVidsrc;
  }

  @override
  void dispose() {
    _tmdbKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveAndRefresh() async {
    setState(() {
      _saving = true;
      _feedback = null;
    });
    final nextConfig = ServerConfig(
      includeVidsrc: _includeVidsrc,
      tmdbApiKey: _tmdbKeyController.text.trim(),
    );
    await widget.appState.updateServerConfig(nextConfig);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _feedback = widget.appState.serverStatus;
      _feedbackError = false;
    });
  }

  Future<void> _testTmdbKey() async {
    final key = _tmdbKeyController.text.trim();
    if (key.isEmpty) {
      setState(() {
        _feedback = 'Paste your free TMDB API key first.';
        _feedbackError = true;
      });
      return;
    }
    setState(() {
      _testingTmdb = true;
      _feedback = null;
    });
    final ok = await widget.appState.testTmdbKey(key);
    if (!mounted) return;
    setState(() {
      _testingTmdb = false;
      _feedbackError = !ok;
      _feedback = ok
          ? 'TMDB API key verified! Saving & refreshing artwork...'
          : 'TMDB API key was rejected. Check the v3 API key from themoviedb.org.';
    });
    if (ok) {
      await _saveAndRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final isDark = widget.appState.isDarkMode;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Settings',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Stream movies and TV shows with VidSrc. Add an optional TMDB key for better posters and details.',
              style: TextStyle(color: palette.textSecondary, fontSize: 15),
            ),
            const SizedBox(height: 24),

            // Appearance Section (Dark Mode default / Light Mode + Text Size)
            const Text(
              'Appearance & Comfort Reading',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _SourceChip(
                  label: 'Dark Mode (Default)',
                  icon: Icons.dark_mode_rounded,
                  selected: isDark,
                  onPressed: () => widget.appState.setThemeMode(ThemeMode.dark),
                ),
                _SourceChip(
                  label: 'Light Mode',
                  icon: Icons.light_mode_rounded,
                  selected: !isDark,
                  onPressed: () =>
                      widget.appState.setThemeMode(ThemeMode.light),
                ),
                _SourceChip(
                  label: 'Normal Text',
                  icon: Icons.text_fields_rounded,
                  selected: !widget.appState.largeTextMode,
                  onPressed: () => widget.appState.setLargeTextMode(false),
                ),
                _SourceChip(
                  label: 'Large Text (Easy Read)',
                  icon: Icons.format_size_rounded,
                  selected: widget.appState.largeTextMode,
                  onPressed: () => widget.appState.setLargeTextMode(true),
                ),
              ],
            ),

            const SizedBox(height: 24),
            Divider(color: palette.border),
            const SizedBox(height: 20),

            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _feedbackError
                    ? palette.errorSurface
                    : palette.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _feedbackError
                      ? const Color(0xFFE11D48)
                      : palette.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _feedbackError
                        ? Icons.error_outline_rounded
                        : Icons.cloud_done_rounded,
                    color: _feedbackError
                        ? const Color(0xFFE11D48)
                        : ACinemaColors.kidsAccent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _feedback ?? widget.appState.serverStatus,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            const Text(
              'Streaming Source',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('VidSrc Movies & TV Shows (Embed Player)'),
              subtitle: Text(
                'Streams movies & TV episodes via vidsrc.sh embed links. Kids profiles never see them (${widget.appState.vidsrcMovieCount} loaded)',
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              activeThumbColor: palette.primary,
              value: _includeVidsrc,
              onChanged: (v) => setState(() => _includeVidsrc = v),
            ),

            const SizedBox(height: 18),
            // Optional TMDB Enrichment Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'TMDB HD Posters & Metadata (Optional)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add a free personal API key from themoviedb.org/settings/api to upgrade posters, backdrops, ratings, and synopses.',
                    style: TextStyle(color: palette.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tmdbKeyController,
                          decoration: const InputDecoration(
                            labelText: 'TMDB v3 API Key (optional)',
                            prefixIcon: Icon(Icons.vpn_key_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TvActionButton(
                        label: _testingTmdb ? 'Testing...' : 'Verify Key',
                        icon: Icons.verified_outlined,
                        compact: true,
                        onPressed: _testingTmdb ? () {} : _testTmdbKey,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                TvActionButton(
                  label: _saving ? 'Saving...' : 'Save & Refresh',
                  icon: Icons.check_circle_outline_rounded,
                  isPrimary: true,
                  onPressed: _saving ? () {} : _saveAndRefresh,
                ),
                const SizedBox(width: 14),
                TvActionButton(
                  label: 'Reload VidSrc',
                  icon: Icons.refresh_rounded,
                  onPressed: () => widget.appState.refreshVidsrcCatalog(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({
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
    final fg = selected ? Colors.white : palette.textPrimary;
    return TvFocusable(
      onPressed: onPressed,
      borderRadius: BorderRadius.circular(10),
      focusScale: 1.04,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: fg),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(color: fg, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
