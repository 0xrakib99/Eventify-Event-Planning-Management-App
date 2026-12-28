import 'dart:io';

import 'package:eventify/models.dart';
import 'package:eventify/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory dir;
  late Box box;
  late AppController c;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('eventify_test');
    Hive.init(dir.path);
    box = await Hive.openBox('eventify_test_${DateTime.now().microsecondsSinceEpoch}');
    c = AppController();
    await c.init(box);
  });

  tearDown(() async {
    await box.close();
    await dir.delete(recursive: true);
  });

  test('auth: register, duplicate, wrong password, login, reset, logout',
      () async {
    expect(c.register('Rakib', 'rakib@test.com', '01700000000', 'secret1'),
        isNull);
    expect(c.isLoggedIn, isTrue);
    c.logout();
    expect(c.isLoggedIn, isFalse);
    expect(c.register('Rakib', 'rakib@test.com', '', 'secret1'),
        contains('already exists'));
    expect(c.login('rakib@test.com', 'wrong-pass'), contains('Wrong'));
    expect(c.login('nobody@test.com', 'secret1'), contains('No account'));
    expect(c.login('rakib@test.com', 'secret1'), isNull);
    c.logout();
    // Forgot password: wrong phone rejected, right phone resets.
    expect(c.resetPassword('rakib@test.com', '01999999999', 'newpass1'),
        contains('Phone'));
    expect(c.resetPassword('rakib@test.com', '01700000000', 'newpass1'),
        isNull);
    expect(c.login('rakib@test.com', 'secret1'), contains('Wrong'));
    expect(c.login('rakib@test.com', 'newpass1'), isNull);
    // Password is never stored in plain text.
    expect(c.currentUser.value!.passwordHash, isNot(contains('newpass1')));
  });

  test('CRUD: event duplicate/archive/delete cascades', () async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    final e = EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Wedding',
      category: 'Wedding',
      date: DateTime.now().add(const Duration(days: 10)),
      budgetLimit: 100000,
    );
    c.addEvent(e);
    c.addGuest(GuestModel(id: 'g1', eventId: 'e1', name: 'Guest One'));
    c.addExpense(ExpenseModel(
        id: 'x1',
        eventId: 'e1',
        title: 'Hall',
        amount: 20000,
        date: DateTime.now()));
    c.addTask(TaskModel(
        id: 't1',
        eventId: 'e1',
        title: 'Book hall',
        deadline: DateTime.now().add(const Duration(days: 2))));
    expect(c.myEvents.length, 1);
    expect(c.myGuests.length, 1);

    final copy = c.duplicateEvent(e);
    expect(copy.title, contains('(Copy)'));
    expect(c.myEvents.length, 2);

    c.setArchived(copy, true);
    expect(c.activeEvents.length, 1);

    // Edit guest/expense/task
    final g = c.guests.first..rsvp = 'Accepted';
    c.updateGuest(g);
    expect(c.guestsOf('e1').first.rsvp, 'Accepted');
    c.toggleCheckIn(c.guests.first);
    expect(c.guests.first.checkedIn, isTrue);
    c.toggleTask(c.tasks.first);
    expect(c.tasks.first.done, isTrue);

    // Vendor CRUD
    c.addVendor(VendorModel(
        id: 'v1', ownerEmail: c.myEmail, name: 'Dhaka Catering'));
    expect(c.myVendors.length, 1);
    c.deleteVendor('v1');
    expect(c.myVendors.length, 0);

    // Delete event cascades to guests/expenses/tasks
    c.deleteEvent('e1');
    expect(c.guestsOf('e1'), isEmpty);
    expect(c.expensesOf('e1'), isEmpty);
    expect(c.tasksOf('e1'), isEmpty);
    expect(c.myEvents.length, 1); // archived copy remains
  });

  test('persistence: data survives controller re-init from same box',
      () async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e9',
      ownerEmail: c.myEmail,
      title: 'Birthday',
      date: DateTime.now().add(const Duration(days: 5)),
    ));
    c.setLanguage('bn');
    c.setDark(true);
    c.setCurrency('USD');
    // Give Hive writes a moment to land.
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final c2 = AppController();
    await c2.init(box);
    expect(c2.isLoggedIn, isTrue); // session restored
    expect(c2.myEvents.single.title, 'Birthday');
    expect(c2.darkMode.value, isTrue);
    expect(c2.currency.value, 'USD');
  });

  test('owner isolation: other user does not see my events', () async {
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Private Party',
      date: DateTime.now().add(const Duration(days: 3)),
    ));
    c.logout();
    c.register('Other', 'other@test.com', '018', 'secret2');
    expect(c.myEvents, isEmpty);
    expect(c.myGuests, isEmpty);
  });

  test('auth bypass: fresh guest user, existing account auto-session',
      () async {
    // Fresh install (setUp init): local guest, already "signed in".
    expect(c.isLoggedIn, isTrue);
    expect(c.myEmail, 'local@eventify.app');
    // Existing account: after logout + restart init, data is visible
    // again without any login.
    c.register('Rakib', 'rakib@test.com', '017', 'secret1');
    c.addEvent(EventModel(
      id: 'e1',
      ownerEmail: c.myEmail,
      title: 'Sister Wedding',
      date: DateTime.now().add(const Duration(days: 20)),
    ));
    c.logout();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final c2 = AppController();
    await c2.init(box);
    expect(c2.isLoggedIn, isTrue);
    expect(c2.currentUser.value!.email, 'rakib@test.com');
    expect(c2.myEvents.single.title, 'Sister Wedding');
  });
}
