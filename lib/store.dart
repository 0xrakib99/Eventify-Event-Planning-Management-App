import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'core.dart';
import 'logic.dart';
import 'models.dart';

String hashPassword(String email, String password) {
  final bytes = utf8.encode('${email.trim().toLowerCase()}::$password::eventify');
  return sha256.convert(bytes).toString();
}

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tz_data.initializeTimeZones();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: android),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (_) {
      // Notifications are best-effort; in-app notices still work.
    }
  }

  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    try {
      await init();
      if (!_ready) return;
      final scheduled = tz.TZDateTime.from(when, tz.local);
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'eventify_reminders',
            'Eventify Reminders',
            channelDescription: 'Event and task reminders',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Best-effort only.
    }
  }

  static Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }
}

class AppController extends GetxController {
  late Box _box;
  final users = <UserModel>[].obs;
  final events = <EventModel>[].obs;
  final guests = <GuestModel>[].obs;
  final expenses = <ExpenseModel>[].obs;
  final tasks = <TaskModel>[].obs;
  final vendors = <VendorModel>[].obs;
  final notices = <NoticeModel>[].obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final darkMode = false.obs;
  final currency = 'BDT'.obs;
  final notificationsOn = true.obs;

  bool get isLoggedIn => currentUser.value != null;
  String get myEmail => currentUser.value?.email ?? '';

  List<EventModel> get myEvents =>
      events.where((e) => e.ownerEmail == myEmail).toList();
  List<EventModel> get activeEvents =>
      myEvents.where((e) => !e.archived).toList();
  List<GuestModel> get myGuests {
    final ids = myEvents.map((e) => e.id).toSet();
    return guests.where((g) => ids.contains(g.eventId)).toList();
  }

  List<ExpenseModel> get myExpenses {
    final ids = myEvents.map((e) => e.id).toSet();
    return expenses.where((e) => ids.contains(e.eventId)).toList();
  }

  List<TaskModel> get myTasks {
    final ids = myEvents.map((e) => e.id).toSet();
    return tasks.where((t) => ids.contains(t.eventId)).toList();
  }

  List<VendorModel> get myVendors =>
      vendors.where((v) => v.ownerEmail == myEmail).toList();
  List<NoticeModel> get myNotices =>
      notices.where((n) => n.ownerEmail == myEmail).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
  int get unreadCount => myNotices.where((n) => !n.read).length;

  List<GuestModel> guestsOf(String eventId) =>
      guests.where((g) => g.eventId == eventId).toList();
  List<ExpenseModel> expensesOf(String eventId) =>
      expenses.where((e) => e.eventId == eventId).toList();
  List<TaskModel> tasksOf(String eventId) =>
      tasks.where((t) => t.eventId == eventId).toList();
  EventModel? eventById(String id) {
    for (final e in events) {
      if (e.id == id) return e;
    }
    return null;
  }

  String eventTitle(String id) => eventById(id)?.title ?? '';

  Future<void> init(Box box) async {
    _box = box;
    users.assignAll(
        decodeList(box.get('users')).map(UserModel.fromMap).toList());
    events.assignAll(
        decodeList(box.get('events')).map(EventModel.fromMap).toList());
    guests.assignAll(
        decodeList(box.get('guests')).map(GuestModel.fromMap).toList());
    expenses.assignAll(
        decodeList(box.get('expenses')).map(ExpenseModel.fromMap).toList());
    tasks.assignAll(
        decodeList(box.get('tasks')).map(TaskModel.fromMap).toList());
    vendors.assignAll(
        decodeList(box.get('vendors')).map(VendorModel.fromMap).toList());
    notices.assignAll(
        decodeList(box.get('notices')).map(NoticeModel.fromMap).toList());
    langRx.value = box.get('lang', defaultValue: 'en') as String;
    darkMode.value = box.get('dark', defaultValue: false) as bool;
    currency.value = box.get('currency', defaultValue: 'BDT') as String;
    notificationsOn.value =
        box.get('notificationsOn', defaultValue: true) as bool;
    hideAmountsRx.value = box.get('hideAmounts', defaultValue: false) as bool;
    final session = box.get('session') as String?;
    if (session != null) {
      for (final u in users) {
        if (u.email == session) currentUser.value = u;
      }
    }
    // Authentication bypass (v14): no login screen, Home opens directly.
    // Keep the existing account signed in so its events/guests stay
    // visible; on a fresh install create a local guest user so new data
    // has an owner. Auth code below is kept untouched for later use.
    if (currentUser.value == null) {
      if (users.isNotEmpty) {
        // Prefer a real account over the local guest user.
        final real =
            users.where((u) => u.email != 'local@eventify.app').toList();
        currentUser.value = real.isNotEmpty ? real.first : users.first;
      } else {
        final guest = UserModel(
          name: 'Guest',
          email: 'local@eventify.app',
          phone: '',
          passwordHash: '',
        );
        users.add(guest);
        saveUsers();
        currentUser.value = guest;
      }
      _box.put('session', currentUser.value!.email);
    }
    applyTheme();
  }

  void applyTheme() {
    Get.changeThemeMode(darkMode.value ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> _save(String key, List<Map<String, dynamic>> list) =>
      _box.put(key, encodeList(list));

  Future<void> saveUsers() => _save('users', users.map((e) => e.toMap()).toList());
  Future<void> saveEvents() =>
      _save('events', events.map((e) => e.toMap()).toList());
  Future<void> saveGuests() =>
      _save('guests', guests.map((e) => e.toMap()).toList());
  Future<void> saveExpenses() =>
      _save('expenses', expenses.map((e) => e.toMap()).toList());
  Future<void> saveTasks() => _save('tasks', tasks.map((e) => e.toMap()).toList());
  Future<void> saveVendors() =>
      _save('vendors', vendors.map((e) => e.toMap()).toList());
  Future<void> saveNotices() =>
      _save('notices', notices.map((e) => e.toMap()).toList());

  // ---- Auth (local only) ----
  String? register(String name, String email, String phone, String password) {
    final e = email.trim().toLowerCase();
    if (!isValidEmail(e)) return 'Enter a valid email';
    if (users.any((u) => u.email == e)) {
      return 'Account already exists. Please login.';
    }
    final user = UserModel(
      name: name.trim(),
      email: e,
      phone: phone.trim(),
      passwordHash: hashPassword(e, password),
    );
    users.add(user);
    saveUsers();
    currentUser.value = user;
    _box.put('session', e);
    addNotice('Welcome to Eventify',
        'Your local account is ready. Create your first event!');
    return null;
  }

  String? login(String email, String password) {
    final e = email.trim().toLowerCase();
    for (final u in users) {
      if (u.email == e) {
        if (u.passwordHash == hashPassword(e, password)) {
          currentUser.value = u;
          _box.put('session', e);
          return null;
        }
        return 'Wrong password';
      }
    }
    return 'No account found for this email';
  }

  String? resetPassword(String email, String phone, String newPassword) {
    final e = email.trim().toLowerCase();
    for (final u in users) {
      if (u.email == e) {
        if (u.phone.isNotEmpty && u.phone != phone.trim()) {
          return 'Phone number does not match this account';
        }
        u.passwordHash = hashPassword(e, newPassword);
        users.refresh();
        saveUsers();
        return null;
      }
    }
    return 'No account found for this email';
  }

  void logout() {
    currentUser.value = null;
    _box.delete('session');
  }

  void updateProfile(String name, String phone, String photoPath) {
    final u = currentUser.value;
    if (u == null) return;
    u.name = name.trim();
    u.phone = phone.trim();
    if (photoPath.isNotEmpty) u.photoPath = photoPath;
    users.refresh();
    currentUser.refresh();
    saveUsers();
  }

  // ---- Settings ----
  void setLanguage(String lang) {
    langRx.value = lang;
    _box.put('lang', lang);
  }

  void setDark(bool dark) {
    darkMode.value = dark;
    _box.put('dark', dark);
    applyTheme();
  }

  void setCurrency(String c) {
    currency.value = c;
    _box.put('currency', c);
  }

  void setHideAmounts(bool hide) {
    hideAmountsRx.value = hide;
    _box.put('hideAmounts', hide);
  }

  void setNotifications(bool on) {
    notificationsOn.value = on;
    _box.put('notificationsOn', on);
  }

  // ---- Events ----
  void addEvent(EventModel e) {
    events.add(e);
    saveEvents();
    _scheduleEventReminder(e);
  }

  void updateEvent(EventModel e) {
    final i = events.indexWhere((x) => x.id == e.id);
    if (i >= 0) events[i] = e;
    events.refresh();
    saveEvents();
    _scheduleEventReminder(e);
  }

  EventModel duplicateEvent(EventModel e) {
    final copy = e.copy(id: newId(), title: '${e.title} (Copy)');
    events.add(copy);
    saveEvents();
    return copy;
  }

  void setArchived(EventModel e, bool archived) {
    e.archived = archived;
    events.refresh();
    saveEvents();
  }

  void deleteEvent(String id) {
    events.removeWhere((e) => e.id == id);
    guests.removeWhere((g) => g.eventId == id);
    expenses.removeWhere((e) => e.eventId == id);
    tasks.removeWhere((t) => t.eventId == id);
    saveEvents();
    saveGuests();
    saveExpenses();
    saveTasks();
  }

  void _scheduleEventReminder(EventModel e) {
    if (!notificationsOn.value || e.archived) return;
    final when = e.date.subtract(const Duration(days: 1));
    NotificationService.schedule(
      id: e.id.hashCode & 0x7fffffff,
      title: 'Tomorrow: ${e.title}',
      body: e.venue.isEmpty ? 'Your event is tomorrow' : 'At ${e.venue}',
      when: DateTime(when.year, when.month, when.day, 9),
    );
  }

  // ---- Guests ----
  void addGuest(GuestModel g) {
    guests.add(g);
    saveGuests();
  }

  void updateGuest(GuestModel g) {
    final i = guests.indexWhere((x) => x.id == g.id);
    if (i >= 0) guests[i] = g;
    guests.refresh();
    saveGuests();
  }

  void deleteGuest(String id) {
    guests.removeWhere((g) => g.id == id);
    saveGuests();
  }

  void toggleCheckIn(GuestModel g) {
    g.checkedIn = !g.checkedIn;
    guests.refresh();
    saveGuests();
  }

  // ---- Expenses ----
  void addExpense(ExpenseModel e) {
    expenses.add(e);
    saveExpenses();
  }

  void updateExpense(ExpenseModel e) {
    final i = expenses.indexWhere((x) => x.id == e.id);
    if (i >= 0) expenses[i] = e;
    expenses.refresh();
    saveExpenses();
  }

  void deleteExpense(String id) {
    expenses.removeWhere((e) => e.id == id);
    saveExpenses();
  }

  // ---- Tasks ----
  void addTask(TaskModel t) {
    tasks.add(t);
    saveTasks();
    _scheduleTaskReminder(t);
  }

  void updateTask(TaskModel t) {
    final i = tasks.indexWhere((x) => x.id == t.id);
    if (i >= 0) tasks[i] = t;
    tasks.refresh();
    saveTasks();
    _scheduleTaskReminder(t);
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    saveTasks();
    NotificationService.cancel(id.hashCode & 0x7fffffff);
  }

  void toggleTask(TaskModel t) {
    t.done = !t.done;
    tasks.refresh();
    saveTasks();
  }

  void _scheduleTaskReminder(TaskModel t) {
    if (!notificationsOn.value || !t.reminder || t.done) return;
    NotificationService.schedule(
      id: t.id.hashCode & 0x7fffffff,
      title: 'Task: ${t.title}',
      body: 'Deadline ${fmtDate(t.deadline)}',
      when: DateTime(
          t.deadline.year, t.deadline.month, t.deadline.day, 9),
    );
  }

  // ---- Vendors ----
  void addVendor(VendorModel v) {
    vendors.add(v);
    saveVendors();
  }

  void updateVendor(VendorModel v) {
    final i = vendors.indexWhere((x) => x.id == v.id);
    if (i >= 0) vendors[i] = v;
    vendors.refresh();
    saveVendors();
  }

  void deleteVendor(String id) {
    vendors.removeWhere((v) => v.id == id);
    saveVendors();
  }

  // ---- Notices ----
  void addNotice(String title, String body) {
    if (myEmail.isEmpty) return;
    notices.add(NoticeModel(
      id: newId(),
      ownerEmail: myEmail,
      title: title,
      body: body,
      date: DateTime.now(),
    ));
    saveNotices();
  }

  /// Creates in-app reminders for events in the next 7 days and overdue
  /// tasks, once per title per day.
  void refreshReminders() {
    if (!isLoggedIn) return;
    final today = DateTime.now();
    final todayKey =
        '${today.year}-${today.month}-${today.day}';
    bool already(String title) => myNotices.any((n) =>
        n.title == title &&
        '${n.date.year}-${n.date.month}-${n.date.day}' == todayKey);
    for (final e in upcomingEvents(activeEvents)) {
      final d = daysUntil(e.date);
      if (d <= 7) {
        final title = d == 0
            ? 'Today: ${e.title}'
            : '${e.title} in $d day${d == 1 ? '' : 's'}';
        if (!already(title)) {
          addNotice(title,
              '${fmtDate(e.date)}${e.venue.isEmpty ? '' : ' • ${e.venue}'}');
        }
      }
    }
    for (final t in myTasks.where((t) => !t.done)) {
      if (daysUntil(t.deadline) < 0) {
        final title = 'Overdue task: ${t.title}';
        if (!already(title)) {
          addNotice(title, 'Deadline was ${fmtDate(t.deadline)}');
        }
      }
    }
  }

  void markAllRead() {
    for (final n in notices) {
      if (n.ownerEmail == myEmail) n.read = true;
    }
    notices.refresh();
    saveNotices();
  }

  void clearNotices() {
    notices.removeWhere((n) => n.ownerEmail == myEmail);
    saveNotices();
  }
}
