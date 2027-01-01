import 'package:d3_ui/d3_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'helpers/d3_clear_button_mixin.dart';
import 'helpers/d3_field_clear_button.dart';
import 'helpers/d3_field_status.dart';
import 'helpers/d3_field_slot.dart';
import 'helpers/d3_field_styling_mixin.dart';

/// Decimal number input styled to match [D3TextField].
///
/// Accepts numeric input with up to [decimalPlaces] decimal digits. When the
/// field loses focus the text is formatted to exactly [decimalPlaces] places
/// (`5` becomes `5.00`, `5.` becomes `5.00`, a lone `.` is cleared). While it
/// has focus and some text, a clear (✕) button shows unless [showClearButton] is
/// false. [onChanged] fires with the parsed [double] value (0.0 if blank/invalid).
class D3DecimalField extends StatefulWidget {
  const D3DecimalField({
    super.key,
    required this.label,
    this.initialValue,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.prefixText,
    this.prefixWidget,
    this.suffixWidget,
    this.suffixText,
    this.isRequired = false,
    this.isEnabled = true,
    this.isCompact,
    this.decimalPlaces = 2,
    this.showClearButton = true,
    this.maxValue,
    this.minValue,
    this.onChanged,
    this.semanticsLabel,
  });

  final String label;
  final double? initialValue;
  final String? hintText;
  final String? helperText;
  final String? errorText;

  /// The decorative prefix icon, overridden by [prefixWidget].
  final IconData? prefixIcon;

  /// The decorative suffix icon, overridden by [suffixWidget].
  final IconData? suffixIcon;

  /// The prefix text, overridden by [prefixWidget] or [prefixIcon].
  final String? prefixText;

  /// The suffix text, overridden by [suffixWidget] or [suffixIcon].
  final String? suffixText;

  /// The custom prefix, taking precedence over [prefixIcon] and [prefixText].
  ///
  /// Interactive widgets should provide an accessible label and a minimum
  /// 48 × 48 logical-pixel tap target. Pass [isEnabled] to custom controls
  /// to keep their disabled appearance and behavior consistent with the field.
  final Widget? prefixWidget;

  /// The custom suffix, taking precedence over [suffixIcon] and [suffixText].
  ///
  /// Interactive widgets have the same sizing and labeling requirements as
  /// [prefixWidget]. Disabled fields block slot pointer and keyboard focus.
  final Widget? suffixWidget;
  final bool isRequired;
  final bool isEnabled;

  /// Overrides the theme's compact-density default for this field.
  final bool? isCompact;
  final int decimalPlaces;

  /// Shows a clear (✕) button in the suffix while the field is focused and has
  /// text.
  final bool showClearButton;
  final double? maxValue;
  final double? minValue;
  final ValueChanged<double>? onChanged;
  final String? semanticsLabel;

  @override
  State<D3DecimalField> createState() => _D3DecimalFieldState();
}

class _D3DecimalFieldState extends State<D3DecimalField>
    with D3FieldStylingMixin, D3ClearButtonMixin {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isFocused = false;

  D3FieldStatus get _status => resolveD3FieldStatus(
    isEnabled: widget.isEnabled,
    errorText: widget.errorText,
    hasFocus: _isFocused,
    hasContent: _controller.text.isNotEmpty,
  );

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.initialValue));
    _focusNode = FocusNode()..addListener(_onFocusChange);
    // The clear button and the status depend on whether there is text.
    _hadText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChange);
  }

  /// Returns the display string for [value], or empty string when the value is
  /// null or zero (so the hint is shown instead of "0.00").
  String _format(double? value) {
    if (value == null || value == 0.0) return '';
    return value.toStringAsFixed(widget.decimalPlaces);
  }

  @override
  void didUpdateWidget(covariant D3DecimalField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Never reformat while the user is actively editing — doing so would
    // snap the cursor to the end mid-input (bug 2).
    if (_isFocused) return;
    if (widget.initialValue != oldWidget.initialValue) {
      final newText = _format(widget.initialValue);
      if (_controller.text != newText) {
        _controller.text = newText;
        _controller.selection = TextSelection.collapsed(offset: newText.length);
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChange);
    _focusNode.removeListener(_onFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool _hadText = false;

  void _onTextChange() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hadText) {
      _hadText = hasText;
      if (mounted) setState(() {});
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) _applyDecimalPlaces();
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  /// On blur, shows the number with exactly [D3DecimalField.decimalPlaces]
  /// places. Text that is not a number (a lone ".") is cleared.
  void _applyDecimalPlaces() {
    final text = _controller.text;
    if (text.isEmpty) return;
    final value = double.tryParse(text);
    final formatted = value == null
        ? ''
        : value.toStringAsFixed(widget.decimalPlaces);
    if (formatted == text) return;
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    // Same number (or blank, which reads as 0.0): report it as onChanged does.
    widget.onChanged?.call(value ?? 0.0);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call(0.0);
    _focusNode.requestFocus();
  }

  Widget _slot(Widget child) => ExcludeFocus(
    excluding: !widget.isEnabled,
    child: IgnorePointer(
      ignoring: !widget.isEnabled,
      child: Semantics(enabled: widget.isEnabled, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.d3InputTokens;
    final isCompact = widget.isCompact ?? tokens.compactByDefault;
    final colors = context.d3Colors;

    final status = _status;
    final style = resolveFieldStyle(status, colors, tokens);

    final prefix = buildD3FieldSlot(
      tokens: tokens,
      colors: colors,
      child: widget.prefixWidget,
      icon: widget.prefixIcon,
      text: widget.prefixText,
    );
    final customSuffix = buildD3FieldSlot(
      tokens: tokens,
      colors: colors,
      child: widget.suffixWidget,
      icon: widget.suffixIcon,
      text: widget.suffixText,
    );
    final showClear = shouldShowClearButton(
      requested: widget.showClearButton,
      isFocused: _isFocused,
      hasText: _controller.text.isNotEmpty,
      isEnabled: widget.isEnabled,
      isReadOnly: false,
    );
    // A press on the clear button counts as inside the field (see D3TextField).
    final Widget? suffix = showClear
        ? TextFieldTapRegion(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                D3FieldClearButton(onTap: _clear),
                if (customSuffix != null) _slot(customSuffix),
              ],
            ),
          )
        : (customSuffix == null ? null : _slot(customSuffix));

    Widget field = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Label
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.paddingH),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: tokens.labelSize,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                if (widget.isRequired) ...[
                  const SizedBox(width: 2),
                  Text(
                    '*',
                    style: TextStyle(
                      fontSize: tokens.labelSize,
                      fontWeight: FontWeight.w700,
                      color: colors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        SizedBox(height: isCompact ? D3Spacing.s2 : D3Spacing.s4),

        // Input container
        // The whole box focuses the field, not only the 24 dp line of text in
        // its middle (buttons and the text itself still take their own taps).
        GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (widget.isEnabled) _focusNode.requestFocus();
          },
          child: Stack(
            children: [
              Positioned.fill(
                top: isCompact ? D3Spacing.s4 : 0,
                bottom: isCompact ? D3Spacing.s4 : 0,
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: tokens.borderAnimDuration,
                    decoration: BoxDecoration(
                      color: style.backgroundColor,
                      borderRadius: BorderRadius.circular(tokens.radius),
                      border: Border.all(
                        color: style.borderColor,
                        width: style.borderWidth,
                        strokeAlign: BorderSide.strokeAlignInside,
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: kMinInteractiveDimension,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (prefix != null)
                      Padding(
                        padding: EdgeInsets.only(left: tokens.paddingH),
                        child: _slot(prefix),
                      ),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: tokens.minHeight,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: prefix != null
                                ? D3Spacing.s8
                                : tokens.paddingH,
                            vertical: tokens.paddingV,
                          ),
                          child: Semantics(
                            label:
                                widget.semanticsLabel ??
                                (widget.isRequired
                                    ? '${widget.label}, required'
                                    : widget.label),
                            child: TextField(
                              controller: _controller,
                              focusNode: _focusNode,
                              enabled: widget.isEnabled,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(
                                    r'^\d*\.?\d{0,'
                                    '${widget.decimalPlaces}'
                                    r'}',
                                  ),
                                ),
                                if (widget.maxValue != null)
                                  _MaxValueFormatter(widget.maxValue!),
                              ],
                              onChanged: (v) {
                                widget.onChanged?.call(
                                  double.tryParse(v) ?? 0.0,
                                );
                              },
                              style: TextStyle(
                                fontSize: tokens.textSize,
                                color: colors.onSurface,
                                height: 1.4,
                              ),
                              cursorColor: colors.primary,
                              decoration: InputDecoration(
                                hintText: widget.hintText,
                                hintStyle: TextStyle(
                                  fontSize: tokens.textSize,
                                  color: colors.onSurfaceVariant,
                                ),
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (suffix != null)
                      Padding(
                        padding: EdgeInsets.only(right: tokens.paddingH),
                        child: suffix,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Helper / error
        if (widget.errorText != null || widget.helperText != null)
          Padding(
            padding: EdgeInsets.only(
              top: isCompact ? 0 : D3Spacing.s2,
              left: tokens.paddingH,
            ),
            child: Text(
              widget.errorText ?? widget.helperText!,
              style: TextStyle(
                fontSize: tokens.helperSize,
                color: style.helperTextColor,
                height: 1.4,
              ),
            ),
          ),
      ],
    );

    if (!widget.isEnabled) {
      field = Opacity(opacity: tokens.disabledOpacity, child: field);
    }

    return field;
  }
}

class _MaxValueFormatter extends TextInputFormatter {
  const _MaxValueFormatter(this.maxValue);
  final double maxValue;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = double.tryParse(newValue.text);
    if (value != null && value > maxValue) return oldValue;
    return newValue;
  }
}
