import 'models.dart';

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
  const GuestTotals({
    required this.total,
    required this.accepted,
    required this.declined,
    required this.pending,
    required this.maybe,
    required this.checkedIn,
    required this.expectedPeople,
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
    'Name,Event,Phone,Email,Group,RSVP,Checked In,Plus Ones'
  ];
  for (final g in guests) {
    rows.add([
      csvEscape(g.name),
      csvEscape(eventTitle(g.eventId)),
      csvEscape(g.phone),
      csvEscape(g.email),
      csvEscape(g.group),
      csvEscape(g.rsvp),
      g.checkedIn ? 'Yes' : 'No',
      g.plusOnes.toString(),
    ].join(','));
  }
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
