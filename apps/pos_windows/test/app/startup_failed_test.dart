import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:pos_windows/app/startup_failed.dart';
import 'package:pos_windows/data/encryption/encrypted_connection.dart';
import 'package:pos_windows/data/encryption/protected_key_store.dart';

void main() {
  const button = Key('startup-set-aside');

  testWidgets('a start-up failure shows the reason, not a blank window', (
    tester,
  ) async {
    await tester.pumpWidget(StartupFailedApp(error: StateError('no such vfs')));
    expect(find.byKey(const Key('startup-failed-title')), findsOneWidget);
    expect(find.textContaining('no such vfs'), findsOneWidget);
    expect(find.byKey(button), findsNothing);
  });

  for (final error in <Object>[
    KeyMissing(),
    WrongDatabaseKey(),
    DatabaseUnreadable(),
    KeyUnreadable('x'),
  ]) {
    testWidgets('${error.runtimeType} offers a way out', (tester) async {
      await tester.pumpWidget(
        StartupFailedApp(error: error, setAside: () async => 'there'),
      );
      expect(find.byKey(button), findsOneWidget);
    });
  }

  testWidgets('a build without encryption offers no way round it', (
    tester,
  ) async {
    await tester.pumpWidget(
      StartupFailedApp(
        error: EncryptionUnavailable(),
        setAside: () async => 'there',
      ),
    );
    expect(find.byKey(button), findsNothing);
  });

  testWidgets('nothing moves until it is confirmed, then it says where', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      StartupFailedApp(
        error: WrongDatabaseKey(),
        setAside: () async {
          calls++;
          return 'C:/data/set-aside-1';
        },
      ),
    );
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('startup-set-aside-cancel')));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('startup-set-aside-confirm')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.textContaining('C:/data/set-aside-1'), findsOneWidget);
    expect(find.textContaining('restore from a backup'), findsOneWidget);
    expect(find.byKey(button), findsNothing);
  });

  testWidgets('a move that fails says nothing was moved', (tester) async {
    await tester.pumpWidget(
      StartupFailedApp(
        error: KeyMissing(),
        setAside: () async => throw StateError('locked'),
      ),
    );
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('startup-set-aside-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing was moved'), findsOneWidget);
    expect(find.byKey(button), findsOneWidget);
  });
}
