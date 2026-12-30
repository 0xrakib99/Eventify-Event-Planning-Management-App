import 'dart:io';

import 'package:eventify/core.dart';
import 'package:eventify/main.dart';
import 'package:eventify/models.dart';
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
    c.setHideAmounts(false);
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

  testWidgets('auth bypass: fresh install opens Home, no login/signup',
      (tester) async {
    await pumpApp(tester);
    // Splash -> Home directly: dashboard, bottom nav, no auth screen.
    expect(find.byKey(const Key('wedding-hero')), findsOneWidget);
    expect(find.byKey(const Key('wedding-budget')), findsOneWidget);
    expect(find.byKey(const Key('wedding-counts')), findsNothing); // v24: home count card removed
    expect(find.text('EVENTIFY'), findsOneWidget);
    expect(find.text('COUNTS'), findsNothing);
    // Quick actions: one popup button, grid labels hidden until tapped
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.byKey(const Key('quick-actions-popup')), findsOneWidget);
    expect(find.text('Tasks'), findsNothing);
    expect(find.text('Reports'), findsNothing);
    await tester.tap(find.byKey(const Key('quick-actions-popup')));
    await settle(tester);
    for (final label in [
      'New Event',
      'Add Guest',
      'Add Expense',
      'Tasks',
      'Calendar',
      'Invitations',
      'Vendors',
      'Reports',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.text('Tasks'), findsNothing);
    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('Sign Up'), findsNothing);
    expect(find.text('Login'), findsNothing);
    expect(find.byKey(const Key('login-language-pill')), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Events'), findsOneWidget);
    expect(find.text('Guests'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    // Profile is not in the bottom nav (no duplicate); it is the
    // appbar icon beside notifications on Home.
    expect(find.text('Profile'), findsNothing);
    expect(find.byKey(const Key('profile-appbar-button')), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    // Profile has no Logout button while auth is bypassed.
    await tester.tap(find.byKey(const Key('profile-appbar-button')));
    await settle(tester);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Logout'), findsNothing);
    expect(find.textContaining('Version 1.0.0+24'), findsOneWidget);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('auth bypass: existing account data visible without login',
      (tester) async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Sister Wedding',
      date: DateTime.now().add(const Duration(days: 20)),
    ));
    c.logout();
    expect(c.isLoggedIn, isFalse);
    // Simulate app restart: init runs again and bypasses auth.
    final c2 = AppController();
    await c2.init(box);
    Get.delete<AppController>(force: true);
    Get.put<AppController>(c2, permanent: true);
    await pumpApp(tester);
    expect(find.byKey(const Key('wedding-hero')), findsOneWidget);
    expect(find.text('Sister Wedding'), findsWidgets);
    expect(find.text('Welcome back'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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
    expect(find.byKey(const Key('wedding-hero')), findsOneWidget);
    expect(find.text('Sister Wedding'), findsWidgets);

    Future<void> openQuick(String label) async {
      await dragList(tester, -350);
      await tester.ensureVisible(
          find.byKey(const Key('quick-actions-popup')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('quick-actions-popup')));
      await settle(tester);
      await tester.tap(find.text(label).last);
      await settle(tester);
    }

    // Bottom nav: Events -> Guests -> Budget -> Home; Profile is the
    // Home appbar icon beside notifications, not a bottom-nav tab.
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
    await tester.tap(find.text('Home').last);
    await settle(tester);
    expect(find.text('Profile'), findsNothing);
    await tester.tap(find.byKey(const Key('profile-appbar-button')));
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
    expect(find.text('Logout'), findsNothing);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Tasks opens, back works
    await openQuick('Tasks');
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
    await openQuick('Calendar');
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
    await openQuick('Invitations');
    expect(find.text('You are invited!'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // Quick action: Vendors, add vendor minimal
    await openQuick('Vendors');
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
    await openQuick('Reports');
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // New Event minimal form save (title only)
    await openQuick('New Event');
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

      // Quick actions live in one popup button on Event Details too:
      // labels hidden until the popup is tapped.
      expect(find.byKey(const Key('event-quick-actions-popup')),
          findsOneWidget);
      expect(find.text('Add Guest'), findsNothing);
      expect(find.text('Add Expense'), findsNothing);
      await tester.ensureVisible(
          find.byKey(const Key('event-quick-actions-popup')));
      await tester.tap(find.byKey(const Key('event-quick-actions-popup')));
      await settle(tester);
      expect(find.text('Add Guest'), findsOneWidget);
      expect(find.text('Add Expense'), findsOneWidget);
      expect(find.text('Add Task'), findsOneWidget);
      expect(find.text('Invitation'), findsOneWidget);
      // Add guest minimal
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
      expect(find.textContaining('Glass'), findsNothing); // row: address only
      expect(find.text('Mirpur, Dhaka'), findsWidgets);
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
      expect(find.byKey(const Key('guest-gift-totals')), findsOneWidget);
      expect(find.text('Total Guests'), findsOneWidget);
      expect(find.text('Money givers'), findsOneWidget);
      expect(find.text('Total amount'), findsOneWidget);
      expect(find.text('Total gifts'), findsOneWidget);
      // 1 guest gave 5000 taka + Glass: total guests 1 beside money
      // givers 1, total 5,000, gifts 1
      expect(
          find.descendant(
              of: find.byKey(const Key('guest-gift-totals')),
              matching: find.text('1')),
          findsNWidgets(3));
      expect(find.textContaining('Gave'), findsNothing); // no 'Gave' under guest name
      // Under guest name only address; amount on the right side of row.
      expect(find.textContaining('Glass'), findsNothing);
      // Gift given -> gift icon box on row right (v23), money -> amount.
      expect(find.byIcon(Icons.card_giftcard), findsOneWidget);
      expect(find.text('Uttara, Dhaka'), findsWidgets);
      expect(find.textContaining('5,000'), findsNWidgets(2)); // total + row right
      // Amount hide option: eye toggle masks amounts, tap again shows.
      await tester.ensureVisible(find.byKey(const Key('amount-hide-toggle')));
      await tester.tap(find.byKey(const Key('amount-hide-toggle')));
      await settle(tester);
      expect(find.textContaining('5,000'), findsNothing);
      expect(find.textContaining('••••'), findsWidgets);
      await tester.tap(find.byKey(const Key('amount-hide-toggle')));
      await settle(tester);
      expect(find.textContaining('5,000'), findsNWidgets(2));
      // No duplicate gift-items card
      expect(find.text('Gift items'), findsNothing);

      // Add expense minimal (title + amount) via the popup button
      await dragList(tester, 600, last: true);
      await tester.ensureVisible(
          find.byKey(const Key('event-quick-actions-popup')));
      await tester.tap(find.byKey(const Key('event-quick-actions-popup')));
      await settle(tester);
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
      await tester.tap(find.byKey(const Key('profile-appbar-button')));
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

  testWidgets(
      'guest count removed, numbered list, money amount/gift box right, popup kept',
      (tester) async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Sister Wedding',
      date: DateTime.now().add(const Duration(days: 20)),
    ));
    c.addGuest(GuestModel(
      id: 'g1',
      eventId: 'e1',
      name: 'Uncle Karim',
      address: 'Mirpur, Dhaka',
      phone: '01712345678',
      bloodGroup: 'B+',
      rsvp: 'Accepted',
      plusOnes: 2,
      giftMoney: 5000,
      giftItem: 'Glass',
    ));
    c.addGuest(GuestModel(
        id: 'g2',
        eventId: 'e1',
        name: 'Aunt Rina',
        address: 'Uttara',
        giftItem: 'Plate set'));
    c.addGuest(GuestModel(
        id: 'g3',
        eventId: 'e1',
        name: 'Cousin Sumon',
        address: 'Banani',
        rsvp: 'Declined'));
    await pumpApp(tester);
    // Home quick actions still one popup button.
    expect(find.byKey(const Key('quick-actions-popup')), findsOneWidget);
    await tester.tap(find.text('Guests').last);
    await settle(tester);
    // Guest count card removed (v20): no counts on Guests screen.
    expect(find.byKey(const Key('guest-counts')), findsNothing);
    expect(find.text('COUNTS'), findsNothing);
    expect(find.text('INVITED'), findsNothing);
    // Numbered list: 1. Name, 2. Name, 3. Name.
    expect(find.text('1. Uncle Karim'), findsOneWidget);
    expect(find.text('2. Aunt Rina'), findsOneWidget);
    expect(find.text('3. Cousin Sumon'), findsOneWidget);
    // List: name, only address under it, amount right — no contact/blood/gift/RSVP.
    expect(find.text('Mirpur, Dhaka'), findsOneWidget);
    expect(find.text('Uttara'), findsOneWidget);
    expect(find.text('01712345678'), findsNothing);
    expect(find.text('B+'), findsNothing);
    expect(find.textContaining('Glass'), findsNothing);
    expect(find.textContaining('Plate set'), findsNothing);
    expect(find.textContaining('5,000'), findsOneWidget); // money right
    // Gift hole gift box: g1 (money+gift) and g2 (gift only) have boxes,
    // g3 (neither) has none.
    expect(find.byIcon(Icons.card_giftcard), findsNWidgets(2));
    expect(find.byKey(const Key('guest-gift-box-g1')), findsOneWidget);
    expect(find.byKey(const Key('guest-gift-box-g2')), findsOneWidget);
    expect(find.byKey(const Key('guest-gift-box-g3')), findsNothing);
    expect(find.text('Accepted'), findsNothing);
    expect(find.text('Declined'), findsNothing);
    // Tap guest -> details still opens.
    await tester.tap(find.text('1. Uncle Karim'));
    await settle(tester);
    expect(find.text('Guest Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v24: home no count card, task edit + delete from Home',
      (tester) async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Sister Wedding',
      date: DateTime.now().add(const Duration(days: 20)),
    ));
    c.addTask(TaskModel(
        id: 't1',
        eventId: 'e1',
        title: 'Book hall',
        deadline: DateTime.now().add(const Duration(days: 2))));
    c.addTask(TaskModel(
        id: 't2',
        eventId: 'e1',
        title: 'Order flowers',
        deadline: DateTime.now().add(const Duration(days: 3))));
    await pumpApp(tester);
    // Home count card removed (v24).
    expect(find.byKey(const Key('wedding-counts')), findsNothing);
    expect(find.text('COUNTS'), findsNothing);
    expect(find.byKey(const Key('wedding-hero')), findsOneWidget);
    expect(find.byKey(const Key('wedding-budget')), findsOneWidget);
    // Pending Tasks on Home: visible edit + delete buttons.
    await dragList(tester, -700);
    await dragList(tester, -700);
    await tester.ensureVisible(find.text('Book hall'));
    await settle(tester);
    expect(find.byKey(const Key('task-edit-t1')), findsOneWidget);
    expect(find.byKey(const Key('task-delete-t1')), findsOneWidget);
    // Edit through the real form.
    await tester.tap(find.byKey(const Key('task-edit-t1')));
    await settle(tester);
    expect(find.text('Edit Task'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Task title'), 'Book big hall');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(c.myTasks.firstWhere((t) => t.id == 't1').title, 'Book big hall');
    expect(find.text('Book big hall'), findsOneWidget);
    // Delete with confirmation.
    await tester.ensureVisible(find.byKey(const Key('task-delete-t2')));
    await tester.tap(find.byKey(const Key('task-delete-t2')));
    await settle(tester);
    expect(find.text('Delete this?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(c.myTasks.length, 1);
    expect(find.text('Order flowers'), findsNothing);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(tester.takeException(), isNull);
  });
}
