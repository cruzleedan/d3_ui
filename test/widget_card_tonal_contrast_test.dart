import 'package:d3_ui/d3_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // A brand whose primary is only 4.3:1 on its own 12% tint.
  const warmSpec = {
    'colors': {
      'light': {
        'background': '#F6F5F2',
        'foreground': '#1D1D1B',
        'primary': '#B4441F',
      },
      'dark': {
        'background': '#171716',
        'foreground': '#F2F1EE',
        'primary': '#E0714A',
      },
    },
  };
  final warm = D3ThemeSpec.fromJson(warmSpec);

  for (final (name, theme) in [
    ('default light', D3AppTheme.light()),
    ('default dark', D3AppTheme.dark()),
    ('custom light', warm.lightTheme()),
    ('custom dark', warm.darkTheme()),
  ]) {
    testWidgets('tonal card title and subtitle clear AA in $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: D3Card(
              variant: D3CardVariant.tonal,
              title: 'Title',
              subtitle: 'Subtitle',
            ),
          ),
        ),
      );
      final colors = theme.extension<D3TokensExtension>()!.colors;
      final fill = Color.alphaBlend(colors.primaryContainer, colors.surface);
      for (final label in ['Title', 'Subtitle']) {
        final color = tester.widget<Text>(find.text(label)).style!.color!;
        expect(color.a, 1.0, reason: '$label is not faded');
        expect(
          d3ContrastRatio(color, fill),
          greaterThanOrEqualTo(4.5),
          reason: label,
        );
      }
    });
  }
}
