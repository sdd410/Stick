import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/theme.dart';

void main() {
  test('selected chips are lime with a dark label, never teal', () {
    final chips = stickTheme().chipTheme;
    expect(chips.selectedColor, StickColors.lime);
    expect(chips.showCheckmark, isFalse);
    final label = chips.labelStyle!.color!;
    expect(
      WidgetStateProperty.resolveAs<Color?>(label, {WidgetState.selected}),
      StickColors.bg,
    );
    expect(
      WidgetStateProperty.resolveAs<Color?>(label, <WidgetState>{}),
      StickColors.chipText,
    );
  });

  testWidgets('a ChoiceChip picks up the lime theme', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: stickTheme(),
        home: Scaffold(
          body: ChoiceChip(
            label: const Text('Read'),
            selected: true,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final text = t.widget<DefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Read'),
            matching: find.byType(DefaultTextStyle),
          )
          .first,
    );
    expect(text.style.color, StickColors.bg);
  });
}
