import 'package:eventify/logic.dart';
import 'package:eventify/models.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseModel exp(String id, double amount,
        {bool paid = true, String category = 'Venue'}) =>
    ExpenseModel(
      id: id,
      eventId: 'e1',
      title: 'x$id',
      category: category,
      amount: amount,
      paid: paid,
      date: DateTime(2026, 12, 27),
    );

void main() {
  group('money / budget', () {
    test('hand-computed totals: spent, paid, unpaid, remaining', () {
      // 5000 + 3000 + 2000 = 10000 spent; paid 5000+2000=7000; unpaid 3000
      final expenses = [
        exp('1', 5000),
        exp('2', 3000, paid: false, category: 'Food & Catering'),
        exp('3', 2000, category: 'Food & Catering'),
      ];
      expect(totalSpent(expenses), 10000);
      expect(totalPaid(expenses), 7000);
      expect(totalUnpaid(expenses), 3000);
      // limit 15000 - 10000 = 5000 left
      expect(budgetRemaining(15000, expenses), 5000);
      expect(budgetUsedPercent(15000, expenses), closeTo(0.6667, 0.001));
    });

    test('overspend goes negative, percent clamps to 1', () {
      final expenses = [exp('1', 12000)];
      expect(budgetRemaining(10000, expenses), -2000);
      expect(budgetUsedPercent(10000, expenses), 1.0);
    });

    test('zero limit and empty expenses', () {
      expect(budgetRemaining(0, []), 0);
      expect(budgetUsedPercent(0, [exp('1', 100)]), 0);
      expect(totalSpent([]), 0);
    });

    test('expense by category sums duplicate categories', () {
      final map = expenseByCategory([
        exp('1', 1000, category: 'Venue'),
        exp('2', 500, category: 'Venue'),
        exp('3', 250, category: 'Decoration'),
      ]);
      expect(map['Venue'], 1500);
      expect(map['Decoration'], 250);
    });

    test('delete path reverses exactly once', () {
      final expenses = [exp('1', 4000), exp('2', 1000)];
      expect(budgetRemaining(10000, expenses), 5000);
      expenses.removeWhere((e) => e.id == '1');
      expect(budgetRemaining(10000, expenses), 9000);
    });
  });

  group('guests', () {
    GuestModel g(String id, String rsvp,
            {bool checked = false, int plus = 0}) =>
        GuestModel(
            id: id,
            eventId: 'e1',
            name: 'Guest $id',
            rsvp: rsvp,
            checkedIn: checked,
            plusOnes: plus);

    test('hand-computed guest totals', () {
      final guests = [
        g('1', 'Accepted', checked: true, plus: 2), // 3 people expected
        g('2', 'Accepted', plus: 1), // 2 people
        g('3', 'Declined'),
        g('4', 'Pending'),
        g('5', 'Maybe'),
      ];
      final t = guestTotals(guests);
      expect(t.total, 5);
      expect(t.accepted, 2);
      expect(t.declined, 1);
      expect(t.pending, 1);
      expect(t.maybe, 1);
      expect(t.checkedIn, 1);
      expect(t.expectedPeople, 5);
    });

    test('empty guest list', () {
      final t = guestTotals([]);
      expect(t.total, 0);
      expect(t.expectedPeople, 0);
    });

    test('gift money auto total hand-computed, edit/delete recalc', () {
      // Karim 5000 + Rahim 2000 + no-gift 0 = 7000, 2 givers
      final guests = [
        GuestModel(id: '1', eventId: 'e1', name: 'Karim', giftMoney: 5000),
        GuestModel(id: '2', eventId: 'e1', name: 'Rahim', giftMoney: 2000),
        GuestModel(id: '3', eventId: 'e1', name: 'No Gift'),
      ];
      expect(totalGiftMoney(guests), 7000);
      expect(guestTotals(guests).giftMoneyTotal, 7000);
      expect(guestTotals(guests).giftGivers, 2);
      // Edit Karim 5000 -> 6500 : 6500+2000 = 8500
      guests[0].giftMoney = 6500;
      expect(totalGiftMoney(guests), 8500);
      // Delete Rahim: only 6500 left
      guests.removeWhere((x) => x.id == '2');
      expect(totalGiftMoney(guests), 6500);
      expect(totalGiftMoney([]), 0);
      // CSV carries per-guest gift + total row
      final csv = guestsToCsv(guests, (_) => 'Wedding');
      expect(csv, contains('Gift Money'));
      expect(csv, contains('6500.00'));
      expect(csv, contains('Total gift money'));
    });

    test('total card example: 5 guests, 3 money, 2 gift', () {
      final guests = [
        GuestModel(id: '1', eventId: 'e1', name: 'A', giftMoney: 2000),
        GuestModel(id: '2', eventId: 'e1', name: 'B', giftMoney: 1000),
        GuestModel(id: '3', eventId: 'e1', name: 'C', giftMoney: 500),
        GuestModel(id: '4', eventId: 'e1', name: 'D', giftItem: 'Glass'),
        GuestModel(id: '5', eventId: 'e1', name: 'E', giftItem: 'Plate set'),
      ];
      final t = guestTotals(guests);
      expect(t.total, 5);
      expect(t.giftGivers, 3);
      expect(t.giftMoneyTotal, 3500);
      expect(t.giftItemCount, 2);
    });

    test('gift item glass: money total + item list hand-computed', () {
      // 1st guest 2000 taka, 2nd guest glass, 3rd nothing
      final guests = [
        GuestModel(id: '1', eventId: 'e1', name: 'Karim', giftMoney: 2000),
        GuestModel(id: '2', eventId: 'e1', name: 'Rahim', giftItem: 'Glass'),
        GuestModel(id: '3', eventId: 'e1', name: 'No Gift'),
      ];
      expect(totalGiftMoney(guests), 2000);
      expect(guestTotals(guests).giftGivers, 1);
      expect(guestTotals(guests).giftItemCount, 1);
      expect(giftItemGuests(guests).single.name, 'Rahim');
      expect(giftItemGuests(guests).single.giftItem, 'Glass');
      // Edit item away, add another
      guests[1].giftItem = '';
      guests[2].giftItem = 'Plate set';
      expect(guestTotals(guests).giftItemCount, 1);
      expect(giftItemGuests(guests).single.giftItem, 'Plate set');
      // CSV carries item + money total
      final csv = guestsToCsv(guests, (_) => 'Wedding');
      expect(csv, contains('Gift Item'));
      expect(csv, contains('Plate set'));
      expect(csv, contains('2000.00'));
      // Old record without giftItem loads as ''
      final old = GuestModel.fromMap({'id': 'o', 'eventId': 'e1', 'name': 'Old'});
      expect(old.giftItem, '');
      expect(old.toMap()['giftItem'], '');
    });

    test('guest age/blood group/contact: parse, old defaults, CSV', () {
      expect(parseAgeInput('25'), 25);
      expect(parseAgeInput('২৫'), 25);
      expect(parseAgeInput(''), 0);
      expect(parseAgeInput('abc'), isNull);
      expect(parseAgeInput('-1'), isNull);
      expect(parseAgeInput('200'), isNull);
      final g = GuestModel(
        id: '1',
        eventId: 'e1',
        name: 'Karim',
        address: 'Mirpur',
        age: 25,
        bloodGroup: 'B+',
        phone: '01712345678',
        giftMoney: 2000,
      );
      final roundTrip = GuestModel.fromMap(g.toMap());
      expect(roundTrip.address, 'Mirpur');
      expect(roundTrip.age, 25);
      expect(roundTrip.bloodGroup, 'B+');
      expect(roundTrip.phone, '01712345678');
      // Old record without age/bloodGroup loads as 0 / ''
      final old = GuestModel.fromMap({'id': 'o', 'eventId': 'e1', 'name': 'Old'});
      expect(old.address, '');
      expect(old.age, 0);
      expect(old.bloodGroup, '');
      final csv = guestsToCsv([g], (_) => 'Wedding');
      expect(csv, contains('Age'));
      expect(csv, contains('Blood Group'));
      expect(csv, contains('Contact'));
      expect(csv, contains('Address'));
      expect(csv, contains('Karim,Mirpur,25,B+,Wedding,01712345678'));
      expect(csv, contains('2000.00'));
    });

    test('parseMoneyInput English/Bangla/invalid', () {
      expect(parseMoneyInput('500'), 500);
      expect(parseMoneyInput('৫০০'), 500);
      expect(parseMoneyInput('1,500'), 1500);
      expect(parseMoneyInput(''), isNull);
      expect(parseMoneyInput('abc'), isNull);
      expect(parseMoneyInput('-5'), isNull);
    });

    test('old v1 guest record without giftMoney loads as 0', () {
      final g = GuestModel.fromMap(
          {'id': 'old', 'eventId': 'e1', 'name': 'Old Guest'});
      expect(g.giftMoney, 0);
      expect(g.toMap()['giftMoney'], 0);
    });

    test('CSV escapes commas and quotes', () {
      final csv = guestsToCsv([
        GuestModel(
            id: '1',
            eventId: 'e1',
            name: 'Rahim, "Jr"',
            rsvp: 'Accepted',
            plusOnes: 1),
      ], (_) => 'Wedding, Dhaka');
      expect(csv, contains('"Rahim, ""Jr"""'));
      expect(csv, contains('"Wedding, Dhaka"'));
      expect(csv.split('\n').length, 3); // header + guest + total row
    });
  });

  group('tasks', () {
    TaskModel t(String id, bool done) => TaskModel(
        id: id,
        eventId: 'e1',
        title: 'Task $id',
        deadline: DateTime(2026, 12, 30),
        done: done);

    test('task progress hand-computed', () {
      expect(taskProgress([t('1', true), t('2', false), t('3', true), t('4', false)]), 0.5);
      expect(taskProgress([t('1', true)]), 1.0);
      expect(taskProgress([]), 0);
    });
  });

  group('events / countdown', () {
    EventModel e(String id, DateTime date,
            {bool archived = false, String status = 'Upcoming'}) =>
        EventModel(
            id: id,
            ownerEmail: 'a@b.com',
            title: 'Event $id',
            date: date,
            archived: archived,
            status: status);

    test('daysUntil boundaries', () {
      final now = DateTime(2026, 12, 27, 23, 59);
      expect(daysUntil(DateTime(2026, 12, 27, 1), now: now), 0);
      expect(daysUntil(DateTime(2026, 12, 28), now: now), 1);
      expect(daysUntil(DateTime(2026, 12, 26), now: now), -1);
      expect(daysUntil(DateTime(2027, 1, 6), now: now), 10);
    });

    test('next event skips archived/cancelled/past, picks earliest', () {
      final now = DateTime(2026, 12, 27);
      final events = [
        e('past', DateTime(2026, 12, 20)),
        e('arch', DateTime(2026, 12, 28), archived: true),
        e('cancel', DateTime(2026, 12, 29), status: 'Cancelled'),
        e('later', DateTime(2027, 1, 10)),
        e('soon', DateTime(2026, 12, 30)),
      ];
      expect(nextEvent(events, now: now)?.id, 'soon');
      expect(upcomingEvents(events, now: now).length, 2);
    });

    test('12 event categories exist', () {
      expect(eventCategories.length, 12);
      expect(eventCategories.toSet().length, 12);
    });
  });

  test('email validation', () {
    expect(isValidEmail('rakib@example.com'), isTrue);
    expect(isValidEmail('not-an-email'), isFalse);
    expect(isValidEmail('a@b'), isFalse);
  });
}
