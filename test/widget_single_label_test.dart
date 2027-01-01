import 'package:d3_ui/d3_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every label a screen reader meets on the page, in order. Lines merged into
/// one stop are joined with " | ", and a value follows as "=value".
Future<List<String>> _read(WidgetTester t, Widget child) async {
  await t.pumpWidget(
    MaterialApp(
      theme: D3AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );
  final out = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.label.isNotEmpty || data.value.isNotEmpty) {
      final label = data.label
          .split('\n')
          .where((line) => line.isNotEmpty)
          .join(' | ');
      out.add(data.value.isEmpty ? label : '$label=${data.value}');
    }
    if (node.mergeAllDescendantsIntoThisNode) return;
    node.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(t.getSemantics(find.byType(Scaffold)));
  return out;
}

void main() {
  group('a label is read once', () {
    void reads(String name, Widget widget, List<String> expected) =>
        testWidgets(
          name,
          (t) async => expect(await _read(t, widget), expected),
        );

    reads('link', D3HyperlinkButton(label: 'Terms', onPressed: () {}), [
      'Terms',
    ]);
    reads('tappable chip', D3Chip(label: 'Meals', onTap: () {}), ['Meals']);
    reads(
      'chip with its own semantics label',
      D3Chip(label: 'Meals', semanticsLabel: 'Filter: meals', onTap: () {}),
      ['Filter: meals'],
    );
    reads('static chip', const D3Chip(label: 'Meals'), ['Meals']);
    reads(
      'card',
      D3Card(
        eyebrow: 'Visit',
        title: 'Roof',
        subtitle: 'Today',
        content: const Text('3 photos'),
        onTap: () {},
      ),
      ['Roof | VISIT | Today | 3 photos'],
    );
    reads(
      'card with its own semantics label',
      D3Card(title: 'Roof', semanticsLabel: 'Roof, complete', onTap: () {}),
      ['Roof, complete'],
    );
    testWidgets('screen Cancel is a button apart from the title', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: D3AppTheme.light(),
          home: D3Screen(
            title: 'Edit',
            leading: D3ScreenLeading.cancel,
            body: const SizedBox(),
          ),
        ),
      );
      expect(
        t.getSemantics(find.text('Cancel')),
        isSemantics(label: 'Cancel', isButton: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel('Edit'), findsOneWidget);
    });
    reads('avatar', const D3Avatar(name: 'Ana Cruz'), ['Ana Cruz']);
    reads(
      'poster card',
      SizedBox(
        width: 150,
        height: 300,
        child: D3PosterCard(
          imageUrl: '',
          title: 'Frieren',
          subtitle: 'TV',
          onTap: () {},
        ),
      ),
      ['Frieren | TV'],
    );
    reads(
      'section header: the trailing label names the button',
      D3SectionHeader(
        label: 'Findings',
        count: 2,
        trailingIcon: Icons.unfold_more,
        trailingSemanticsLabel: 'Expand all',
        onTrailingTap: () {},
      ),
      ['Findings (2)', 'Expand all'],
    );
    reads(
      'section header without a trailing label',
      D3SectionHeader(
        label: 'Visits',
        count: 2,
        trailingIcon: Icons.add,
        onTrailingTap: () {},
      ),
      ['Visits (2)', 'Visits'],
    );
  });

  group('a checkbox or radio is one stop', () {
    testWidgets('checkbox', (t) async {
      bool? value = false;
      final widget = D3Checkbox(
        value: value,
        label: 'Billable',
        onChanged: (v) => value = v,
      );
      expect(await _read(t, widget), ['Billable']);
      final node = t.getSemantics(find.bySemanticsLabel('Billable'));
      expect(node, isSemantics(hasCheckedState: true, hasTapAction: true));
      t.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.tap,
          viewId: t.view.viewId,
          nodeId: node.id,
        ),
      );
      expect(value, isTrue);
    });

    testWidgets('radio', (t) async {
      int? value;
      final widget = D3Radio<int>(
        value: 1,
        groupValue: 2,
        label: 'Monthly',
        onChanged: (v) => value = v,
      );
      expect(await _read(t, widget), ['Monthly']);
      final node = t.getSemantics(find.bySemanticsLabel('Monthly'));
      expect(
        node,
        isSemantics(
          hasCheckedState: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      t.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.tap,
          viewId: t.view.viewId,
          nodeId: node.id,
        ),
      );
      expect(value, 1);
    });
  });

  group('a field reads its label, state and message once', () {
    String all(List<String> read) => read.join(' | ');

    for (final mode in D3DropdownMode.values) {
      testWidgets('dropdown, $mode', (t) async {
        Widget field({String? error}) => D3DropdownField<String, String>(
          label: 'Category',
          isRequired: true,
          mode: mode,
          items: const ['Meals'],
          itemLabel: (s) => s,
          itemValue: (s) => s,
          initialValue: 'Meals',
          helperText: 'Pick one',
          errorText: error,
        );
        // A popup's value is a button of its own, after the label and message.
        List<String> expected(String message) => mode == D3DropdownMode.popup
            ? ['Category, required | $message', 'Meals']
            : ['Category, required | Meals | $message'];
        expect(await _read(t, field()), expected('Pick one'));
        expect(await _read(t, field(error: 'Missing')), expected('Missing'));
      });
    }

    testWidgets('date', (t) async {
      final read = await _read(
        t,
        D3DateField(
          label: 'Date',
          isRequired: true,
          initialValue: DateTime(2027),
          errorText: 'Too late',
        ),
      );
      expect(all(read), 'Date, required | 2027-01-01 | Too late');
    });

    testWidgets('time: the chosen time is the value, a hint is text', (
      t,
    ) async {
      const time = TimeOfDay(hour: 9, minute: 30);
      expect(
        all(
          await _read(
            t,
            const D3TimeField(
              label: 'Start',
              initialValue: time,
              use24h: true,
              helperText: 'Local',
            ),
          ),
        ),
        'Start | Local=09:30',
      );
      expect(
        all(
          await _read(
            t,
            D3TimeField(key: UniqueKey(), label: 'Start', hintText: 'Pick'),
          ),
        ),
        'Start | Pick',
      );
    });

    testWidgets('decimal: the editable itself carries the label', (t) async {
      final read = await _read(
        t,
        const D3DecimalField(
          label: 'Amount',
          isRequired: true,
          initialValue: 12.5,
          errorText: 'Too much',
        ),
      );
      expect(read, ['Amount, required=12.50', 'Too much']);
      expect(
        t.getSemantics(find.bySemanticsLabel('Amount, required')),
        isSemantics(isTextField: true, isEnabled: true),
      );
    });
  });
}
