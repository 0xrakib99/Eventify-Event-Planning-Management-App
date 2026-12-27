import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'screens_auth.dart';
import 'screens_events.dart';
import 'screens_guests_budget.dart';
import 'screens_more.dart';
import 'widgets.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int index = 0;
  static const pages = [
    DashboardScreen(),
    EventsScreen(),
    GuestsScreen(),
    BudgetScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final _ = langRx.value;
      return Scaffold(
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: tr('Home')),
            NavigationDestination(
                icon: const Icon(Icons.event_outlined),
                selectedIcon: const Icon(Icons.event),
                label: tr('Events')),
            NavigationDestination(
                icon: const Icon(Icons.people_outline),
                selectedIcon: const Icon(Icons.people),
                label: tr('Guests')),
            NavigationDestination(
                icon: const Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: const Icon(Icons.account_balance_wallet),
                label: tr('Budget')),
            NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                label: tr('Profile')),
          ],
        ),
      );
    });
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Eventify',
            style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
        actions: [
          Obx(() {
            final unread = app.unreadCount;
            return IconButton(
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () => Get.to(() => const NotificationsScreen()),
            );
          }),
        ],
      ),
      body: Obx(() {
        final _ = langRx.value;
        final user = app.currentUser.value;
        final active = app.activeEvents;
        final upcoming = upcomingEvents(active);
        final next = upcoming.isEmpty ? null : upcoming.first;
        final totalLimit = active.fold(0.0, (s, e) => s + e.budgetLimit);
        final remaining = budgetRemaining(totalLimit, app.myExpenses);
        final pendingTasks =
            app.myTasks.where((t) => !t.done).toList()
              ..sort((a, b) => a.deadline.compareTo(b.deadline));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('${tr('Hello')}, ${user?.name ?? ''} 👋',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(tr('Plan every event, easily')),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.18,
              children: [
                StatCard(
                  icon: Icons.event,
                  label: tr('Total Events'),
                  value: '${active.length}',
                  color: primaryColor,
                ),
                StatCard(
                  icon: Icons.upcoming,
                  label: tr('Upcoming'),
                  value: '${upcoming.length}',
                  color: const Color(0xFFEC4899),
                ),
                StatCard(
                  icon: Icons.people,
                  label: tr('Total Guests'),
                  value: '${app.myGuests.length}',
                  color: const Color(0xFF0EA5E9),
                ),
                StatCard(
                  icon: Icons.account_balance_wallet,
                  label: tr('Budget Left'),
                  value: fmtMoney(remaining, app.currency.value),
                  color: remaining < 0
                      ? Colors.red
                      : const Color(0xFF10B981),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A10B981),
                  child: Icon(Icons.card_giftcard, color: Color(0xFF10B981)),
                ),
                title: Text(tr('Total gift money')),
                subtitle: Text(
                    '${app.myGuests.where((g) => g.giftMoney > 0).length} ${tr('Guests')} • ${tr('Gift items')}: ${giftItemGuests(app.myGuests).length}'),
                trailing: Text(
                  fmtMoney(totalGiftMoney(app.myGuests), app.currency.value),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (next != null) ...[
              SectionTitle(tr('Next Event')),
              Card(
                color: primaryColor,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      Get.to(() => EventDetailScreen(eventId: next.id)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(next.title,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  '${fmtDate(next.date)}${next.venue.isEmpty ? '' : ' • ${next.venue}'}',
                                  style:
                                      const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            Text(
                              daysUntil(next.date) <= 0
                                  ? '0'
                                  : '${daysUntil(next.date)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(countdownLabel(next),
                                style:
                                    const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            SectionTitle(tr('Quick Actions')),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.82,
              children: [
                _quick(Icons.add_circle, tr('New Event'),
                    () => Get.to(() => const EventFormScreen())),
                _quick(Icons.person_add, tr('Add Guest'), () {
                  if (active.isEmpty) {
                    snack(tr('Create your first event to get started'));
                    Get.to(() => const EventFormScreen());
                  } else {
                    Get.to(() => GuestFormScreen(eventId: active.first.id));
                  }
                }),
                _quick(Icons.payments, tr('Add Expense'), () {
                  if (active.isEmpty) {
                    snack(tr('Create your first event to get started'));
                    Get.to(() => const EventFormScreen());
                  } else {
                    Get.to(() => ExpenseFormScreen(eventId: active.first.id));
                  }
                }),
                _quick(Icons.task_alt, tr('Tasks'),
                    () => Get.to(() => const TasksScreen())),
                _quick(Icons.calendar_month, tr('Calendar'),
                    () => Get.to(() => const CalendarScreen())),
                _quick(Icons.mail, tr('Invitations'),
                    () => Get.to(() => const InvitationsScreen())),
                _quick(Icons.storefront, tr('Vendors'),
                    () => Get.to(() => const VendorsScreen())),
                _quick(Icons.bar_chart, tr('Reports'),
                    () => Get.to(() => const ReportsScreen())),
              ],
            ),
            SectionTitle(tr('Upcoming Events')),
            if (upcoming.isEmpty)
              EmptyState(
                icon: Icons.event_busy,
                title: tr('No upcoming events'),
                subtitle: tr('Create your first event to get started'),
                actionLabel: tr('New Event'),
                onAction: () => Get.to(() => const EventFormScreen()),
              )
            else
              for (final e in upcoming.take(5)) EventCard(event: e),
            SectionTitle(tr('Pending Tasks')),
            if (pendingTasks.isEmpty)
              Text(tr('No tasks yet'))
            else
              for (final t in pendingTasks.take(5))
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: CheckboxListTile(
                    value: t.done,
                    onChanged: (_) => app.toggleTask(t),
                    title: Text(t.title),
                    subtitle: Text(
                        '${app.eventTitle(t.eventId)} • ${fmtDate(t.deadline)}'),
                  ),
                ),
          ],
        );
      }),
    );
  }

  Widget _quick(IconData icon, String label, VoidCallback onTap) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: primaryColor.withValues(alpha: 0.12),
              child: Icon(icon, color: primaryColor, size: 20),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Profile'))),
      body: Obx(() {
        final _ = langRx.value;
        final user = app.currentUser.value;
        final unread = app.unreadCount;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: primaryColor.withValues(alpha: 0.15),
                      backgroundImage: (user?.photoPath.isNotEmpty ?? false) &&
                              File(user!.photoPath).existsSync()
                          ? FileImage(File(user.photoPath))
                          : null,
                      child: (user?.photoPath.isEmpty ?? true)
                          ? const Icon(Icons.person,
                              size: 32, color: primaryColor)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.name ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text(user?.email ?? ''),
                          if ((user?.phone ?? '').isNotEmpty)
                            Text(user!.phone),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: primaryColor),
                      onPressed: () =>
                          Get.to(() => const EditProfileScreen()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  _menu(Icons.task_alt, tr('Tasks'),
                      () => Get.to(() => const TasksScreen())),
                  _menu(Icons.calendar_month, tr('Calendar'),
                      () => Get.to(() => const CalendarScreen())),
                  _menu(Icons.mail, tr('Invitations'),
                      () => Get.to(() => const InvitationsScreen())),
                  _menu(Icons.storefront, tr('Vendors'),
                      () => Get.to(() => const VendorsScreen())),
                  ListTile(
                    leading:
                        const Icon(Icons.notifications, color: primaryColor),
                    title: Text(tr('Notifications')),
                    trailing: unread > 0
                        ? Badge(label: Text('$unread'))
                        : const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const NotificationsScreen()),
                  ),
                  _menu(Icons.bar_chart, tr('Reports'),
                      () => Get.to(() => const ReportsScreen())),
                  _menu(Icons.settings, tr('Settings'),
                      () => Get.to(() => const SettingsScreen())),
                  _menu(Icons.privacy_tip, tr('Privacy Policy'),
                      () => Get.to(() => const InfoScreen(kind: 'privacy'))),
                  _menu(Icons.description, tr('Terms & Conditions'),
                      () => Get.to(() => const InfoScreen(kind: 'terms'))),
                  _menu(Icons.info, tr('About'),
                      () => Get.to(() => const InfoScreen(kind: 'about'))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                app.logout();
                Get.offAll(() => const AuthScreen());
              },
              icon: const Icon(Icons.logout, color: Colors.red),
              label: Text(tr('Logout'),
                  style: const TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 12),
            Text('${tr('Version')} $appVersion',
                textAlign: TextAlign.center),
          ],
        );
      }),
    );
  }

  Widget _menu(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: primaryColor),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
