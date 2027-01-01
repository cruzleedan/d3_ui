import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:d3_ui/d3_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// D3SnapPoint
// ─────────────────────────────────────────────────────────────────────────────

/// Defines a height fraction (0.0–1.0) that the sheet snaps to.
///
/// Use the named presets or create a custom fraction:
/// ```dart
/// snaps: [D3SnapPoint.half, D3SnapPoint.expanded]
/// snaps: [D3SnapPoint(0.35), D3SnapPoint(0.75)]
/// ```
class D3SnapPoint {
  const D3SnapPoint(this.fraction)
    : assert(
        fraction > 0 && fraction <= 1,
        'fraction must be between 0 (exclusive) and 1 (inclusive)',
      );

  final double fraction;

  /// ~15% of screen height — peek state.
  static const peek = D3SnapPoint(0.15);

  /// ~50% of screen height — default half-sheet.
  static const half = D3SnapPoint(0.50);

  /// ~92% of screen height — near full-screen.
  static const expanded = D3SnapPoint(0.92);

  @override
  bool operator ==(Object other) =>
      other is D3SnapPoint && other.fraction == fraction;

  @override
  int get hashCode => fraction.hashCode;
}

// ─────────────────────────────────────────────────────────────────────────────
// D3BottomSheetStyle
// ─────────────────────────────────────────────────────────────────────────────

/// Optional visual overrides for [D3BottomSheet.show]. Every default matches
/// the sheet's original look, so omitting the style changes nothing.
///
/// A sheet that opens on a full-bleed picture (an item or place detail) sets
/// [showHeader] to false: the title bar goes away, the child draws its own
/// top edge, and the drag handle (and, with [floatingCloseButton], a close
/// button) float over it on a translucent scrim.
class D3BottomSheetStyle {
  const D3BottomSheetStyle({
    this.backgroundColor,
    this.borderRadius,
    this.barrierColor,
    this.showDragHandle = true,
    this.showHeader = true,
    this.floatingCloseButton = false,
    this.sizeToContent = false,
  });

  /// Defaults to `surfaceContainerLow`.
  final Color? backgroundColor;

  /// Top corners. Defaults to the theme's `xl` radius (20dp unless the app's
  /// [D3ShapeTokens] changes it).
  final BorderRadius? borderRadius;

  /// The scrim behind the sheet. Defaults to `Colors.black54`.
  final Color? barrierColor;

  final bool showDragHandle;

  /// When false the title/subtitle/close header is not drawn (so `title`,
  /// `subtitle` and `headerAction` are ignored).
  final bool showHeader;

  /// Only used when [showHeader] is false: a round close button floating at
  /// the top-right.
  final bool floatingCloseButton;

  /// Open at the child's own height instead of the first snap point.
  ///
  /// The child is measured once with unbounded height (so a scroll view
  /// child reports its content height), then the sheet opens at that height
  /// — never taller than the last snap point, never shorter than 20% of the
  /// screen. Larger snap points still let the user drag taller. Costs one
  /// extra frame before the sheet appears, and the child is built twice
  /// briefly (once off-stage), so keep it free of side effects in `build`.
  final bool sizeToContent;
}

// ─────────────────────────────────────────────────────────────────────────────
// D3BottomSheet
// ─────────────────────────────────────────────────────────────────────────────

/// Modal bottom sheet with snap points, drag-to-snap, a drag handle,
/// an explicit close button, and an optional discard guard.
///
/// ```dart
/// // Simple
/// await D3BottomSheet.show(
///   context,
///   title: 'Sort by',
///   child: SortPicker(),
/// );
///
/// // Picker — returns a value
/// final sort = await D3BottomSheet.show<SortOption>(
///   context,
///   title: 'Sort by',
///   child: SortPicker(onSelect: (v) => Navigator.pop(context, v)),
/// );
///
/// // With discard guard
/// await D3BottomSheet.show(
///   context,
///   title: 'Edit profile',
///   onConfirmDiscard: () async {
///     return await showDialog<bool>(
///       context: context,
///       builder: (_) => DiscardDialog(),
///     ) ?? false;
///   },
///   child: EditProfileForm(),
/// );
/// ```
class D3BottomSheet {
  // Static API only — not instantiatable.
  const D3BottomSheet._();

  /// Shows a modal bottom sheet and returns the value passed to
  /// [Navigator.pop], or null if dismissed.
  ///
  /// [snapPoints] controls which heights the sheet snaps to, sorted ascending.
  /// Defaults to [[D3SnapPoint.half]].
  ///
  /// [initialSnap] sets the snap the sheet opens at. Defaults to the smallest
  /// snap point.
  ///
  /// [onConfirmDiscard] is called before any close attempt (× button, scrim
  /// tap, back gesture). Return `true` to allow closing, `false` to cancel.
  /// When null, the sheet closes immediately.
  ///
  /// [headerAction] is an optional widget in the trailing slot of the header
  /// row, between the title block and the close button (e.g. a "Reset" link).
  /// Closes the enclosing [D3BottomSheet] and returns [result] to the caller
  /// of [show]. Use this instead of [Navigator.pop] when calling from a sheet
  /// child, so the [PopScope] guard is bypassed correctly.
  static void pop<T>(BuildContext context, [T? result]) {
    _D3BottomSheetScope.of(context)?._closeWithResult(result);
  }

  static Future<T?> show<T>(
    BuildContext context, {
    String? title,
    String? subtitle,
    Widget? headerAction,
    required Widget child,
    List<D3SnapPoint> snapPoints = const [D3SnapPoint.half],
    D3SnapPoint? initialSnap,
    Future<bool> Function()? onConfirmDiscard,
    bool useRootNavigator = true,
    D3BottomSheetStyle style = const D3BottomSheetStyle(),
  }) {
    assert(snapPoints.isNotEmpty, 'snapPoints must not be empty');

    final sorted = [...snapPoints]
      ..sort((a, b) => a.fraction.compareTo(b.fraction));
    final resolvedInitial = initialSnap ?? sorted.first;

    // Capture status-bar height before showModalBottomSheet consumes it —
    // the modal route zeroes out MediaQuery padding for its subtree.
    final statusBarHeight = MediaQuery.viewPaddingOf(context).top;

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      // When no guard: scrim tap dismisses directly.
      // When guard is active: scrim tap is blocked — user must use × or back.
      isDismissible: onConfirmDiscard == null,
      // DraggableScrollableSheet handles all drag — we don't want the modal
      // route to compete with it.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: style.barrierColor ?? Colors.black54,
      useRootNavigator: useRootNavigator,
      builder: (ctx) => _D3BottomSheetContent<T>(
        title: title,
        subtitle: subtitle,
        headerAction: headerAction,
        snapPoints: sorted,
        initialSnap: resolvedInitial,
        onConfirmDiscard: onConfirmDiscard,
        statusBarHeight: statusBarHeight,
        style: style,
        child: child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inherited scope — lets child widgets call D3BottomSheet.pop(context, result)
// ─────────────────────────────────────────────────────────────────────────────

class _D3BottomSheetScope extends InheritedWidget {
  const _D3BottomSheetScope({required this.state, required super.child});

  final _D3BottomSheetContentState state;

  static _D3BottomSheetContentState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_D3BottomSheetScope>()?.state;

  @override
  bool updateShouldNotify(_D3BottomSheetScope old) => state != old.state;
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet content widget
// ─────────────────────────────────────────────────────────────────────────────

class _D3BottomSheetContent<T> extends StatefulWidget {
  const _D3BottomSheetContent({
    this.title,
    this.subtitle,
    this.headerAction,
    required this.snapPoints,
    required this.initialSnap,
    this.onConfirmDiscard,
    required this.statusBarHeight,
    required this.style,
    required this.child,
  });

  final D3BottomSheetStyle style;
  final String? title;
  final String? subtitle;
  final Widget? headerAction;
  final List<D3SnapPoint> snapPoints;
  final D3SnapPoint initialSnap;
  final Future<bool> Function()? onConfirmDiscard;
  final double statusBarHeight;
  final Widget child;

  @override
  State<_D3BottomSheetContent<T>> createState() =>
      _D3BottomSheetContentState<T>();
}

class _D3BottomSheetContentState<T> extends State<_D3BottomSheetContent<T>> {
  late DraggableScrollableController _dsController;

  // Prevents concurrent close attempts (e.g. double-tap ×, rapid back taps).
  bool _isClosing = false;

  // Flipped to true just before we call navigator.pop() so PopScope sees
  // canPop: true and doesn't re-intercept our own programmatic pop.
  bool _allowPop = false;

  late double _minSnapFraction;
  late double _maxSnapFraction;

  // sizeToContent: the child's measured fraction of the available height.
  double? _measuredFraction;
  final _measureKey = GlobalKey();

  double _lastKeyboardInset = 0;

  @override
  void initState() {
    super.initState();
    _minSnapFraction = widget.snapPoints.first.fraction;
    _maxSnapFraction = widget.snapPoints.last.fraction;
    _dsController = DraggableScrollableController();
    _dsController.addListener(_onSheetSizeChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpened = keyboardInset > 0 && _lastKeyboardInset == 0;
    final keyboardClosed = keyboardInset == 0 && _lastKeyboardInset > 0;
    if (keyboardOpened || keyboardClosed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_dsController.isAttached) return;
        _dsController.animateTo(
          keyboardOpened ? 1.0 : _maxSnapFraction,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      });
    }
    _lastKeyboardInset = keyboardInset;
  }

  @override
  void dispose() {
    _dsController.removeListener(_onSheetSizeChange);
    _dsController.dispose();
    super.dispose();
  }

  void _onSheetSizeChange() {
    if (!_dsController.isAttached) return;
    final size = _dsController.size;

    if (widget.onConfirmDiscard != null) {
      // Guarded: when the user drags below 60 % of the minimum snap fraction,
      // bounce the sheet back up and surface the discard confirmation.
      if (size < _minSnapFraction * 0.6) {
        _tryClose();
      }
    } else {
      if (size < 0.01) {
        _tryClose();
      }
    }
  }

  Future<void> _tryClose() async {
    if (_isClosing || _allowPop) return;
    _isClosing = true;
    try {
      if (widget.onConfirmDiscard != null) {
        // If the sheet was dragged down, animate it back to the minimum snap
        // concurrently with the confirmation dialog appearing.
        if (_dsController.isAttached && _dsController.size < _minSnapFraction) {
          _dsController.animateTo(
            _minSnapFraction,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
        if (!mounted) return;
        final confirmed = await widget.onConfirmDiscard!();
        if (!confirmed) return;
      }
      if (!mounted) return;
      // Capture NavigatorState before the async gap so it stays valid.
      // setState lifts the PopScope guard; addPostFrameCallback waits for
      // that rebuild to flush before calling pop().
      final navigator = Navigator.of(context);
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) => navigator.pop());
    } finally {
      _isClosing = false;
    }
  }

  void _closeWithResult<R>(R? result) {
    if (_isClosing || _allowPop) return;
    if (!mounted) return;
    final navigator = Navigator.of(context);
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => navigator.pop(result));
  }

  Widget _buildMeasurement() {
    return LayoutBuilder(
      builder: (context, constraints) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _measuredFraction != null) return;
          final height = _measureKey.currentContext?.size?.height;
          if (height == null || constraints.maxHeight <= 0) return;
          final header = widget.style.showHeader
              ? _SheetHeader.preferredHeight(
                      context,
                      title: widget.title,
                      subtitle: widget.subtitle,
                    ) +
                    (widget.style.showDragHandle ? _kDragHandleHeight : 0)
              : 0.0;
          final total =
              height + header + MediaQuery.viewPaddingOf(context).bottom;
          setState(() {
            _measuredFraction = (total / constraints.maxHeight).clamp(
              0.2,
              _maxSnapFraction,
            );
          });
        });
        return Offstage(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 0,
            maxHeight: double.infinity,
            child: KeyedSubtree(key: _measureKey, child: widget.child),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.style.sizeToContent && _measuredFraction == null) {
      return _buildMeasurement();
    }
    final colors = context.d3Colors;
    final measured = _measuredFraction;
    final fractions = measured == null
        ? widget.snapPoints.map((s) => s.fraction).toList()
        : [
            measured,
            ...widget.snapPoints
                .map((s) => s.fraction)
                .where((f) => f > measured + 0.02),
          ];
    final maxFraction = fractions.last;
    // Always allow dragging to 0.0 — guarded sheets bounce back via the
    // listener instead of being locked at their minimum snap.
    const minFraction = 0.0;
    // All declared fractions are snap points. maxFraction is both the ceiling
    // for manual dragging and a snap target when keyboard closes.
    final snapSizes = fractions
        .where((f) => f > minFraction && f < 1.0)
        .toList();
    final initialFraction =
        measured ??
        widget.initialSnap.fraction.clamp(fractions.first, maxFraction);

    return _D3BottomSheetScope(
      state: this,
      child: PopScope(
        // Allow programmatic Navigator.pop() to pass through when no guard is
        // configured — only block it when the user needs to confirm discard.
        canPop: _allowPop || widget.onConfirmDiscard == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _tryClose();
        },
        child: DraggableScrollableSheet(
          controller: _dsController,
          initialChildSize: initialFraction,
          minChildSize: minFraction,
          maxChildSize: maxFraction,
          snap: true,
          snapSizes: snapSizes,
          expand: false,
          // Disable Flutter's built-in auto-pop when the sheet reaches
          // minChildSize (0.0). Without this, DraggableScrollableSheet
          // dispatches a DraggableScrollableNotification that causes
          // showModalBottomSheet to call Navigator.pop() automatically,
          // while _onSheetSizeChange also queues a pop — the double-pop
          // would dismiss an underlying screen instead of just the sheet.
          shouldCloseOnMinExtent: false,
          builder: (ctx, scrollController) => AnimatedBuilder(
            animation: _dsController,
            builder: (_, __) {
              final atTop =
                  _dsController.isAttached && _dsController.size >= 0.99;
              return _SheetSurface(
                colors: colors,
                title: widget.title,
                subtitle: widget.subtitle,
                headerAction: widget.headerAction,
                scrollController: scrollController,
                onClose: _tryClose,
                statusBarHeight: atTop ? widget.statusBarHeight : 0,
                style: widget.style,
                child: widget.child,
              );
            },
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet surface (visual shell)
// ─────────────────────────────────────────────────────────────────────────────

class _SheetSurface extends StatelessWidget {
  const _SheetSurface({
    required this.colors,
    this.title,
    this.subtitle,
    this.headerAction,
    required this.scrollController,
    required this.onClose,
    required this.statusBarHeight,
    required this.style,
    required this.child,
  });

  final D3BottomSheetStyle style;
  final D3ColorTokens colors;
  final String? title;
  final String? subtitle;
  final Widget? headerAction;
  final ScrollController scrollController;
  final VoidCallback onClose;
  final double statusBarHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The entire surface must be a single CustomScrollView using the
    // scrollController provided by DraggableScrollableSheet. This is what
    // enables drag detection across the whole sheet — including the handle
    // and header — not just inside the scrollable content area.
    //
    // The drag handle + header are pinned via SliverPersistentHeader so they
    // remain visible at the top while the body content scrolls beneath them.
    final radius =
        style.borderRadius ??
        BorderRadius.vertical(top: Radius.circular(context.d3Shape.xl));
    final background = style.backgroundColor ?? colors.surfaceContainerLow;
    final headerHeight = _SheetHeader.preferredHeight(
      context,
      title: title,
      subtitle: subtitle,
    );

    // The sheet is dragged through this scroll view. Flutter's default scroll
    // behaviour leaves a mouse (and some trackpads and styluses) out of the
    // drag devices, which made the handle dead on desktop and the web.
    final scroll = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          ...ScrollConfiguration.of(context).dragDevices,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
        },
      ),
      child: CustomScrollView(
        controller: scrollController,
        slivers: [
          if (style.showHeader)
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickySheetHeaderDelegate(
                colors: colors,
                background: background,
                showDragHandle: style.showDragHandle,
                topPadding: statusBarHeight,
                title: title,
                subtitle: subtitle,
                headerAction: headerAction,
                onClose: onClose,
                headerHeight: headerHeight,
              ),
            ),
          SliverFillRemaining(child: child),
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
          ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: radius,
      child: Material(
        // Tonal elevation, not colors.surface — a sheet painted the same
        // color as the scaffold behind it reads as flat, especially in
        // dark mode. See root context/work/0007-d3-ui-tonal-elevation-
        // surface-ladder.md.
        color: background,
        // Tap-to-dismiss-keyboard: a real drag/scroll gesture never
        // triggers onTap (Flutter's gesture arena only resolves it as a
        // tap once the pointer stays within the tap slop), so this
        // coexists safely with the whole-sheet drag detection the
        // CustomScrollView below relies on — translucent behavior lets
        // both the tap recognizer and any interactive descendant (fields,
        // buttons) see the same pointer event rather than one stealing it
        // from the other.
        //
        // The entire surface must be a single CustomScrollView using the
        // scrollController provided by DraggableScrollableSheet, so drag
        // detection works across the whole sheet. With a header it is
        // pinned via SliverPersistentHeader; without one, the handle (and
        // optional close button) float above the child in a Stack.
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: style.showHeader
              ? scroll
              : Stack(
                  children: [
                    scroll,
                    if (style.showDragHandle)
                      Positioned(
                        top: 8 + statusBarHeight,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(2),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (style.floatingCloseButton)
                      Positioned(
                        top: 12 + statusBarHeight,
                        right: 12,
                        child: D3ScrimIconButton(
                          icon: Icons.close,
                          semanticsLabel: 'Close',
                          onTap: onClose,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sticky header delegate
// ─────────────────────────────────────────────────────────────────────────────

// _DragHandle height: padding-top(10) + bar(4) + padding-bottom(6) = 20.
const double _kDragHandleHeight = 20.0;

class _StickySheetHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _StickySheetHeaderDelegate({
    required this.colors,
    required this.background,
    required this.showDragHandle,
    required this.topPadding,
    this.title,
    this.subtitle,
    this.headerAction,
    required this.onClose,
    required this.headerHeight,
  });

  final D3ColorTokens colors;
  final Color background;
  final bool showDragHandle;
  final double topPadding;
  final String? title;
  final String? subtitle;
  final Widget? headerAction;
  final VoidCallback onClose;
  final double headerHeight;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  // Keep the pinned extent aligned with the text-scaled header below.
  double get _extent =>
      (showDragHandle ? _kDragHandleHeight : 0) + headerHeight + topPadding;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      // Matches the sheet body's tonal elevation (see above) so the
      // pinned header doesn't visually seam against the scrollable
      // content beneath it.
      color: background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: topPadding),
          if (showDragHandle) _DragHandle(colors: colors),
          _SheetHeader(
            title: title,
            subtitle: subtitle,
            headerAction: headerAction,
            colors: colors,
            onClose: onClose,
            height: headerHeight,
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_StickySheetHeaderDelegate old) =>
      old.background != background ||
      old.showDragHandle != showDragHandle ||
      old.title != title ||
      old.subtitle != subtitle ||
      old.topPadding != topPadding ||
      old.headerAction != headerAction ||
      old.headerHeight != headerHeight;
}

// ─────────────────────────────────────────────────────────────────────────────
// Drag handle
// ─────────────────────────────────────────────────────────────────────────────

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.colors});
  final D3ColorTokens colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Center(
        child: Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: colors.outline.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet header
// ─────────────────────────────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    this.title,
    this.subtitle,
    this.headerAction,
    required this.colors,
    required this.onClose,
    required this.height,
  });

  final String? title;
  final String? subtitle;
  final Widget? headerAction;
  final D3ColorTokens colors;
  final VoidCallback onClose;
  final double height;

  static const _largeTextThreshold = 1.3;

  static double preferredHeight(
    BuildContext context, {
    String? title,
    String? subtitle,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    if (textScaler.scale(1) <= _largeTextThreshold) {
      return 48;
    }

    const closeStyle = TextStyle(fontSize: D3TypeScale.titleMdSize);
    final closePainter = TextPainter(
      text: const TextSpan(text: 'Cancel', style: closeStyle),
      textDirection: Directionality.of(context),
      textScaler: textScaler,
    )..layout();
    final width = MediaQuery.sizeOf(context).width;
    final titleMaxWidth = math.max(0.0, width - 24).toDouble();

    double measure(String? value, TextStyle style) {
      if (value == null) return 0;
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: titleMaxWidth);
      return painter.height;
    }

    final titleHeight = measure(
      title,
      const TextStyle(
        fontSize: D3TypeScale.titleLgSize,
        fontWeight: FontWeight.w600,
        height: D3TypeFace.tight,
      ),
    );
    final subtitleHeight = measure(
      subtitle,
      const TextStyle(fontSize: D3TypeScale.labelMdSize),
    );
    final textGap = title != null && subtitle != null ? 1.0 : 0.0;
    // Large text gets its own title row and a separate 48 dp action row.
    // This keeps both the heading and Cancel readable without overlap.
    final actionHeight = math.max(48.0, closePainter.height + 8);
    return math
        .max(
          72.0,
          titleHeight + subtitleHeight + textGap + 10 + actionHeight + 16,
        )
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) > _largeTextThreshold;
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.outline.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
      ),
      child: largeText
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: D3TypeScale.titleLgSize,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                        height: D3TypeFace.tight,
                      ),
                    ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: D3TypeScale.labelMdSize,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  if (title != null || subtitle != null)
                    const SizedBox(height: 8),
                  Row(
                    children: [
                      if (headerAction != null)
                        headerAction!
                      else
                        const SizedBox(width: 48, height: 48),
                      const Spacer(),
                      _CloseAction(
                        colors: colors,
                        onClose: onClose,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  if (headerAction != null)
                    SizedBox(
                      width: 80,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: headerAction!,
                      ),
                    )
                  else
                    const SizedBox(width: 80),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (title != null)
                          Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: D3TypeScale.titleLgSize,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                              height: D3TypeFace.tight,
                            ),
                          ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: D3TypeScale.labelMdSize,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _CloseAction(
                    colors: colors,
                    onClose: onClose,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _CloseAction extends StatelessWidget {
  const _CloseAction({
    required this.colors,
    required this.onClose,
    required this.padding,
  });

  final D3ColorTokens colors;
  final VoidCallback onClose;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Cancel',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: padding,
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                'Cancel',
                maxLines: 1,
                style: TextStyle(
                  fontSize: D3TypeScale.titleMdSize,
                  fontWeight: FontWeight.w400,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
