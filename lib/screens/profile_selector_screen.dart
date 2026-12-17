import 'package:flutter/material.dart';
import '../models/family_profile.dart';
import '../state/app_state.dart';
import '../theme/acinema_theme.dart';
import '../widgets/media_artwork.dart';
import '../widgets/tv_focusable.dart';

class ProfileSelectorScreen extends StatefulWidget {
  const ProfileSelectorScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ProfileSelectorScreen> createState() => _ProfileSelectorScreenState();
}

class _ProfileSelectorScreenState extends State<ProfileSelectorScreen> {
  bool _manageMode = false;

  Future<void> _showAddProfileDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _AddProfileDialog(appState: widget.appState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final profiles = widget.appState.profiles;
    final isDark = widget.appState.isDarkMode;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.55),
            radius: 1.25,
            colors: [
              palette.radialHighlight,
              palette.background,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const ACinemaBrandLogo(fontSize: 36),
                  const SizedBox(height: 22),
                  Text(
                    _manageMode ? 'Manage Family Profiles' : "Who's Watching?",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _manageMode
                        ? 'Select a profile to remove it, or add a new family member'
                        : 'Pick your name to see your saved movies and pick up where you left off',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 16.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceElevated,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: palette.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.settings_remote_rounded,
                          size: 18,
                          color: palette.primaryStrong,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Remote tip: Use arrow keys to choose · Press OK to enter',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                  Wrap(
                    spacing: 28,
                    runSpacing: 28,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < profiles.length; i++)
                        _ProfileTile(
                          profile: profiles[i],
                          autofocus: i == 0,
                          manageMode: _manageMode,
                          canDelete: profiles.length > 1,
                          onPressed: () {
                            if (_manageMode) {
                              if (profiles.length > 1) {
                                widget.appState.deleteProfile(profiles[i].id);
                              }
                            } else {
                              widget.appState.selectProfile(profiles[i].id);
                            }
                          },
                        ),
                      _AddProfileTile(onPressed: _showAddProfileDialog),
                    ],
                  ),
                  const SizedBox(height: 44),
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      TvActionButton(
                        label: _manageMode ? 'Done Managing' : 'Manage Profiles',
                        icon: _manageMode
                            ? Icons.check_rounded
                            : Icons.edit_outlined,
                        onPressed: () =>
                            setState(() => _manageMode = !_manageMode),
                      ),
                      TvActionButton(
                        label: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        onPressed: () => widget.appState.toggleThemeMode(),
                      ),
                      TvActionButton(
                        label: widget.appState.largeTextMode
                            ? 'Text Size: Large'
                            : 'Text Size: Normal',
                        icon: Icons.text_fields_rounded,
                        onPressed: () => widget.appState.toggleLargeTextMode(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddProfileDialog extends StatefulWidget {
  const _AddProfileDialog({required this.appState});

  final AppState appState;

  @override
  State<_AddProfileDialog> createState() => _AddProfileDialogState();
}

class _AddProfileDialogState extends State<_AddProfileDialog> {
  final TextEditingController _nameController = TextEditingController();
  int _selectedColor = 0xFF6F70B4;
  String _selectedIcon = 'smile';
  bool _isKids = false;

  static const List<int> _paletteColors = [
    0xFF6F70B4,
    0xFF2563EB,
    0xFF16A34A,
    0xFF9333EA,
    0xFFF59E0B,
    0xFF0EA5E9,
    0xFFEC4899,
  ];
  static const List<String> _icons = [
    'movie',
    'star',
    'kids',
    'smile',
    'heart',
    'gamepad',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createProfile() async {
    if (_nameController.text.trim().isEmpty) return;
    await widget.appState.addProfile(
      name: _nameController.text,
      avatarColorValue: _selectedColor,
      avatarIconKey: _selectedIcon,
      isKids: _isKids,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.acinemaColors;
    return AlertDialog(
      backgroundColor: colors.surface,
      title: const Text(
        'Add Family Profile',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Profile Name',
                  hintText: 'e.g. Grandma, Alex, Movie Night',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Avatar Color',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _paletteColors.map((colorVal) {
                  final active = _selectedColor == colorVal;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = colorVal),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(colorVal),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active
                              ? colors.focusBorder
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Avatar Icon',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _icons.map((key) {
                  final active = _selectedIcon == key;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIcon = key),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: active
                            ? Color(_selectedColor)
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active
                              ? colors.focusBorder
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        ProfileAvatar.iconForKey(key),
                        color: active
                            ? Colors.white
                            : colors.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kids Profile'),
                subtitle: Text(
                  'Shows only G / PG family-friendly movies & shows',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
                activeThumbColor: ACinemaColors.kidsAccent,
                value: _isKids,
                onChanged: (v) => setState(() => _isKids = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _createProfile,
          child: const Text('Create Profile'),
        ),
      ],
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.profile,
    required this.autofocus,
    required this.manageMode,
    required this.canDelete,
    required this.onPressed,
  });

  final FamilyProfile profile;
  final bool autofocus;
  final bool manageMode;
  final bool canDelete;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TvFocusable(
            autofocus: autofocus,
            onPressed: onPressed,
            focusScale: 1.09,
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                ProfileAvatar(profile: profile, size: 126),
                if (manageMode && canDelete)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.name,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddProfileTile extends StatelessWidget {
  const _AddProfileTile({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TvFocusable(
            onPressed: onPressed,
            focusScale: 1.09,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 126,
              height: 126,
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border, width: 1.5),
              ),
              child: Icon(
                Icons.add_rounded,
                size: 52,
                color: palette.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Add Profile',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
