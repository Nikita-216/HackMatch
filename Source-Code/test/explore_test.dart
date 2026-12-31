import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/models/hackathon.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/screens/add_hackathon_sheet.dart';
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

  Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition,
  ) async {
    for (var i = 0; i < 80; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      if (condition()) {
        await tester.pumpAndSettle();
        return;
      }
    }
    await tester.pumpAndSettle();
  }

  test('hackathon CRUD and filters persist cleanly in SQLite', () async {
    final initialCount = store.hackathons.length;

    const custom = Hackathon(
      id: 'hack_custom_1',
      title: 'OpenSource Campus Jam',
      organizer: 'FOSS Club',
      mode: 'online',
      location: 'Online',
      registrationDeadline: '2027-04-01',
      startDate: '2027-04-05',
      endDate: '2027-04-07',
      prizePool: '₹25,000',
      tracks: ['Open Source', 'Mobile'],
      description: 'Contribute to student tools.',
      registrationStatus: 'interested',
      isCustom: true,
      createdAt: '2026-12-31T12:00:00.000Z',
    );

    await store.addHackathon(custom);
    expect(store.hackathons.length, equals(initialCount + 1));

    await store.toggleHackathonBookmark(custom.id);
    await store.updateHackathonRegistration(custom.id, 'registered');
    await store.updateHackathonNotes(custom.id, '  Team sync at 7pm  ');
    await store.updateHackathon(
      store.hackathonById(custom.id)!.copyWith(prizePool: '₹40,000'),
    );

    final reloaded = await HackMatchRepository(dbHelper).loadAll();
    final saved = reloaded.hackathons.firstWhere((h) => h.id == custom.id);
    expect(saved.isBookmarked, isTrue);
    expect(saved.registrationStatus, equals('registered'));
    expect(saved.userNotes, equals('Team sync at 7pm'));
    expect(saved.prizePool, equals('₹40,000'));

    expect(store.filterHackathons(query: 'FOSS'), hasLength(1));
    expect(
      store.filterHackathons(mode: 'online', bookmarkedOnly: true).map((h) => h.id),
      contains(custom.id),
    );
    expect(store.filterHackathons(track: 'Open Source'), hasLength(1));
    expect(store.filterHackathons(query: 'nonexistent-xyz'), isEmpty);

    await store.deleteHackathon(custom.id);
    expect(store.hackathonById(custom.id), isNull);
    expect(store.hackathons.length, equals(initialCount));
  });

  testWidgets('Explore search, filters, clear action, and bookmark toggle work', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('6 events found'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'GreenTech');
    await tester.pumpAndSettle();
    expect(find.text('1 event found'), findsOneWidget);
    expect(find.text('GreenTech Hack Coimbatore'), findsOneWidget);

    await tester.tap(find.byTooltip('Bookmark event'));
    await waitUntil(
      tester,
      () => store.hackathonById('hack_03')?.isBookmarked == true,
    );
    expect(store.hackathonById('hack_03')!.isBookmarked, isTrue);

    await tester.enterText(find.byType(SearchBar), 'zzz-no-match');
    await tester.pumpAndSettle();
    expect(find.text('No matching hackathons'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('6 events found'), findsOneWidget);
  });

  testWidgets('Hackathon detail screen updates registration status and notes', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('BuildWithAI Student Jam'));
    await tester.pumpAndSettle();

    expect(find.text('Event Details'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Registered'));
    await waitUntil(
      tester,
      () => store.hackathonById('hack_02')?.registrationStatus == 'registered',
    );
    expect(store.hackathonById('hack_02')!.registrationStatus, equals('registered'));

    await tester.scrollUntilVisible(
      find.text('Save Notes'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final notesField = find.byType(TextField).last;
    await tester.ensureVisible(notesField);
    await tester.enterText(notesField, 'Bring accessibility prototype');
    final saveButton = find.text('Save Notes');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await waitUntil(
      tester,
      () => store.hackathonById('hack_02')?.userNotes == 'Bring accessibility prototype',
    );
    expect(store.hackathonById('hack_02')!.userNotes, equals('Bring accessibility prototype'));
  });

  testWidgets('AddHackathonSheet validates required fields and persists custom event', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Event'));
    await tester.pumpAndSettle();

    final sheetScrollable = find
        .descendant(
          of: find.byType(AddHackathonSheet),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      find.text('Save Hackathon'),
      250,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.text('Save Hackathon'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.text('Enter an organizer'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Event title *'),
      'NightOwl Flutter Hack',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Organizer *'),
      'Mobile Guild',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tracks (comma-separated)'),
      'Flutter, UI/UX',
    );
    await tester.scrollUntilVisible(
      find.text('Save Hackathon'),
      250,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.text('Save Hackathon'));
    await waitUntil(
      tester,
      () => store.hackathons.length == 7,
    );

    expect(find.text('7 events found'), findsOneWidget);
    expect(store.filterHackathons(query: 'NightOwl'), hasLength(1));
  });
}
