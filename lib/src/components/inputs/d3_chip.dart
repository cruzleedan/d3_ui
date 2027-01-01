import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:d3_ui/d3_ui.dart';

import 'helpers/d3_tap_target.dart';

// ─────────────────────────────────────────────────────────────────────────────
// D3WatchStatus
// ─────────────────────────────────────────────────────────────────────────────

/// Watchlist status for an anime or manga entry.
enum D3WatchStatus { watching, completed, planToWatch, paused, dropped }

/// Convenience extensions on [D3WatchStatus].
extension D3WatchStatusExtension on D3WatchStatus {
  String get label {
    switch (this) {
      case D3WatchStatus.watching:
        return 'Watching';
      case D3WatchStatus.completed:
        return 'Completed';
      case D3WatchStatus.planToWatch:
        return 'Plan to Watch';
      case D3WatchStatus.paused:
        return 'Paused';
      case D3WatchStatus.dropped:
        return 'Dropped';
    }
  }

  IconData get icon {
    switch (this) {
      case D3WatchStatus.watching:
        return Icons.play_circle_outline_rounded;
      case D3WatchStatus.completed:
        return Icons.check_circle_outline_rounded;
      case D3WatchStatus.planToWatch:
        return Icons.bookmark_border_rounded;
      case D3WatchStatus.paused:
        return Icons.pause_circle_outline_rounded;
      case D3WatchStatus.dropped:
        return Icons.cancel_outlined;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// D3StatusChip
// ─────────────────────────────────────────────────────────────────────────────

/// A pre-configured [D3Chip] that displays a [D3WatchStatus] badge.
class D3StatusChip extends StatelessWidget {
  const D3StatusChip({super.key, required this.status, this.onTap});

  final D3WatchStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return D3Chip(
      label: status.label,
      leadingIcon: status.icon,
      variant: D3ChipVariant.tonal,
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// D3ChipVariant
// ─────────────────────────────────────────────────────────────────────────────

enum D3ChipVariant {
  /// Solid primary fill with onPrimary label. Used for selected/active chips.
  filled,

  /// Soft primary-container fill with onPrimaryContainer label.
  tonal,

  /// Transparent with an outline border. Default for unselected filter chips.
  outlined,
}

// ─────────────────────────────────────────────────────────────────────────────
// D3Chip
// ─────────────────────────────────────────────────────────────────────────────

/// A compact, tappable label chip for filters, tags, and status badges.
///
/// When [selected] is true the chip switches to [D3ChipVariant.filled] and
/// prepends a checkmark icon — a color-blind-safe selection cue.
///
/// Pass `enabled: false` to disable. `onTap: null` also makes the chip
/// non-interactive but keeps full opacity (read-only badge use case).
///
/// [backgroundColor] and [foregroundColor] override the variant's default
/// colours on every variant — e.g. to render a status-colored badge (success,
/// warning, error), or to fix a chip's contrast. An overridden
/// [foregroundColor] also colours the `outlined` border.
///
/// ```dart
/// D3Chip(
///   label: 'Approved',
///   variant: D3ChipVariant.filled,
///   backgroundColor: context.d3Colors.success,
///   foregroundColor: context.d3Colors.onSuccess,
/// )
/// ```
///
/// ```dart
/// // Filter chip (toggleable)
/// D3Chip(
///   label: 'Action',
///   selected: _genres.contains('Action'),
///   onTap: () => _toggle('Action'),
/// )
///
/// // Status badge (read-only)
/// D3Chip(
///   label: 'Watching',
///   variant: D3ChipVariant.tonal,
///   leadingIcon: Icons.play_circle_outline_rounded,
/// )
///
/// // Dismissible tag
/// D3Chip(
///   label: 'Fantasy',
///   trailingIcon: Icons.close_rounded,
///   onTap: _remove,
/// )
/// ```
class D3Chip extends StatelessWidget {
  const D3Chip({
    super.key,
    required this.label,
    this.variant = D3ChipVariant.outlined,
    this.selected = false,
    this.enabled = true,
    this.leadingIcon,
    this.trailingIcon,
    this.onTap,
    this.semanticsLabel,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final D3ChipVariant variant;

  /// When true the chip renders filled with a leading checkmark.
  final bool selected;

  /// When false the chip is dimmed (opacity 0.35) and non-interactive.
  final bool enabled;

  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  /// Overrides the background fill. Falls back to `colors.primary` (filled,
  /// including `selected`), `colors.primaryContainer` (tonal) or transparent
  /// (outlined).
  final Color? backgroundColor;

  /// Overrides the label/icon colour. Falls back to `colors.onPrimary`
  /// (filled), `colors.onPrimaryContainer` lifted to 4.5:1 (tonal) or
  /// `colors.onSurfaceVariant` (outlined).
  final Color? foregroundColor;

  bool get _interactive => onTap != null && enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.d3Colors;
    final effectiveVariant = selected ? D3ChipVariant.filled : variant;

    final Color bg;
    final Color fg;
    final BorderSide side;

    switch (effectiveVariant) {
      case D3ChipVariant.filled:
        bg = backgroundColor ?? colors.primary;
        fg = foregroundColor ?? colors.onPrimary;
        side = BorderSide.none;
      case D3ChipVariant.tonal:
        bg = backgroundColor ?? colors.primaryContainer;
        // The default fill is translucent: judge contrast on what shows.
        fg =
            foregroundColor ??
            d3EnsureContrast(
              colors.onPrimaryContainer,
              Color.alphaBlend(bg, colors.surface),
            );
        side = BorderSide.none;
      case D3ChipVariant.outlined:
        bg = backgroundColor ?? Colors.transparent;
        fg = foregroundColor ?? colors.onSurfaceVariant;
        // The outline is the chip's only boundary, so it reaches 3:1 on the page
        // and on the card surface it often sits on (WCAG 1.4.11); `outline`
        // alone is about 1.5:1.
        side = BorderSide(
          color:
              foregroundColor ??
              d3EnsureContrast(
                d3EnsureContrast(colors.outline, colors.surface, minRatio: 3),
                colors.surfaceContainerLow,
                minRatio: 3,
              ),
          width: 1,
        );
    }

    // The chip is a Material in the chip's own shape, with the ink inside it, so
    // a press ripples over the visible pill and nowhere else, even though the tap
    // region (below) is a full 48 dp.
    const shape = StadiumBorder();
    final padded = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: D3Spacing.s12,
        vertical: D3Spacing.s6,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Checkmark when selected (color-blind-safe); otherwise leadingIcon.
          if (selected) ...[
            Icon(Icons.check_rounded, size: 13, color: fg),
            const SizedBox(width: D3Spacing.s4),
          ] else if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 14, color: fg),
            const SizedBox(width: D3Spacing.s4),
          ],
          Flexible(
            // An interactive chip's Semantics (below) carries the label.
            child: ExcludeSemantics(
              excluding: _interactive,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: D3TypeScale.labelMdSize,
                  fontWeight: FontWeight.w500,
                  color: fg,
                  height: 1.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: D3Spacing.s4),
            Icon(trailingIcon, size: 14, color: fg),
          ],
        ],
      ),
    );

    final chip = Material(
      color: bg,
      shape: StadiumBorder(side: side),
      child: _interactive
          ? InkWell(
              customBorder: shape,
              excludeFromSemantics: true,
              onTap: _tap,
              child: padded,
            )
          : padded,
    );

    if (!enabled) {
      return Opacity(
        opacity: 0.35,
        child: onTap == null ? chip : D3TapTarget(child: chip),
      );
    }

    if (!_interactive) return chip;

    // The 48 dp tap region is the whole box; the ripple is only on the pill.
    return Semantics(
      label: semanticsLabel ?? label,
      button: true,
      selected: selected,
      // A Stack, not nested detectors: a press on the pill reaches only the
      // InkWell above (so it ripples at once), a press in the margin reaches only
      // the detector below.
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _tap,
            ),
          ),
          D3TapTarget(child: chip),
        ],
      ),
    );
  }

  void _tap() {
    HapticFeedback.lightImpact();
    onTap!();
  }
}
