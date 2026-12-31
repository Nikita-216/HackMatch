import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;
  late HackMatchStore store;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    store = HackMatchStore(HackMatchRepository(dbHelper));
    await store.initialize();
  });

  tearDown(() async {
    await dbHelper.close();
  });

  testWidgets('renders five-tab navigation shell and live SQLite data', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Teams'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Hi, Aarav'), findsOneWidget);
    expect(find.text('Smart Campus Sprint 2027'), findsWidgets);

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Explore Hackathons'), findsOneWidget);

    await tester.tap(find.text('Teams'));
    await tester.pumpAndSettle();
    expect(find.text('Teams & Matching'), findsOneWidget);
    expect(find.text('ByteBuilders'), findsOneWidget);

    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Tasks & Submissions'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Aarav Nair'), findsOneWidget);
    expect(find.text('Structured Skills (4)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Dark'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(store.themeMode, equals(ThemeMode.dark));
  });
}
