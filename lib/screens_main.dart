import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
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
          // Profile lives here, beside notifications (v16) — not in
          // the bottom navigation, so there is no duplicate entry.
          IconButton(
            key: const Key('profile-appbar-button'),
            tooltip: tr('Profile'),
            icon: const Icon(Icons.person_outline),
            onPressed: () => Get.to(() => const ProfileScreen()),
          ),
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
            const SizedBox(height: 18),
            // All quick actions live in this one popup button (v15).
            PopupMenuButton<String>(
              key: const Key('quick-actions-popup'),
              tooltip: tr('Quick Actions'),
              position: PopupMenuPosition.under,
              onSelected: (action) {
                switch (action) {
                  case 'new-event':
                    Get.to(() => const EventFormScreen());
                  case 'add-guest':
                    if (active.isEmpty) {
                      snack(tr('Create your first event to get started'));
                      Get.to(() => const EventFormScreen());
                    } else {
                      Get.to(
                          () => GuestFormScreen(eventId: active.first.id));
                    }
                  case 'add-expense':
                    if (active.isEmpty) {
                      snack(tr('Create your first event to get started'));
                      Get.to(() => const EventFormScreen());
                    } else {
                      Get.to(
                          () => ExpenseFormScreen(eventId: active.first.id));
                    }
                  case 'tasks':
                    Get.to(() => const TasksScreen());
                  case 'calendar':
                    Get.to(() => const CalendarScreen());
                  case 'invitations':
                    Get.to(() => const InvitationsScreen());
                  case 'vendors':
                    Get.to(() => const VendorsScreen());
                  case 'reports':
                    Get.to(() => const ReportsScreen());
                }
              },
              itemBuilder: (context) => [
                _quickItem('new-event', Icons.add_circle, tr('New Event')),
                _quickItem('add-guest', Icons.person_add, tr('Add Guest')),
                _quickItem(
                    'add-expense', Icons.payments, tr('Add Expense')),
                _quickItem('tasks', Icons.task_alt, tr('Tasks')),
                _quickItem(
                    'calendar', Icons.calendar_month, tr('Calendar')),
                _quickItem('invitations', Icons.mail, tr('Invitations')),
                _quickItem('vendors', Icons.storefront, tr('Vendors')),
                _quickItem('reports', Icons.bar_chart, tr('Reports')),
              ],
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt, color: Colors.white),
                    const SizedBox(width: 10),
                    Text(tr('Quick Actions'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const Spacer(),
                    const Icon(Icons.arrow_drop_down, color: Colors.white),
                  ],
                ),
              ),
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

  PopupMenuItem<String> _quickItem(
      String value, IconData icon, String label) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: primaryColor),
          const SizedBox(width: 12),
          Text(label),
        ],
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
                  _menu(Icons.settings, tr('Settings'),
                      () => Get.to(() => const SettingsScreen())),
                ],
              ),
            ),
            // No Logout button while authentication is bypassed (v14);
            // the auth code is kept for later use.
            const SizedBox(height: 16),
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
