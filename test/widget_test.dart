import 'dart:io';

import 'package:eventify/core.dart';
import 'package:eventify/main.dart';
import 'package:eventify/models.dart';
import 'package:eventify/screens_auth.dart';
import 'package:eventify/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory dir;
  late Box box;
  late AppController c;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('eventify_widget');
    Hive.init(dir.path);
    box = await Hive.openBox(
      'eventify_widget_${DateTime.now().microsecondsSinceEpoch}',
    );
    Get.reset();
    c = Get.put(AppController(), permanent: true);
    await c.init(box);
    c.setLanguage('en');
  });

  tearDown(() async {
    // Hive writes started inside the fake-async test zone can block
    // box.close(); never let teardown hang the suite.
    try {
      await box.close().timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> dragList(
    WidgetTester tester,
    double dy, {
    bool last = false,
  }) async {
    final finder = last
        ? find.byType(ListView).last
        : find.byType(ListView).first;
    await tester.drag(finder, Offset(0, dy));
    await settle(tester);
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const EventifyApp());
    await settle(tester);
  }

  testWidgets('auth flow: register through real form lands on dashboard', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('WELCOME BACK!'), findsOneWidget);
    expect(find.byKey(const Key('auth-diagonal')), findsOneWidget);
    expect(find.text("Don't have an account?"), findsOneWidget);
    await tester.tap(find.byKey(const Key('auth-switch-signup')));
    await settle(tester);
    // Underline fields: labels sit above the field, enter by order.
    await tester.enterText(find.byType(TextFormField).at(0), 'Rakib');
    await tester.enterText(find.byType(TextFormField).at(1), 'rakib@test.com');
    await tester.enterText(find.byType(TextFormField).at(3), 'secret1');
    await tester.enterText(find.byType(TextFormField).at(4), 'secret1');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await settle(tester);
    expect(find.textContaining('Hello, Rakib'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'login: whole-screen red diagonal, language pill top-right switches',
    (tester) async {
      await pumpApp(tester);
      expect(find.text('WELCOME BACK!'), findsOneWidget);
      // Whole screen: diagonal fills every edge, no card/margins.
      expect(find.byKey(const Key('login-card')), findsNothing);
      final diagonal = tester.getRect(find.byKey(const Key('auth-diagonal')));
      expect(diagonal.left, 0);
      expect(diagonal.top, 0);
      expect(diagonal.width, 360);
      expect(diagonal.height, 1000);
      // Exactly one language switch, in the top-right corner.
      expect(find.byKey(const Key('login-language-pill')), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('বাংলা'), findsOneWidget);
      // Text only: no globe/language icon in the pill.
      expect(find.byIcon(Icons.language), findsNothing);
      // Top logo icon removed; entrance animation present.
      expect(find.byIcon(Icons.event_available), findsNothing);
      expect(find.byType(LoginEntrance), findsWidgets);
      final pill = tester.getRect(find.byKey(const Key('login-language-pill')));
      expect(pill.top, lessThan(80));
      expect(pill.right, greaterThan(300));
      // Tap Bangla: whole login page switches.
      await tester.tap(find.byKey(const Key('login-language-bn')));
      await settle(tester);
      expect(find.text('আবার স্বাগতম!'), findsOneWidget);
      expect(find.text('লগইন'), findsWidgets);
      expect(find.text('WELCOME BACK!'), findsNothing);
      // Tap English: back again, choice persisted in the store.
      await tester.tap(find.byKey(const Key('login-language-en')));
      await settle(tester);
      expect(find.text('WELCOME BACK!'), findsOneWidget);
      expect(box.get('lang'), 'en');
      // Reference design: no tabs; Sign Up link shows signup, Login returns.
      expect(find.byKey(const Key('auth-tabs')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('auth-switch-signup')));
      await tester.tap(find.byKey(const Key('auth-switch-signup')));
      await settle(tester);
      expect(find.text('WELCOME!'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('auth-switch-login')));
      await tester.tap(find.byKey(const Key('auth-switch-login')));
      await settle(tester);
      expect(find.text('WELCOME BACK!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tap-through: bottom nav, quick actions, forms save minimal', (
    tester,
  ) async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(
      EventModel(
        id: 'e1',
        ownerEmail: c.myEmail,
        title: 'Sister Wedding',
        category: 'Wedding',
        date: DateTime.now().add(const Duration(days: 20)),
        budgetLimit: 200000,
        venue: 'Dhaka',
      ),
    );
    await pumpApp(tester);
    expect(find.textContaining('Hello, Rakib'), findsOneWidget);
    expect(find.text('Sister Wedding'), findsWidgets);

    // Bottom nav: Events -> Guests -> Budget -> Profile -> Home
    await tester.tap(find.text('Events').last);
    await settle(tester);
    expect(find.text('Search events'), findsOneWidget);
    await tester.tap(find.text('Guests').last);
    await settle(tester);
    expect(find.text('Add Guest'), findsOneWidget);
    expect(find.text('Search guests'), findsNothing);
    expect(find.textContaining('Total gift money'), findsNothing);
    await tester.tap(find.text('Budget').last);
    await settle(tester);
    expect(find.text('Budget Left'), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await settle(tester);
    expect(find.text('rakib@test.com'), findsOneWidget);
    // Duplicate guard: Profile keeps only Settings (features live on Home)
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Tasks'), findsNothing);
    expect(find.text('Calendar'), findsNothing);
    expect(find.text('Invitations'), findsNothing);
    expect(find.text('Vendors'), findsNothing);
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Privacy Policy'), findsNothing);
    await tester.tap(find.text('Home').last);
    await settle(tester);

    // Quick action: Tasks opens, back works
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('Tasks').first);
    await tester.tap(find.text('Tasks').first);
    await settle(tester);
    expect(find.text('No tasks yet'), findsOneWidget);
    // Add task through real form (minimal: title only)
    await tester.tap(find.text('Add Task'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task title'),
      'Book photographer',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Book photographer'), findsOneWidget);
    expect(c.myTasks.length, 1);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Calendar month/week/day toggle
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('Calendar').first);
    await tester.tap(find.text('Calendar').first);
    await settle(tester);
    await tester.tap(find.text('Week'));
    await settle(tester);
    await tester.tap(find.text('Day'));
    await settle(tester);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Invitations preview + copy button exists
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('Invitations').first);
    await tester.tap(find.text('Invitations').first);
    await settle(tester);
    expect(find.text('You are invited!'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Vendors, add vendor minimal
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('Vendors').first);
    await tester.tap(find.text('Vendors').first);
    await settle(tester);
    await tester.tap(find.text('Add Vendor'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Vendor name'),
      'Dhaka Catering',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Dhaka Catering'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Reports charts + export buttons
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('Reports').first);
    await tester.tap(find.text('Reports').first);
    await settle(tester);
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // New Event minimal form save (title only)
    await dragList(tester, -350);
    await tester.ensureVisible(find.text('New Event').first);
    await tester.tap(find.text('New Event').first);
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Event title'),
      'Office Picnic',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(c.myEvents.length, 2);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'event detail buttons: add guest/expense via detail, settings toggle language+theme',
    (tester) async {
      c.register('Rakib', 'rakib@test.com', '017', 'secret1');
      c.addEvent(
        EventModel(
          id: 'e1',
          ownerEmail: c.myEmail,
          title: 'Sister Wedding',
          category: 'Wedding',
          date: DateTime.now().add(const Duration(days: 20)),
          budgetLimit: 200000,
        ),
      );
      await pumpApp(tester);

      // Open event detail from dashboard card
      await tester.ensureVisible(find.text('Sister Wedding').first);
      await tester.tap(find.text('Sister Wedding').first);
      await settle(tester);
      expect(find.text('Event Details'), findsOneWidget);

      // Add guest minimal
      await tester.ensureVisible(find.text('Add Guest'));
      await tester.tap(find.text('Add Guest'));
      await settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Guest name'),
        'Uncle Karim',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Address (optional)'),
        'Mirpur, Dhaka',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Gift money (optional)'),
        '৫০০০',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Gift item (optional, e.g. Glass)'),
        'Glass',
      );
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(c.myGuests.length, 1);
      expect(c.myGuests.first.giftMoney, 5000);
      expect(c.myGuests.first.giftItem, 'Glass');
      expect(find.textContaining('Glass'), findsWidgets);
      // Tap guest name in list -> Guest Details
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await dragList(tester, -300);
      await tester.ensureVisible(find.text('Uncle Karim').first);
      await settle(tester);
      await tester.tap(find.text('Uncle Karim').first);
      await settle(tester);
      expect(find.text('Guest Details'), findsOneWidget);
      // Details only: name, address, contact, blood group — nothing else
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Address'), findsOneWidget);
      expect(find.text('Mirpur, Dhaka'), findsOneWidget);
      expect(find.text('Contact'), findsOneWidget);
      expect(find.text('Blood group'), findsOneWidget);
      for (final absent in [
        'Age',
        'Event',
        'Email',
        'Group',
        'RSVP',
        'Plus ones',
        'Checked in',
        'Gift money',
        'Gift item',
        'Glass',
      ]) {
        expect(find.text(absent), findsNothing, reason: absent);
      }
      expect(find.textContaining('5,000'), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      // Edit from details: address, blood group, contact
      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Address (optional)'),
        'Uttara, Dhaka',
      );
      await tester.ensureVisible(find.text('Not given'));
      await tester.tap(find.text('Not given'));
      await settle(tester);
      await tester.tap(find.text('B+').last);
      await settle(tester);
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'Contact (Phone)'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contact (Phone)'),
        '01712345678',
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(c.myGuests.first.address, 'Uttara, Dhaka');
      expect(c.myGuests.first.bloodGroup, 'B+');
      expect(c.myGuests.first.phone, '01712345678');
      expect(c.myGuests.first.giftMoney, 5000); // gift data preserved
      expect(find.text('Guest Details'), findsOneWidget);
      expect(find.text('Uttara, Dhaka'), findsOneWidget);
      expect(find.text('B+'), findsOneWidget);
      expect(find.text('01712345678'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pageBack();
      await settle(tester);
      // Event screen: guest gave what/how much + total auto count
      await tester.ensureVisible(find.text('Guest gifts'));
      await settle(tester);
      expect(find.text('Guest gifts'), findsOneWidget);
      expect(find.text('Total amount'), findsOneWidget);
      expect(find.text('Total gift money'), findsOneWidget);
      expect(find.textContaining('Gave:'), findsWidgets);
      expect(find.textContaining('Glass'), findsWidgets);
      expect(find.textContaining('5,000'), findsWidgets);
      // No duplicate gift-items card
      expect(find.text('Gift items'), findsNothing);

      // Add expense minimal (title + amount)
      await dragList(tester, -300, last: true);
      await tester.ensureVisible(find.text('Add Expense'));
      await tester.tap(find.text('Add Expense'));
      await settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Expense title'),
        'Hall booking',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'),
        '50000',
      );
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(c.myExpenses.length, 1);
      expect(
        find.textContaining('150,000'),
        findsWidgets,
      ); // 200000-50000 BD grouping or 150,000
      await tester.pageBack();
      await settle(tester);

      // Profile -> Settings: switch Bangla + Dark, leave and return
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.tap(find.text('Profile').last);
      await settle(tester);
      await dragList(tester, -300);
      await tester.ensureVisible(find.text('Settings'));
      await tester.tap(find.text('Settings'));
      await settle(tester);
      // Duplicate guard: Logout/Version live on Profile only
      expect(find.text('Logout'), findsNothing);
      expect(find.textContaining('Version 1.0.0'), findsNothing);
      expect(find.text('Privacy Policy'), findsOneWidget);
      await tester.tap(find.text('বাংলা'));
      await settle(tester);
      expect(langRx.value, 'bn');
      await tester.tap(find.text('ডার্ক'));
      await settle(tester);
      expect(c.darkMode.value, isTrue);
      await tester.pageBack();
      await settle(tester);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(tester.takeException(), isNull);
      // Restore for other tests
      c.setLanguage('en');
      c.setDark(false);
    },
  );
}
