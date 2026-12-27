import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'core.dart';
import 'logic.dart';
import 'models.dart';
import 'screens_auth.dart';
import 'screens_events.dart';
import 'screens_guests_budget.dart';
import 'widgets.dart';

// ---------------- Tasks ----------------
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String eventId = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Tasks'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-tasks',
        onPressed: () {
          if (app.activeEvents.isEmpty) {
            snack(tr('Create your first event to get started'));
            Get.to(() => const EventFormScreen());
            return;
          }
          Get.to(() => TaskFormScreen(
              eventId: eventId.isEmpty ? app.activeEvents.first.id : eventId));
        },
        icon: const Icon(Icons.add_task),
        label: Text(tr('Add Task')),
      ),
      body: Obx(() {
        final _ = langRx.value;
        final tasks = eventId.isEmpty ? app.myTasks : app.tasksOf(eventId);
        final sorted = [...tasks]..sort((a, b) {
            if (a.done != b.done) return a.done ? 1 : -1;
            return a.deadline.compareTo(b.deadline);
          });
        final progress = taskProgress(tasks);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: EventSelector(
                  value: eventId,
                  onChanged: (v) => setState(() => eventId = v)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${tr('Progress')}: ${tasks.where((t) => t.done).length}/${tasks.length} ${tr('done')} (${(progress * 100).round()}%)'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        borderRadius: BorderRadius.circular(8),
                        color: primaryColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: sorted.isEmpty
                  ? EmptyState(
                      icon: Icons.task_alt,
                      title: tr('No tasks yet'),
                      subtitle: tr('Add your first task'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                      itemCount: sorted.length,
                      itemBuilder: (ctx, i) {
                        final t = sorted[i];
                        final overdue =
                            !t.done && daysUntil(t.deadline) < 0;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: Checkbox(
                              value: t.done,
                              onChanged: (_) => app.toggleTask(t),
                            ),
                            title: Text(t.title,
                                style: TextStyle(
                                    decoration: t.done
                                        ? TextDecoration.lineThrough
                                        : null)),
                            subtitle: Text(
                              '${app.eventTitle(t.eventId)} • ${tr(t.priority)} • ${fmtDate(t.deadline)}${overdue ? ' • Overdue' : ''}${t.reminder ? ' • 🔔' : ''}',
                              style: TextStyle(
                                  color: overdue ? Colors.red : null),
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'edit') {
                                  Get.to(() => TaskFormScreen(
                                      eventId: t.eventId, existing: t));
                                } else if (v == 'delete') {
                                  if (await confirmDelete(ctx, t.title)) {
                                    app.deleteTask(t.id);
                                    snack(tr('Deleted'));
                                  }
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                    value: 'edit', child: Text(tr('Edit'))),
                                PopupMenuItem(
                                    value: 'delete',
                                    child: Text(tr('Delete'))),
                              ],
                            ),
                            onTap: () => Get.to(() => TaskFormScreen(
                                eventId: t.eventId, existing: t)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class TaskFormScreen extends StatefulWidget {
  final String eventId;
  final TaskModel? existing;
  const TaskFormScreen({super.key, required this.eventId, this.existing});
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final titleC = TextEditingController(text: widget.existing?.title ?? '');
  late final noteC = TextEditingController(text: widget.existing?.note ?? '');
  late String eventId = widget.eventId;
  late String priority = widget.existing?.priority ?? 'Medium';
  late DateTime deadline =
      widget.existing?.deadline ?? DateTime.now().add(const Duration(days: 3));
  late bool reminder = widget.existing?.reminder ?? true;
  late bool done = widget.existing?.done ?? false;

  @override
  void dispose() {
    titleC.dispose();
    noteC.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    if (eventId.isEmpty) {
      snack(tr('Select event'));
      return;
    }
    if (widget.existing == null) {
      app.addTask(TaskModel(
        id: newId(),
        eventId: eventId,
        title: titleC.text.trim(),
        priority: priority,
        deadline: deadline,
        done: done,
        reminder: reminder,
        note: noteC.text.trim(),
      ));
    } else {
      final t = widget.existing!;
      t.eventId = eventId;
      t.title = titleC.text.trim();
      t.priority = priority;
      t.deadline = deadline;
      t.done = done;
      t.reminder = reminder;
      t.note = noteC.text.trim();
      app.updateTask(t);
    }
    Navigator.of(context).pop();
    snack(tr('Saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.existing == null ? tr('Add Task') : tr('Edit Task'))),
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
                    label: tr('Task title'),
                    icon: Icons.task_alt),
                EventSelector(
                  value: eventId,
                  allowAll: false,
                  onChanged: (v) => setState(() => eventId = v),
                ),
                const SizedBox(height: 14),
                dateField(
                  context: context,
                  label: tr('Deadline'),
                  date: deadline,
                  onChanged: (d) => setState(() => deadline = d),
                ),
                ExpansionTile(
                  title: Text(tr('More details (optional)')),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    dropdownField(
                      label: tr('Priority'),
                      value: priority,
                      items: priorityOptions,
                      onChanged: (v) => setState(() => priority = v),
                    ),
                    SwitchListTile(
                      title: Text(tr('Reminder')),
                      value: reminder,
                      onChanged: (v) => setState(() => reminder = v),
                    ),
                    SwitchListTile(
                      title: Text(tr('Completed')),
                      value: done,
                      onChanged: (v) => setState(() => done = v),
                    ),
                    formField(
                        controller: noteC,
                        label: tr('Note'),
                        icon: Icons.note,
                        validator: (_) => null),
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

// ---------------- Calendar ----------------
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  String mode = 'Month';
  DateTime focused = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selected = DateTime.now();

  List<EventModel> eventsOn(DateTime day) => app.activeEvents
      .where((e) =>
          e.date.year == day.year &&
          e.date.month == day.month &&
          e.date.day == day.day)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Calendar'))),
      body: Obx(() {
        final _ = langRx.value;
        final next = nextEvent(app.activeEvents);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'Month', label: Text(tr('Month'))),
                ButtonSegment(value: 'Week', label: Text(tr('Week'))),
                ButtonSegment(value: 'Day', label: Text(tr('Day'))),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setState(() => mode = s.first),
            ),
            const SizedBox(height: 14),
            if (mode == 'Month') _monthView(),
            if (mode == 'Week') _weekView(),
            if (mode == 'Day') _dayHeader(),
            SectionTitle(fmtDate(selected)),
            ..._dayEvents(),
            if (next != null) ...[
              SectionTitle(tr('Next Event')),
              Card(
                color: primaryColor,
                child: ListTile(
                  title: Text(next.title,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('${fmtDate(next.date)} • ${countdownLabel(next)}',
                      style: const TextStyle(color: Colors.white70)),
                  trailing: const Icon(Icons.arrow_forward,
                      color: Colors.white),
                  onTap: () =>
                      Get.to(() => EventDetailScreen(eventId: next.id)),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }

  List<Widget> _dayEvents() {
    final list = eventsOn(selected);
    if (list.isEmpty) {
      return [Text(tr('No events on this day'))];
    }
    return list.map((e) => EventCard(event: e)).toList();
  }

  Widget _dayHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () =>
              setState(() => selected = selected.subtract(const Duration(days: 1))),
        ),
        Text(fmtDate(selected),
            style: Theme.of(context).textTheme.titleMedium),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () =>
              setState(() => selected = selected.add(const Duration(days: 1))),
        ),
      ],
    );
  }

  Widget _weekView() {
    final monday =
        selected.subtract(Duration(days: selected.weekday - 1));
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(
              () => selected = selected.subtract(const Duration(days: 7))),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _dayCell(monday.add(Duration(days: i)))),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () =>
              setState(() => selected = selected.add(const Duration(days: 7))),
        ),
      ],
    );
  }

  Widget _dayCell(DateTime day) {
    final isSelected = day.year == selected.year &&
        day.month == selected.month &&
        day.day == selected.day;
    final hasEvent = eventsOn(day).isNotEmpty;
    return InkWell(
      onTap: () => setState(() => selected = day),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text('${day.day}',
                style: TextStyle(
                    color: isSelected ? Colors.white : null,
                    fontWeight: FontWeight.bold)),
            if (hasEvent)
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? Colors.white : primaryColor,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _monthView() {
    final first = DateTime(focused.year, focused.month, 1);
    final daysInMonth = DateTime(focused.year, focused.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cells = leading + daysInMonth;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() =>
                  focused = DateTime(focused.year, focused.month - 1)),
            ),
            Text('${focused.month}/${focused.year}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() =>
                  focused = DateTime(focused.year, focused.month + 1)),
            ),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, childAspectRatio: 0.95),
          itemCount: cells,
          itemBuilder: (ctx, i) {
            if (i < leading) return const SizedBox.shrink();
            final day = DateTime(focused.year, focused.month, i - leading + 1);
            return _dayCell(day);
          },
        ),
      ],
    );
  }
}

// ---------------- Invitations ----------------
class InvitationsScreen extends StatefulWidget {
  final String? eventId;
  const InvitationsScreen({super.key, this.eventId});
  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  late String eventId = widget.eventId ??
      (app.activeEvents.isEmpty ? '' : app.activeEvents.first.id);
  int template = 0;
  final messageC = TextEditingController();

  static const templateColors = [
    Color(0xFF6C3CE9),
    Color(0xFFEC4899),
    Color(0xFF0F766E),
    Color(0xFF1F2937),
  ];
  static const templateNames = ['Royal Purple', 'Rose', 'Emerald', 'Classic Dark'];

  @override
  void dispose() {
    messageC.dispose();
    super.dispose();
  }

  String invitationText(EventModel e) {
    final msg = messageC.text.trim();
    return '${tr('You are invited!')}\n\n${e.title}\n'
        '${fmtDate(e.date)}${e.time.isEmpty ? '' : ' • ${e.time}'}\n'
        '${e.venue.isEmpty ? '' : '${e.venue}\n'}'
        '${msg.isEmpty ? (e.description.isEmpty ? '' : '\n${e.description}') : '\n$msg'}'
        '\n\n— ${app.currentUser.value?.name ?? 'Eventify'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Invitations'))),
      body: Obx(() {
        final _ = langRx.value;
        if (app.activeEvents.isEmpty) {
          return EmptyState(
            icon: Icons.mail_outline,
            title: tr('No events yet'),
            subtitle: tr('Create your first event to get started'),
            actionLabel: tr('New Event'),
            onAction: () => Get.to(() => const EventFormScreen()),
          );
        }
        final e = app.eventById(eventId) ?? app.activeEvents.first;
        final color = templateColors[template];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EventSelector(
              value: e.id,
              allowAll: false,
              onChanged: (v) => setState(() => eventId = v),
            ),
            SectionTitle(tr('Template')),
            Wrap(
              spacing: 10,
              children: [
                for (var i = 0; i < templateColors.length; i++)
                  ChoiceChip(
                    label: Text(templateNames[i]),
                    selected: template == i,
                    selectedColor: templateColors[i].withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => template = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: messageC,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr('Custom message'),
                prefixIcon: const Icon(Icons.message),
              ),
              onChanged: (_) => setState(() {}),
            ),
            SectionTitle(tr('Preview')),
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(categoryIcon(e.category),
                      color: Colors.white, size: 44),
                  const SizedBox(height: 12),
                  Text(tr('You are invited!'),
                      style: const TextStyle(
                          color: Colors.white70, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Text(e.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                      '${fmtDate(e.date)}${e.time.isEmpty ? '' : ' • ${e.time}'}',
                      style: const TextStyle(color: Colors.white)),
                  if (e.venue.isNotEmpty)
                    Text(e.venue,
                        style: const TextStyle(color: Colors.white)),
                  if (messageC.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(messageC.text.trim(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                  ],
                  const SizedBox(height: 16),
                  Text(app.currentUser.value?.name ?? '',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => SharePlus.instance.share(ShareParams(text: invitationText(e))),
                    icon: const Icon(Icons.share),
                    label: Text(tr('Share')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                          ClipboardData(text: invitationText(e)));
                      snack(tr('Copied'));
                    },
                    icon: const Icon(Icons.copy),
                    label: Text(tr('Copy')),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

// ---------------- Vendors ----------------
class VendorsScreen extends StatefulWidget {
  const VendorsScreen({super.key});
  @override
  State<VendorsScreen> createState() => _VendorsScreenState();
}

class _VendorsScreenState extends State<VendorsScreen> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Vendors'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-vendors',
        onPressed: () => Get.to(() => const VendorFormScreen()),
        icon: const Icon(Icons.add_business),
        label: Text(tr('Add Vendor')),
      ),
      body: Obx(() {
        final _ = langRx.value;
        final list = app.myVendors
            .where((v) =>
                v.name.toLowerCase().contains(query.toLowerCase()) ||
                v.category.toLowerCase().contains(query.toLowerCase()))
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: tr('Search vendors'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      icon: Icons.storefront_outlined,
                      title: tr('No vendors yet'),
                      subtitle: tr('Add your first vendor'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final v = list[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  primaryColor.withValues(alpha: 0.12),
                              child: const Icon(Icons.storefront,
                                  color: primaryColor),
                            ),
                            title: Text(v.name),
                            subtitle: Text(
                                '${tr(v.category)}${v.phone.isEmpty ? '' : ' • ${v.phone}'}${v.rating > 0 ? ' • ★ ${v.rating.toStringAsFixed(1)}' : ''}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (v.booked)
                                  Chip(
                                      label: Text(tr('Booked')),
                                      visualDensity: VisualDensity.compact),
                                PopupMenuButton<String>(
                                  onSelected: (action) async {
                                    if (action == 'edit') {
                                      Get.to(() =>
                                          VendorFormScreen(existing: v));
                                    } else if (action == 'delete') {
                                      if (await confirmDelete(ctx, v.name)) {
                                        app.deleteVendor(v.id);
                                        snack(tr('Deleted'));
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                        value: 'edit',
                                        child: Text(tr('Edit'))),
                                    PopupMenuItem(
                                        value: 'delete',
                                        child: Text(tr('Delete'))),
                                  ],
                                ),
                              ],
                            ),
                            onTap: () =>
                                Get.to(() => VendorFormScreen(existing: v)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class VendorFormScreen extends StatefulWidget {
  final VendorModel? existing;
  const VendorFormScreen({super.key, this.existing});
  @override
  State<VendorFormScreen> createState() => _VendorFormScreenState();
}

class _VendorFormScreenState extends State<VendorFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final nameC = TextEditingController(text: widget.existing?.name ?? '');
  late final phoneC =
      TextEditingController(text: widget.existing?.phone ?? '');
  late final emailC =
      TextEditingController(text: widget.existing?.email ?? '');
  late final priceC = TextEditingController(
      text: (widget.existing?.price ?? 0) == 0
          ? ''
          : widget.existing!.price.toStringAsFixed(0));
  late final noteC = TextEditingController(text: widget.existing?.note ?? '');
  late String category = widget.existing?.category ?? 'Catering';
  late double rating = widget.existing?.rating ?? 0;
  late bool booked = widget.existing?.booked ?? false;

  @override
  void dispose() {
    nameC.dispose();
    phoneC.dispose();
    emailC.dispose();
    priceC.dispose();
    noteC.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final price = double.tryParse(priceC.text.trim()) ?? 0;
    if (widget.existing == null) {
      app.addVendor(VendorModel(
        id: newId(),
        ownerEmail: app.myEmail,
        name: nameC.text.trim(),
        category: category,
        phone: phoneC.text.trim(),
        email: emailC.text.trim(),
        price: price,
        rating: rating,
        booked: booked,
        note: noteC.text.trim(),
      ));
    } else {
      final v = widget.existing!;
      v.name = nameC.text.trim();
      v.category = category;
      v.phone = phoneC.text.trim();
      v.email = emailC.text.trim();
      v.price = price;
      v.rating = rating;
      v.booked = booked;
      v.note = noteC.text.trim();
      app.updateVendor(v);
    }
    Navigator.of(context).pop();
    snack(tr('Saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.existing == null ? tr('Add Vendor') : tr('Edit Vendor'))),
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
                    controller: nameC,
                    label: tr('Vendor name'),
                    icon: Icons.storefront),
                dropdownField(
                  label: tr('Category'),
                  value: category,
                  items: vendorCategories,
                  onChanged: (v) => setState(() => category = v),
                ),
                ExpansionTile(
                  title: Text(tr('More details (optional)')),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    formField(
                        controller: phoneC,
                        label: tr('Phone'),
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        validator: (_) => null),
                    formField(
                      controller: emailC,
                      label: tr('Email'),
                      icon: Icons.email,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? null
                          : isValidEmail(v)
                              ? null
                              : tr('Enter a valid email'),
                    ),
                    formField(
                      controller: priceC,
                      label: tr('Price'),
                      icon: Icons.attach_money,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        return double.tryParse(v.trim()) == null
                            ? 'Enter a valid amount'
                            : null;
                      },
                    ),
                    Row(
                      children: [
                        Text('${tr('Rating')}: '),
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            icon: Icon(
                              i <= rating ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                            ),
                            onPressed: () =>
                                setState(() => rating = i.toDouble()),
                          ),
                      ],
                    ),
                    SwitchListTile(
                      title: Text(tr('Booked')),
                      value: booked,
                      onChanged: (v) => setState(() => booked = v),
                    ),
                    formField(
                        controller: noteC,
                        label: tr('Note'),
                        icon: Icons.note,
                        validator: (_) => null),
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

// ---------------- Notifications ----------------
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: tr('Mark all read'),
            onPressed: () {
              app.markAllRead();
              snack(tr('Saved'));
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: tr('Clear all'),
            onPressed: () async {
              if (await confirmDelete(context, tr('Notifications'))) {
                app.clearNotices();
                snack(tr('Deleted'));
              }
            },
          ),
        ],
      ),
      body: Obx(() {
        final _ = langRx.value;
        final list = app.myNotices;
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.notifications_off_outlined,
            title: tr('No notifications'),
            subtitle: tr('Upcoming event and task reminders will appear here.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (ctx, i) {
            final n = list[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: n.read
                      ? Colors.grey.withValues(alpha: 0.15)
                      : primaryColor.withValues(alpha: 0.15),
                  child: Icon(Icons.notifications,
                      color: n.read ? Colors.grey : primaryColor),
                ),
                title: Text(n.title,
                    style: TextStyle(
                        fontWeight:
                            n.read ? FontWeight.normal : FontWeight.bold)),
                subtitle: Text('${n.body}\n${fmtDate(n.date)}'),
                isThreeLine: true,
              ),
            );
          },
        );
      }),
    );
  }
}

// ---------------- Reports ----------------
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String eventId = '';

  Future<void> exportPdf() async {
    final expenses =
        eventId.isEmpty ? app.myExpenses : app.expensesOf(eventId);
    final guests = eventId.isEmpty ? app.myGuests : app.guestsOf(eventId);
    final tasks = eventId.isEmpty ? app.myTasks : app.tasksOf(eventId);
    final totals = guestTotals(guests);
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Text('Eventify Report',
              style:
                  pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          pw.Text(eventId.isEmpty
              ? 'All events'
              : app.eventTitle(eventId)),
          pw.SizedBox(height: 16),
          pw.Text('Guests: ${totals.total} '
              '(Accepted ${totals.accepted}, Pending ${totals.pending}, '
              'Declined ${totals.declined}, Checked in ${totals.checkedIn})'),
          pw.Text('Tasks: ${tasks.where((t) => t.done).length}/${tasks.length} done'),
          pw.Text('Total spent: ${totalSpent(expenses).toStringAsFixed(0)} '
              '${app.currency.value}'),
          pw.Text('Total gift money: '
              '${totals.giftMoneyTotal.toStringAsFixed(0)} '
              '${app.currency.value} '
              '(${totals.giftGivers} guests gave)'),
          pw.Text('Gift items: ${totals.giftItemCount}'
              '${totals.giftItemCount == 0 ? '' : ' (${giftItemGuests(guests).map((g) => '${g.name}: ${g.giftItem}').join(', ')})'}'),
          pw.SizedBox(height: 16),
          pw.Text('Expenses',
              style:
                  pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.TableHelper.fromTextArray(
            headers: ['Title', 'Category', 'Amount', 'Paid'],
            data: [
              for (final x in expenses)
                [
                  x.title,
                  x.category,
                  x.amount.toStringAsFixed(0),
                  x.paid ? 'Yes' : 'No'
                ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Guests',
              style:
                  pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.TableHelper.fromTextArray(
            headers: [
              'Name',
              'Age',
              'Blood Group',
              'Contact',
              'RSVP',
              'Checked in',
              'Gift money',
              'Gift item'
            ],
            data: [
              for (final g in guests)
                [
                  g.name,
                  g.age > 0 ? '${g.age}' : '',
                  g.bloodGroup,
                  g.phone,
                  g.rsvp,
                  g.checkedIn ? 'Yes' : 'No',
                  g.giftMoney.toStringAsFixed(0),
                  g.giftItem
                ],
            ],
          ),
        ],
      ),
    );
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/eventify_report.pdf');
      await file.writeAsBytes(await doc.save());
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Eventify Report'));
    } catch (_) {
      snack('PDF export failed on this device');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Reports'))),
      body: Obx(() {
        final _ = langRx.value;
        final currency = app.currency.value;
        final expenses =
            eventId.isEmpty ? app.myExpenses : app.expensesOf(eventId);
        final guests = eventId.isEmpty ? app.myGuests : app.guestsOf(eventId);
        final tasks = eventId.isEmpty ? app.myTasks : app.tasksOf(eventId);
        final byCat = expenseByCategory(expenses);
        final totals = guestTotals(guests);
        final byEventCat = eventsByCategory(app.activeEvents);
        final maxCat = byCat.values.isEmpty
            ? 1.0
            : byCat.values.reduce((a, b) => a > b ? a : b);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EventSelector(
                value: eventId,
                onChanged: (v) => setState(() => eventId = v)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: exportPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(tr('Export PDF')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => shareCsvFile('eventify_expenses.csv',
                        expensesToCsv(expenses, app.eventTitle)),
                    icon: const Icon(Icons.table_chart),
                    label: Text(tr('Export CSV')),
                  ),
                ),
              ],
            ),
            SectionTitle(tr('Expenses by category')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: byCat.isEmpty
                    ? Text(tr('No expenses yet'))
                    : SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            maxY: maxCat * 1.2,
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final i = value.toInt();
                                    if (i < 0 || i >= byCat.length) {
                                      return const SizedBox.shrink();
                                    }
                                    final label = byCat.keys.elementAt(i);
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        label.length > 8
                                            ? label.substring(0, 8)
                                            : label,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: [
                              for (var i = 0; i < byCat.length; i++)
                                BarChartGroupData(x: i, barRods: [
                                  BarChartRodData(
                                    toY: byCat.values.elementAt(i),
                                    color:
                                        eventColors[i % eventColors.length],
                                    width: 22,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ]),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            for (final entry in byCat.entries)
              ListTile(
                dense: true,
                title: Text(tr(entry.key)),
                trailing: Text(fmtMoney(entry.value, currency)),
              ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.card_giftcard,
                    color: Color(0xFF10B981)),
                title: Text(tr('Total gift money')),
                subtitle: Text(
                    '${totals.giftGivers} ${tr('Guests')} • ${tr('Gift items')}: ${totals.giftItemCount}${totals.giftItemCount == 0 ? '' : '\n${giftItemGuests(guests).map((g) => '${g.name}: ${g.giftItem}').join(', ')}'}'),
                trailing: Text(
                  fmtMoney(totals.giftMoneyTotal, currency),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            SectionTitle(tr('Guests by RSVP')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _reportRow(tr('Accepted'), totals.accepted, totals.total,
                        Colors.green),
                    _reportRow(tr('Pending'), totals.pending, totals.total,
                        Colors.orange),
                    _reportRow(tr('Maybe'), totals.maybe, totals.total,
                        Colors.blue),
                    _reportRow(tr('Declined'), totals.declined, totals.total,
                        Colors.red),
                    _reportRow(tr('Checked in'), totals.checkedIn,
                        totals.total, primaryColor),
                  ],
                ),
              ),
            ),
            SectionTitle(tr('Task progress')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${tasks.where((t) => t.done).length}/${tasks.length} ${tr('done')}'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: taskProgress(tasks),
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                      color: primaryColor,
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle(tr('Events by category')),
            if (byEventCat.isEmpty)
              Text(tr('No events yet'))
            else
              for (final entry in byEventCat.entries)
                ListTile(
                  dense: true,
                  leading: Icon(categoryIcon(entry.key), color: primaryColor),
                  title: Text(tr(entry.key)),
                  trailing: Text('${entry.value}'),
                ),
            const SizedBox(height: 24),
          ],
        );
      }),
    );
  }

  Widget _reportRow(String label, int value, int total, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label)),
          Expanded(
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : value / total,
              minHeight: 9,
              borderRadius: BorderRadius.circular(8),
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(width: 10),
          Text('$value'),
        ],
      ),
    );
  }
}

// ---------------- Settings / Info / Profile edit ----------------
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings'))),
      body: Obx(() {
        final _ = langRx.value;
        final dark = app.darkMode.value;
        final currency = app.currency.value;
        final notif = app.notificationsOn.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionTitle(tr('Language')),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'bn', label: Text('বাংলা')),
              ],
              selected: {langRx.value},
              onSelectionChanged: (s) => app.setLanguage(s.first),
            ),
            SectionTitle(tr('Theme')),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(tr('Light'))),
                ButtonSegment(value: true, label: Text(tr('Dark'))),
              ],
              selected: {dark},
              onSelectionChanged: (s) => app.setDark(s.first),
            ),
            SectionTitle(tr('Currency')),
            Wrap(
              spacing: 10,
              children: [
                for (final c in ['BDT', 'USD', 'EUR', 'INR'])
                  ChoiceChip(
                    label: Text(c),
                    selected: currency == c,
                    onSelected: (_) => app.setCurrency(c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: Text(tr('Notifications')),
                subtitle: const Text(
                    'Event and task reminders on this device'),
                value: notif,
                onChanged: app.setNotifications,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip),
                    title: Text(tr('Privacy Policy')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const InfoScreen(kind: 'privacy')),
                  ),
                  ListTile(
                    leading: const Icon(Icons.description),
                    title: Text(tr('Terms & Conditions')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const InfoScreen(kind: 'terms')),
                  ),
                  ListTile(
                    leading: const Icon(Icons.info),
                    title: Text(tr('About')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const InfoScreen(kind: 'about')),
                  ),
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
}

class InfoScreen extends StatelessWidget {
  final String kind;
  const InfoScreen({super.key, required this.kind});
  @override
  Widget build(BuildContext context) {
    final isBn = langRx.value == 'bn';
    final title = switch (kind) {
      'privacy' => tr('Privacy Policy'),
      'terms' => tr('Terms & Conditions'),
      _ => tr('About'),
    };
    final body = switch (kind) {
      'privacy' => isBn
          ? 'Eventify অফলাইন-ফার্স্ট অ্যাপ। আপনার অ্যাকাউন্ট, ইভেন্ট, অতিথি, বাজেট, কাজ ও ভেন্ডরের সব তথ্য শুধু এই ডিভাইসে সংরক্ষিত থাকে। কোনো তথ্য সার্ভারে পাঠানো হয় না। পাসওয়ার্ড হ্যাশ করে রাখা হয়, আসল পাসওয়ার্ড সংরক্ষণ করা হয় না। অ্যাপ আনইনস্টল করলে ডিভাইসের তথ্য মুছে যাবে।'
          : 'Eventify is an offline-first app. Your account, events, guests, budget, tasks and vendors are stored only on this device. No data is sent to any server. Passwords are stored hashed, never in plain text. Uninstalling the app removes the data on this device.',
      'terms' => isBn
          ? 'Eventify ব্যবহার করে আপনি সম্মত হচ্ছেন যে এটি একটি লোকাল পরিকল্পনা টুল। আপনার তথ্যের ব্যাকআপ রাখার দায়িত্ব আপনার। ডিভাইস হারালে বা অ্যাপ মুছে ফেললে তথ্য ফেরত পাওয়া যাবে না, কারণ কোনো ক্লাউড ব্যাকআপ নেই।'
          : 'By using Eventify you agree that it is a local planning tool. Keeping a backup of your data is your responsibility. If the device is lost or the app is removed, data cannot be recovered because there is no cloud backup.',
      _ => isBn
          ? 'Eventify — ইভেন্ট পরিকল্পনা ও ব্যবস্থাপনা অ্যাপ।\n\nইভেন্ট, অতিথি ও RSVP, বাজেট ও খরচ, কাজ, ক্যালেন্ডার, আমন্ত্রণপত্র, ভেন্ডর, রিমাইন্ডার এবং রিপোর্ট — সব এক জায়গায়, অফলাইনে।\n\nসংস্করণ $appVersion'
          : 'Eventify — Event Planning & Management App.\n\nEvents, guests & RSVP, budget & expenses, tasks, calendar, invitations, vendors, reminders and reports — all in one place, fully offline.\n\nVersion $appVersion',
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: primaryColor,
                child: Icon(Icons.event_available,
                    color: Colors.white, size: 36),
              ),
            ),
            const SizedBox(height: 20),
            Text(body, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final formKey = GlobalKey<FormState>();
  late final nameC =
      TextEditingController(text: app.currentUser.value?.name ?? '');
  late final phoneC =
      TextEditingController(text: app.currentUser.value?.phone ?? '');
  late String photoPath = app.currentUser.value?.photoPath ?? '';

  @override
  void dispose() {
    nameC.dispose();
    phoneC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Edit Profile'))),
      body: Obx(() {
        final _ = langRx.value;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: primaryColor.withValues(alpha: 0.15),
                        backgroundImage:
                            photoPath.isNotEmpty && File(photoPath).existsSync()
                                ? FileImage(File(photoPath))
                                : null,
                        child: photoPath.isEmpty
                            ? const Icon(Icons.person,
                                size: 44, color: primaryColor)
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: primaryColor,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.camera_alt,
                                size: 16, color: Colors.white),
                            onPressed: () async {
                              final path = await pickImagePath();
                              if (path.isNotEmpty) {
                                setState(() => photoPath = path);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                formField(
                    controller: nameC,
                    label: tr('Full name'),
                    icon: Icons.person),
                formField(
                    controller: phoneC,
                    label: tr('Phone'),
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (_) => null),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: Text(app.myEmail),
                  subtitle: Text(tr('Email')),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    app.updateProfile(nameC.text, phoneC.text, photoPath);
                    Navigator.of(context).pop();
                    snack(tr('Saved'));
                  },
                  child: Text(tr('Save')),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
