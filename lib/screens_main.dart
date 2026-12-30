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
        title: const Text('EVENTIFY',
            style: TextStyle(fontFamily: 'serif', letterSpacing: 2, fontWeight: FontWeight.w600, color: primaryColor)),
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
        final active = app.activeEvents;
        final upcoming = upcomingEvents(active);
        final next = upcoming.isEmpty ? null : upcoming.first;
        final totalLimit = active.fold(0.0, (s, e) => s + e.budgetLimit);
        final remaining = budgetRemaining(totalLimit, app.myExpenses);
        final paid = totalPaid(app.myExpenses);
        final paidPercent = totalLimit <= 0 ? 0.0 : (paid / totalLimit).clamp(0.0, 1.0);
        final totals = guestTotals(app.myGuests);
        final pendingTasks =
            app.myTasks.where((t) => !t.done).toList()
              ..sort((a, b) => a.deadline.compareTo(b.deadline));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Navy hero card, gold serif countdown (v17 wedding design).
            Card(
              key: const Key('wedding-hero'),
              color: primaryColor,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: goldColor, width: 0.7),
              ),
              child: InkWell(
                onTap: next == null
                    ? () => Get.to(() => const EventFormScreen())
                    : () => Get.to(() => EventDetailScreen(eventId: next.id)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  child: Column(
                    children: [
                      Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: goldColor),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          next == null ? 'E' : next.title.trim().isEmpty ? 'E' : next.title.trim()[0].toUpperCase(),
                          style: const TextStyle(fontFamily: 'serif', color: goldColor, fontSize: 22),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(next?.title ?? tr('No events yet'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'serif', color: creamColor, fontSize: 27, fontWeight: FontWeight.w600)),
                      if (next != null)
                        Text(fmtDate(next.date).toUpperCase(),
                            style: const TextStyle(color: creamColor, letterSpacing: 2, fontSize: 12)),
                      const SizedBox(height: 10),
                      Row(children: [
                        const Expanded(child: Divider(color: goldColor, indent: 50, endIndent: 8)),
                        Transform.rotate(angle: 0.785, child: Container(width: 7, height: 7, decoration: BoxDecoration(border: Border.all(color: goldColor)))),
                        const Expanded(child: Divider(color: goldColor, indent: 8, endIndent: 50)),
                      ]),
                      const SizedBox(height: 8),
                      Text(next == null ? '—' : '${daysUntil(next.date) < 0 ? 0 : daysUntil(next.date)}',
                          style: const TextStyle(fontFamily: 'serif', color: goldColor, fontSize: 38, fontWeight: FontWeight.w600)),
                      Text(next == null ? tr('Create your first event to get started') : '${tr('days to')} ${next.title}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'serif', color: creamColor, fontSize: 15)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Budget donut card like the reference.
            Card(
              key: const Key('wedding-budget'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(tr('Budget').toUpperCase(), style: const TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w600, color: primaryColor))),
                    TextButton(onPressed: () => Get.to(() => const BudgetScreen()), child: Text(tr('Open'), style: const TextStyle(decoration: TextDecoration.underline, color: primaryColor))),
                  ]),
                  Row(children: [
                    SizedBox(width: 96, height: 96, child: Stack(alignment: Alignment.center, children: [
                      SizedBox(width: 96, height: 96, child: CircularProgressIndicator(value: paidPercent, strokeWidth: 10, backgroundColor: const Color(0xFFE7DCC4), color: primaryColor)),
                      Text('${(paidPercent * 100).round()}%\n${tr('paid')}', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'serif', color: primaryColor, fontWeight: FontWeight.w600)),
                    ])),
                    const SizedBox(width: 18),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${tr('Budget total')}: ${fmtMoney(totalLimit, app.currency.value)}'),
                      const SizedBox(height: 6),
                      Text('${tr('Committed')}: ${fmtMoney(totalSpent(app.myExpenses), app.currency.value)}'),
                      const SizedBox(height: 6),
                      Text('${tr('Budget Left')}: ${fmtMoney(remaining, app.currency.value)}', style: TextStyle(color: remaining < 0 ? Colors.red : primaryColor, fontWeight: FontWeight.w600)),
                    ])),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            // Guest counts like the reference Guests screen.
            Card(
              key: const Key('wedding-counts'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Counts').toUpperCase(), style: const TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w600, color: primaryColor)),
                  const SizedBox(height: 12),
                  Row(children: [
                    _countBox(tr('Invited'), totals.total),
                    _countBox(tr('Yes'), totals.accepted),
                    _countBox(tr('Pending'), totals.pending),
                    _countBox(tr('Total Guests'), totals.expectedPeople),
                  ]),
                ]),
              ),
            ),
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
                  borderRadius: BorderRadius.circular(8),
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

  Widget _countBox(String label, int value) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(color: const Color(0xFFF1E9D8), borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, letterSpacing: 0.8, color: primaryColor)),
            const SizedBox(height: 4),
            Text('$value', style: const TextStyle(fontFamily: 'serif', fontSize: 20, color: primaryColor, fontWeight: FontWeight.w600)),
          ]),
        ),
      );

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
