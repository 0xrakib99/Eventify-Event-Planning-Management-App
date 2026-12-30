import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'models.dart';
import 'screens_guests_budget.dart';
import 'screens_more.dart';
import 'widgets.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String query = '';
  String category = 'All';
  bool showArchived = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Events'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-events',
        onPressed: () => Get.to(() => const EventFormScreen()),
        icon: const Icon(Icons.add),
        label: Text(tr('New Event')),
      ),
      body: Obx(() {
        final _ = langRx.value;
        var list = app.myEvents
            .where((e) => showArchived ? e.archived : !e.archived)
            .where((e) => category == 'All' || e.category == category)
            .where((e) =>
                e.title.toLowerCase().contains(query.toLowerCase()) ||
                e.venue.toLowerCase().contains(query.toLowerCase()))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: tr('Search events'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final c in ['All', ...eventCategories])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tr(c)),
                        selected: category == c,
                        onSelected: (_) => setState(() => category = c),
                      ),
                    ),
                  FilterChip(
                    label: Text(tr('Archived')),
                    selected: showArchived,
                    onSelected: (v) => setState(() => showArchived = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      icon: Icons.event_busy,
                      title: tr('No events yet'),
                      subtitle: tr('Create your first event to get started'),
                      actionLabel: tr('New Event'),
                      onAction: () => Get.to(() => const EventFormScreen()),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                      itemCount: list.length,
                      itemBuilder: (ctx, i) =>
                          EventCard(event: list[i]),
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class EventCard extends StatelessWidget {
  final EventModel event;
  const EventCard({super.key, required this.event});
  @override
  Widget build(BuildContext context) {
    final guests = app.guestsOf(event.id).length;
    final spent = totalSpent(app.expensesOf(event.id));
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.to(() => EventDetailScreen(eventId: event.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            eventCover(event, height: 96),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(event.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                      ),
                      Chip(
                        label: Text(countdownLabel(event)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                      '${fmtDate(event.date)}${event.time.isEmpty ? '' : ' • ${event.time}'}${event.venue.isEmpty ? '' : ' • ${event.venue}'}'),
                  const SizedBox(height: 4),
                  Text(
                      '${tr('Guests')}: $guests  •  ${tr('Spent')}: ${fmtMoney(spent, app.currency.value)}  •  ${tr(event.status)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EventFormScreen extends StatefulWidget {
  final EventModel? existing;
  const EventFormScreen({super.key, this.existing});
  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final titleC = TextEditingController(text: widget.existing?.title ?? '');
  late final venueC = TextEditingController(text: widget.existing?.venue ?? '');
  late final timeC = TextEditingController(text: widget.existing?.time ?? '');
  late final descC =
      TextEditingController(text: widget.existing?.description ?? '');
  late final budgetC = TextEditingController(
      text: (widget.existing?.budgetLimit ?? 0) == 0
          ? ''
          : widget.existing!.budgetLimit.toStringAsFixed(0));
  late String category = widget.existing?.category ?? 'Wedding';
  late String status = widget.existing?.status ?? 'Upcoming';
  late DateTime date =
      widget.existing?.date ?? DateTime.now().add(const Duration(days: 7));
  late String coverPath = widget.existing?.coverPath ?? '';
  late int colorIndex = widget.existing?.colorIndex ?? 0;

  @override
  void dispose() {
    titleC.dispose();
    venueC.dispose();
    timeC.dispose();
    descC.dispose();
    budgetC.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final budget = double.tryParse(budgetC.text.trim()) ?? 0;
    if (widget.existing == null) {
      app.addEvent(EventModel(
        id: newId(),
        ownerEmail: app.myEmail,
        title: titleC.text.trim(),
        category: category,
        date: date,
        time: timeC.text.trim(),
        venue: venueC.text.trim(),
        description: descC.text.trim(),
        budgetLimit: budget,
        status: status,
        coverPath: coverPath,
        colorIndex: colorIndex,
      ));
      app.addNotice('Event created', titleC.text.trim());
    } else {
      final e = widget.existing!;
      e.title = titleC.text.trim();
      e.category = category;
      e.date = date;
      e.time = timeC.text.trim();
      e.venue = venueC.text.trim();
      e.description = descC.text.trim();
      e.budgetLimit = budget;
      e.status = status;
      e.coverPath = coverPath;
      e.colorIndex = colorIndex;
      app.updateEvent(e);
    }
    Navigator.of(context).pop();
    snack(tr('Saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.existing == null ? tr('Add Event') : tr('Edit Event'))),
      body: Obx(() {
        final _ = langRx.value;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                formField(
                    controller: titleC,
                    label: tr('Event title'),
                    icon: Icons.event),
                dropdownField(
                  label: tr('Category'),
                  value: category,
                  items: eventCategories,
                  onChanged: (v) => setState(() => category = v),
                ),
                dateField(
                  context: context,
                  label: tr('Date'),
                  date: date,
                  onChanged: (d) => setState(() => date = d),
                ),
                ExpansionTile(
                  title: Text(tr('More details (optional)')),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    formField(
                        controller: timeC,
                        label: '${tr('Time')} (e.g. 7:00 PM)',
                        icon: Icons.schedule,
                        validator: (_) => null),
                    formField(
                        controller: venueC,
                        label: tr('Venue'),
                        icon: Icons.place,
                        validator: (_) => null),
                    formField(
                      controller: budgetC,
                      label: tr('Budget limit'),
                      icon: Icons.account_balance_wallet,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final n = double.tryParse(v.trim());
                        if (n == null || n < 0) return 'Enter a valid amount';
                        return null;
                      },
                    ),
                    dropdownField(
                      label: tr('Status'),
                      value: status,
                      items: eventStatuses,
                      onChanged: (v) => setState(() => status = v),
                    ),
                    formField(
                        controller: descC,
                        label: tr('Description'),
                        icon: Icons.description,
                        maxLines: 3,
                        validator: (_) => null),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final path = await pickImagePath();
                              if (path.isNotEmpty) {
                                setState(() => coverPath = path);
                              }
                            },
                            icon: const Icon(Icons.image),
                            label: Text(coverPath.isEmpty
                                ? tr('Choose photo')
                                : '${tr('Cover photo')} ✓'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < eventColors.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () => setState(() => colorIndex = i),
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: eventColors[i],
                                child: colorIndex == i
                                    ? const Icon(Icons.check,
                                        color: Colors.white, size: 16)
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: save, child: Text(tr('Save'))),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class EventDetailScreen extends StatelessWidget {
  final String eventId;
  const EventDetailScreen({super.key, required this.eventId});
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final _ = langRx.value;
      final e = app.eventById(eventId);
      // Touch lists so Obx rebuilds when related data changes.
      final guestCount = app.guestsOf(eventId).length;
      final expenseCount = app.expensesOf(eventId).length;
      final taskCount = app.tasksOf(eventId).length;
      if (e == null) {
        return Scaffold(
          appBar: AppBar(title: Text(tr('Event Details'))),
          body: EmptyState(
              icon: Icons.event_busy,
              title: tr('No events yet'),
              subtitle: ''),
        );
      }
      final guests = app.guestsOf(e.id);
      final expenses = app.expensesOf(e.id);
      final tasks = app.tasksOf(e.id);
      final totals = guestTotals(guests);
      final remaining = budgetRemaining(e.budgetLimit, expenses);
      return Scaffold(
        appBar: AppBar(
          title: Text(tr('Event Details')),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  Get.to(() => EventFormScreen(existing: e));
                } else if (v == 'duplicate') {
                  app.duplicateEvent(e);
                  snack(tr('Saved'));
                } else if (v == 'archive') {
                  app.setArchived(e, !e.archived);
                  snack(tr('Saved'));
                } else if (v == 'delete') {
                  if (await confirmDelete(context, e.title)) {
                    if (!context.mounted) return;
                    app.deleteEvent(e.id);
                    Navigator.of(context).pop();
                    snack(tr('Deleted'));
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(tr('Edit'))),
                PopupMenuItem(
                    value: 'duplicate', child: Text(tr('Duplicate'))),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(e.archived ? tr('Unarchive') : tr('Archive')),
                ),
                PopupMenuItem(value: 'delete', child: Text(tr('Delete'))),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  eventCover(e, height: 140),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(
                            '${tr(e.category)} • ${tr(e.status)}${e.archived ? ' • ${tr('Archived')}' : ''}'),
                        Text(
                            '${fmtDate(e.date)}${e.time.isEmpty ? '' : ' • ${e.time}'} • ${countdownLabel(e)}'),
                        if (e.venue.isNotEmpty) Text(e.venue),
                        if (e.description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(e.description),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.people,
                    label: '${tr('Guests')} ($guestCount)',
                    value: '${totals.accepted}/${totals.total}',
                    color: const Color(0xFF0EA5E9),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.account_balance_wallet,
                    label: '${tr('Budget Left')} ($expenseCount)',
                    value: fmtMoney(remaining, app.currency.value),
                    color: remaining < 0 ? Colors.red : primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.task_alt,
                    label: '${tr('Tasks')} ($taskCount)',
                    value: '${(taskProgress(tasks) * 100).round()}%',
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
            SectionTitle(tr('Quick Actions')),
            // Quick actions stay in one popup button (v18), same as Home.
            PopupMenuButton<String>(
              key: const Key('event-quick-actions-popup'),
              tooltip: tr('Quick Actions'),
              position: PopupMenuPosition.under,
              onSelected: (action) {
                switch (action) {
                  case 'add-guest':
                    Get.to(() => GuestFormScreen(eventId: e.id));
                  case 'add-expense':
                    Get.to(() => ExpenseFormScreen(eventId: e.id));
                  case 'add-task':
                    Get.to(() => TaskFormScreen(eventId: e.id));
                  case 'invitation':
                    Get.to(() => InvitationsScreen(eventId: e.id));
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'add-guest',
                  child: Row(children: [
                    const Icon(Icons.person_add, color: primaryColor),
                    const SizedBox(width: 12),
                    Text(tr('Add Guest')),
                  ]),
                ),
                PopupMenuItem(
                  value: 'add-expense',
                  child: Row(children: [
                    const Icon(Icons.payments, color: primaryColor),
                    const SizedBox(width: 12),
                    Text(tr('Add Expense')),
                  ]),
                ),
                PopupMenuItem(
                  value: 'add-task',
                  child: Row(children: [
                    const Icon(Icons.add_task, color: primaryColor),
                    const SizedBox(width: 12),
                    Text(tr('Add Task')),
                  ]),
                ),
                PopupMenuItem(
                  value: 'invitation',
                  child: Row(children: [
                    const Icon(Icons.mail, color: primaryColor),
                    const SizedBox(width: 12),
                    Text(tr('Invitation')),
                  ]),
                ),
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
            SectionTitle(tr('Guest gifts')),
            // Total card (v19/v22): total guests beside money givers,
            // total amount, and total gift items — all auto-counted.
            // Example: 5 guests, 3 gave money, 2 gave gifts.
            Card(
              key: const Key('guest-gift-totals'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  Row(children: [
                    const Spacer(),
                    IconButton(
                      key: const Key('amount-hide-toggle'),
                      tooltip: tr('Hide amounts'),
                      icon: Icon(hideAmountsRx.value
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () =>
                          app.setHideAmounts(!hideAmountsRx.value),
                    ),
                  ]),
                  Row(children: [
                    _giftTotalBox(tr('Total Guests'), '${totals.total}'),
                    _giftTotalBox(tr('Money givers'), '${totals.giftGivers}'),
                    _giftTotalBox(tr('Total amount'),
                        fmtMoney(totals.giftMoneyTotal, app.currency.value)),
                    _giftTotalBox(tr('Total gifts'), '${totals.giftItemCount}',
                        last: true),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            if (guests.isEmpty)
              Text(tr('No guests yet'))
            else
              for (final g in guests)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        child: Text(g.name.isEmpty
                            ? '?'
                            : g.name[0].toUpperCase())),
                    title: Text(g.name),
                    subtitle:
                        Text(g.address.isEmpty ? tr('Not given') : g.address),
                    trailing: g.giftMoney > 0
                        ? Text(
                            fmtMoney(g.giftMoney, app.currency.value),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15),
                          )
                        : null,
                    onTap: () =>
                        Get.to(() => GuestDetailsScreen(guestId: g.id)),
                  ),
                ),
            SectionTitle(tr('Budget')),
            if (expenses.isEmpty)
              Text(tr('No expenses yet'))
            else
              for (final x in expenses.take(5))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments, color: primaryColor),
                    title: Text(x.title),
                    subtitle: Text('${tr(x.category)} • ${fmtDate(x.date)}'),
                    trailing: Text(fmtMoney(x.amount, app.currency.value)),
                  ),
                ),
            SectionTitle(tr('Tasks')),
            if (tasks.isEmpty)
              Text(tr('No tasks yet'))
            else
              for (final t in tasks.take(5))
                Card(
                  child: CheckboxListTile(
                    value: t.done,
                    onChanged: (_) => app.toggleTask(t),
                    title: Text(t.title,
                        style: TextStyle(
                            decoration:
                                t.done ? TextDecoration.lineThrough : null)),
                    subtitle:
                        Text('${tr(t.priority)} • ${fmtDate(t.deadline)}'),
                  ),
                ),
            const SizedBox(height: 24),
          ],
        ),
      );
    });
  }
  Widget _giftTotalBox(String label, String value, {bool last = false}) =>
      Expanded(
        child: Container(
          margin: EdgeInsets.only(right: last ? 0 : 8),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
              color: const Color(0xFFF1E9D8),
              borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: primaryColor)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 20,
                      color: primaryColor,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      );
}
