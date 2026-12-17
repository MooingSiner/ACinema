import 'package:flutter/material.dart';
import '../models/family_profile.dart';
import '../theme/acinema_theme.dart';

class MediaArtwork extends StatelessWidget {
  const MediaArtwork({
    super.key,
    required this.title,
    required this.accentColorValue,
    this.imageUrl,
    this.fit = BoxFit.cover,
    this.showTitleFallback = true,
  });

  final String title;
  final int accentColorValue;
  final String? imageUrl;
  final BoxFit fit;
  final bool showTitleFallback;

  @override
  Widget build(BuildContext context) {
    final fallback = _FallbackArt(
      title: title,
      accentColor: Color(accentColorValue),
      showTitle: showTitleFallback,
    );

    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return fallback;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
        int? cacheWidth;
        if (constraints.hasBoundedWidth && constraints.maxWidth > 0) {
          cacheWidth = (constraints.maxWidth * dpr).round().clamp(64, 1600);
        }
        return RepaintBoundary(
          child: Image.network(
            imageUrl!,
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                child: frame != null
                    ? KeyedSubtree(key: const ValueKey('art'), child: child)
                    : KeyedSubtree(
                        key: const ValueKey('fallback'),
                        child: fallback,
                      ),
              );
            },
            errorBuilder: (context, error, stackTrace) => fallback,
          ),
        );
      },
    );
  }
}

class _FallbackArt extends StatelessWidget {
  const _FallbackArt({
    required this.title,
    required this.accentColor,
    required this.showTitle,
  });

  final String title;
  final Color accentColor;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accentColor, const Color(0xFF232444), 0.35) ??
                accentColor,
            const Color(0xFF1A1B30),
            const Color(0xFF0E0F1C),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Icon(
              Icons.local_movies_rounded,
              size: 110,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          if (showTitle)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    this.size = 110,
    this.showKidsBadge = true,
  });

  final FamilyProfile profile;
  final double size;
  final bool showKidsBadge;

  static IconData iconForKey(String key) {
    switch (key) {
      case 'movie':
        return Icons.local_movies_rounded;
      case 'star':
        return Icons.star_rounded;
      case 'kids':
        return Icons.child_care_rounded;
      case 'heart':
        return Icons.favorite_rounded;
      case 'gamepad':
        return Icons.sports_esports_rounded;
      default:
        return Icons.sentiment_very_satisfied_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Color(profile.avatarColorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseColor,
            Color.lerp(baseColor, Colors.black, 0.35) ?? baseColor,
          ],
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(
              iconForKey(profile.avatarIconKey),
              size: size * 0.5,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
          if (profile.isKids && showKidsBadge && size >= 64)
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ACinemaColors.kidsAccent,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'KIDS',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ACinemaBrandLogo extends StatelessWidget {
  const ACinemaBrandLogo({
    super.key,
    this.fontSize = 28,
    this.showWordmark = true,
  });

  final double fontSize;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final logoSize = fontSize * 1.48;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/acinema_logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => Container(
            width: logoSize,
            height: logoSize,
            decoration: BoxDecoration(
              color: ACinemaColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.movie_rounded,
              color: Colors.white,
              size: fontSize * 0.85,
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 8),
          Text(
            'ACINEMA',
            style: TextStyle(
              color: palette.isDark
                  ? palette.primaryStrong
                  : palette.primaryStrong,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
            ),
          ),
        ],
      ],
    );
  }
}
