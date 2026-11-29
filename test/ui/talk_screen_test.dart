import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stick/services/contact.dart';
import 'package:stick/theme.dart';
import 'package:stick/ui/contact/talk_screen.dart';

void main() {
  Future<void> pump(WidgetTester t, LinkOpener open) => t.pumpWidget(
    MaterialApp(
      theme: stickTheme(),
      home: TalkScreen(
        open: open,
        appVersion: () async => '1.2.0',
        androidVersion: () async => '16',
      ),
    ),
  );

  testWidgets('Send is disabled while the text box is empty', (t) async {
    await pump(t, (_) async => true);
    FilledButton b() => t.widget<FilledButton>(find.byType(FilledButton));
    expect(b().onPressed, isNull);
    await t.enterText(find.byType(TextField), '  ');
    await t.pump();
    expect(b().onPressed, isNull);
    await t.enterText(find.byType(TextField), 'Widgets');
    await t.pump();
    expect(b().onPressed, isNotNull);
  });

  testWidgets('Send opens the mailto link', (t) async {
    final uris = <Uri>[];
    await pump(t, (u) async {
      uris.add(u);
      return true;
    });
    await t.enterText(find.byType(TextField), 'Widgets');
    await t.pump();
    await t.tap(find.text('Send'));
    await t.pumpAndSettle();
    expect(uris, hasLength(1));
    expect(uris.single.scheme, 'mailto');
    expect(
      uris.single.queryParameters['body'],
      'Widgets\n\nStick 1.2.0 · Android 16',
    );
    expect(find.text(feedbackEmail), findsNothing);
  });

  testWidgets('no email app shows the address with Copy', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(t, (_) async => false);
    await t.enterText(find.byType(TextField), 'Widgets');
    await t.pump();
    await t.tap(find.text('Send'));
    await t.pumpAndSettle();
    expect(find.text(feedbackEmail), findsOneWidget);
    await t.tap(find.text('Copy'));
    await t.pump();
    expect(copied, feedbackEmail);
  });

  testWidgets('Instagram row opens the profile', (t) async {
    final uris = <Uri>[];
    await pump(t, (u) async {
      uris.add(u);
      return true;
    });
    await t.tap(find.textContaining('@th3_on3guy'));
    await t.pump();
    expect(uris.single.toString(), instagramUrl);
  });
}
