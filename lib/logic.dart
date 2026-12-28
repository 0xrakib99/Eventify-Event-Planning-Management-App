import 'models.dart';

/// Parses money typed in English or Bangla digits (e.g. ৫০০ or 500).
/// Returns null for empty/invalid/negative input.
double? parseMoneyInput(String input) {
  const bn = '০১২৩৪৫৬৭৮৯';
  var s = input.trim().replaceAll(',', '');
  for (var i = 0; i < bn.length; i++) {
    s = s.replaceAll(bn[i], '$i');
  }
  if (s.isEmpty) return null;
  final value = double.tryParse(s);
  if (value == null || value < 0) return null;
  return value;
}

/// Parses an optional age typed in English or Bangla digits (e.g. ২৫ or 25).
/// Empty input returns 0 (not given); invalid or out-of-range returns null.
int? parseAgeInput(String input) {
  const bn = '০১২৩৪৫৬৭৮৯';
  var s = input.trim();
  for (var i = 0; i < bn.length; i++) {
    s = s.replaceAll(bn[i], '$i');
  }
  if (s.isEmpty) return 0;
  final value = int.tryParse(s);
  if (value == null || value < 0 || value > 150) return null;
  return value;
}

/// Auto total of gift money given by guests.
double totalGiftMoney(List<GuestModel> guests) =>
    guests.fold(0.0, (sum, g) => sum + g.giftMoney);

/// Guests who gave a gift item (glass, plate, etc.), in list order.
List<GuestModel> giftItemGuests(List<GuestModel> guests) =>
    guests.where((g) => g.giftItem.trim().isNotEmpty).toList();

double totalSpent(List<ExpenseModel> expenses) =>
    expenses.fold(0.0, (sum, e) => sum + e.amount);

double totalPaid(List<ExpenseModel> expenses) =>
    expenses.where((e) => e.paid).fold(0.0, (sum, e) => sum + e.amount);

double totalUnpaid(List<ExpenseModel> expenses) =>
    expenses.where((e) => !e.paid).fold(0.0, (sum, e) => sum + e.amount);

/// Remaining budget. Can go negative when overspent (shown honestly in UI).
double budgetRemaining(double limit, List<ExpenseModel> expenses) =>
    limit - totalSpent(expenses);

double budgetUsedPercent(double limit, List<ExpenseModel> expenses) {
  if (limit <= 0) return 0;
  final p = totalSpent(expenses) / limit;
  return p.clamp(0.0, 1.0);
}

Map<String, double> expenseByCategory(List<ExpenseModel> expenses) {
  final map = <String, double>{};
  for (final e in expenses) {
    map[e.category] = (map[e.category] ?? 0) + e.amount;
  }
  return map;
}

class GuestTotals {
  final int total;
  final int accepted;
  final int declined;
  final int pending;
  final int maybe;
  final int checkedIn;
  final int expectedPeople; // accepted guests + their plus-ones
  final double giftMoneyTotal; // auto sum of guest gift money
  final int giftGivers; // guests who gave money (> 0)
  final int giftItemCount; // guests who gave an item
  const GuestTotals({
    required this.total,
    required this.accepted,
    required this.declined,
    required this.pending,
    required this.maybe,
    required this.checkedIn,
    required this.expectedPeople,
    this.giftMoneyTotal = 0,
    this.giftGivers = 0,
    this.giftItemCount = 0,
  });
}

GuestTotals guestTotals(List<GuestModel> guests) {
  var accepted = 0, declined = 0, pending = 0, maybe = 0, checked = 0;
  var expected = 0;
  for (final g in guests) {
    switch (g.rsvp) {
      case 'Accepted':
        accepted++;
        expected += 1 + g.plusOnes;
        break;
      case 'Declined':
        declined++;
        break;
      case 'Maybe':
        maybe++;
        break;
      default:
        pending++;
    }
    if (g.checkedIn) checked++;
  }
  return GuestTotals(
    total: guests.length,
    accepted: accepted,
    declined: declined,
    pending: pending,
    maybe: maybe,
    checkedIn: checked,
    expectedPeople: expected,
    giftMoneyTotal: totalGiftMoney(guests),
    giftGivers: guests.where((g) => g.giftMoney > 0).length,
    giftItemCount: giftItemGuests(guests).length,
  );
}

/// 0.0 - 1.0. Empty task list is 0 (nothing done yet).
double taskProgress(List<TaskModel> tasks) {
  if (tasks.isEmpty) return 0;
  return tasks.where((t) => t.done).length / tasks.length;
}

int daysUntil(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final a = DateTime(n.year, n.month, n.day);
  final b = DateTime(date.year, date.month, date.day);
  return b.difference(a).inDays;
}

List<EventModel> upcomingEvents(List<EventModel> events, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final list = events
      .where((e) =>
          !e.archived &&
          e.status != 'Cancelled' &&
          e.status != 'Completed' &&
          daysUntil(e.date, now: n) >= 0)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return list;
}

EventModel? nextEvent(List<EventModel> events, {DateTime? now}) {
  final up = upcomingEvents(events, now: now);
  return up.isEmpty ? null : up.first;
}

Map<String, int> eventsByCategory(List<EventModel> events) {
  final map = <String, int>{};
  for (final e in events.where((e) => !e.archived)) {
    map[e.category] = (map[e.category] ?? 0) + 1;
  }
  return map;
}

String csvEscape(String value) {
  if (value.contains(',') || value.contains('"') || value.contains('\n')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

String guestsToCsv(List<GuestModel> guests, String Function(String) eventTitle) {
  final rows = <String>[
    'Name,Address,Age,Blood Group,Event,Contact,Email,Group,RSVP,Checked In,Plus Ones,Gift Money,Gift Item'
  ];
  for (final g in guests) {
    rows.add([
      csvEscape(g.name),
      csvEscape(g.address),
      g.age > 0 ? g.age.toString() : '',
      csvEscape(g.bloodGroup),
      csvEscape(eventTitle(g.eventId)),
      csvEscape(g.phone),
      csvEscape(g.email),
      csvEscape(g.group),
      csvEscape(g.rsvp),
      g.checkedIn ? 'Yes' : 'No',
      g.plusOnes.toString(),
      g.giftMoney.toStringAsFixed(2),
      csvEscape(g.giftItem),
    ].join(','));
  }
  rows.add(
      'Total gift money,,,,,,,,,,,${totalGiftMoney(guests).toStringAsFixed(2)},');
  return rows.join('\n');
}

String expensesToCsv(
    List<ExpenseModel> expenses, String Function(String) eventTitle) {
  final rows = <String>[
    'Title,Event,Category,Amount,Payment Method,Paid,Date,Note'
  ];
  for (final e in expenses) {
    rows.add([
      csvEscape(e.title),
      csvEscape(eventTitle(e.eventId)),
      csvEscape(e.category),
      e.amount.toStringAsFixed(2),
      csvEscape(e.paymentMethod),
      e.paid ? 'Yes' : 'No',
      e.date.toIso8601String().substring(0, 10),
      csvEscape(e.note),
    ].join(','));
  }
  return rows.join('\n');
}

bool isValidEmail(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
