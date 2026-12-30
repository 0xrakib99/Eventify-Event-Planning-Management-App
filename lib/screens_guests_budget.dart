import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'core.dart';
import 'logic.dart';
import 'models.dart';
import 'screens_events.dart';
import 'widgets.dart';

Future<void> shareCsvFile(String filename, String content) async {
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: filename));
  } catch (_) {
    await SharePlus.instance.share(ShareParams(text: content));
  }
}

class GuestsScreen extends StatelessWidget {
  const GuestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Guests'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-guests',
        onPressed: () {
          if (app.activeEvents.isEmpty) {
            snack(tr('Create your first event to get started'));
            Get.to(() => const EventFormScreen());
            return;
          }
          Get.to(() => GuestFormScreen(eventId: app.activeEvents.first.id));
        },
        icon: const Icon(Icons.person_add),
        label: Text(tr('Add Guest')),
      ),
      body: Obx(() {
        final _ = langRx.value;
        final list = app.myGuests;
        final totals = guestTotals(list);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          children: [
            // Guest count system (v18): Invited / Yes / Pending /
            // Total Guests, auto-counted from the guest list.
            Card(
              key: const Key('guest-counts'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Counts').toUpperCase(),
                        style: const TextStyle(
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                            color: primaryColor)),
                    const SizedBox(height: 12),
                    Row(children: [
                      _guestCountBox(tr('Invited'), totals.total),
                      _guestCountBox(tr('Yes'), totals.accepted),
                      _guestCountBox(tr('Pending'), totals.pending),
                      _guestCountBox(
                          tr('Total Guests'), totals.expectedPeople),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              EmptyState(
                icon: Icons.people_outline,
                title: tr('No guests yet'),
                subtitle: tr('Add your first guest'),
              )
            else
              // Guest list: name, and only the address under it (v18).
              for (final g in list)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(g.name),
                    subtitle:
                        Text(g.address.isEmpty ? tr('Not given') : g.address),
                    onTap: () =>
                        Get.to(() => GuestDetailsScreen(guestId: g.id)),
                  ),
                ),
          ],
        );
      }),
    );
  }
  Widget _guestCountBox(String label, int value) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
              color: const Color(0xFFF1E9D8),
              borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text(label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 10, letterSpacing: 0.8, color: primaryColor)),
            const SizedBox(height: 4),
            Text('$value',
                style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 20,
                    color: primaryColor,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class GuestDetailsScreen extends StatelessWidget {
  final String guestId;
  const GuestDetailsScreen({super.key, required this.guestId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Guest Details'))),
      body: Obx(() {
        final _ = langRx.value;
        GuestModel? g;
        for (final x in app.guests) {
          if (x.id == guestId) g = x;
        }
        if (g == null) {
          return Center(child: Text(tr('No guests yet')));
        }
        final guest = g;
        Widget row(IconData icon, String label, String value) => Card(
              child: ListTile(
                leading: Icon(icon, color: primaryColor),
                title: Text(label),
                subtitle: Text(value.isEmpty ? tr('Not given') : value),
              ),
            );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            row(Icons.person, tr('Name'), guest.name),
            row(Icons.home_outlined, tr('Address'), guest.address),
            row(Icons.phone, tr('Contact'), guest.phone),
            row(Icons.bloodtype, tr('Blood group'), guest.bloodGroup),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Get.to(() => GuestFormScreen(
                  eventId: guest.eventId, existing: guest)),
              icon: const Icon(Icons.edit),
              label: Text(tr('Edit')),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                if (await confirmDelete(context, guest.name)) {
                  app.deleteGuest(guest.id);
                  if (context.mounted) Navigator.of(context).pop();
                  snack(tr('Deleted'));
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('Delete')),
            ),
          ],
        );
      }),
    );
  }
}

class GuestFormScreen extends StatefulWidget {
  final String eventId;
  final GuestModel? existing;
  const GuestFormScreen({super.key, required this.eventId, this.existing});
  @override
  State<GuestFormScreen> createState() => _GuestFormScreenState();
}

class _GuestFormScreenState extends State<GuestFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final nameC = TextEditingController(text: widget.existing?.name ?? '');
  late final addressC =
      TextEditingController(text: widget.existing?.address ?? '');
  late final phoneC =
      TextEditingController(text: widget.existing?.phone ?? '');
  late String bloodGroup = widget.existing?.bloodGroup ?? '';
  late final giftItemC =
      TextEditingController(text: widget.existing?.giftItem ?? '');
  late final giftC = TextEditingController(
      text: (widget.existing?.giftMoney ?? 0) == 0
          ? ''
          : widget.existing!.giftMoney.toStringAsFixed(0));
  late String eventId = widget.eventId;

  @override
  void dispose() {
    nameC.dispose();
    addressC.dispose();
    phoneC.dispose();
    giftC.dispose();
    giftItemC.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    if (eventId.isEmpty) {
      snack(tr('Select event'));
      return;
    }
    final gift = giftC.text.trim().isEmpty
        ? 0.0
        : (parseMoneyInput(giftC.text) ?? 0);
    if (widget.existing == null) {
      app.addGuest(GuestModel(
        id: newId(),
        eventId: eventId,
        name: nameC.text.trim(),
        address: addressC.text.trim(),
        bloodGroup: bloodGroup,
        phone: phoneC.text.trim(),
        giftMoney: gift,
        giftItem: giftItemC.text.trim(),
      ));
    } else {
      // Only the visible fields change; older hidden data (age, RSVP,
      // check-in, etc.) stays intact.
      final g = widget.existing!;
      g.eventId = eventId;
      g.name = nameC.text.trim();
      g.address = addressC.text.trim();
      g.bloodGroup = bloodGroup;
      g.phone = phoneC.text.trim();
      g.giftMoney = gift;
      g.giftItem = giftItemC.text.trim();
      app.updateGuest(g);
    }
    Navigator.of(context).pop();
    snack(tr('Saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.existing == null ? tr('Add Guest') : tr('Edit Guest'))),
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
                    label: tr('Guest name'),
                    icon: Icons.person),
                formField(
                    controller: addressC,
                    label: tr('Address (optional)'),
                    icon: Icons.home_outlined,
                    validator: (_) => null),
                formField(
                    controller: phoneC,
                    label: tr('Contact (Phone)'),
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    validator: (_) => null),
                dropdownField(
                  label: tr('Blood group (optional)'),
                  value: bloodGroup.isEmpty ? 'Not given' : bloodGroup,
                  items: const ['Not given', ...bloodGroupOptions],
                  onChanged: (v) =>
                      setState(() => bloodGroup = v == 'Not given' ? '' : v),
                ),
                EventSelector(
                  value: eventId,
                  allowAll: false,
                  onChanged: (v) => setState(() => eventId = v),
                ),
                const SizedBox(height: 14),
                formField(
                  controller: giftC,
                  label: tr('Gift money (optional)'),
                  icon: Icons.card_giftcard,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? null
                      : parseMoneyInput(v) == null
                          ? tr('Enter a valid amount')
                          : null,
                ),
                formField(
                    controller: giftItemC,
                    label: tr('Gift item (optional, e.g. Glass)'),
                    icon: Icons.redeem,
                    validator: (_) => null),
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

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String eventId = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Budget')),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: tr('Export CSV'),
            onPressed: () {
              final list = eventId.isEmpty
                  ? app.myExpenses
                  : app.expensesOf(eventId);
              if (list.isEmpty) {
                snack(tr('No expenses yet'));
                return;
              }
              shareCsvFile('eventify_expenses.csv',
                  expensesToCsv(list, app.eventTitle));
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-budget',
        onPressed: () {
          if (app.activeEvents.isEmpty) {
            snack(tr('Create your first event to get started'));
            Get.to(() => const EventFormScreen());
            return;
          }
          Get.to(() => ExpenseFormScreen(
              eventId: eventId.isEmpty ? app.activeEvents.first.id : eventId));
        },
        icon: const Icon(Icons.add),
        label: Text(tr('Add Expense')),
      ),
      body: Obx(() {
        final _ = langRx.value;
        final currency = app.currency.value;
        final expenses =
            eventId.isEmpty ? app.myExpenses : app.expensesOf(eventId);
        final limit = eventId.isEmpty
            ? app.activeEvents.fold(0.0, (s, e) => s + e.budgetLimit)
            : (app.eventById(eventId)?.budgetLimit ?? 0);
        final spent = totalSpent(expenses);
        final remaining = budgetRemaining(limit, expenses);
        final byCat = expenseByCategory(expenses);
        final sorted = [...expenses]
          ..sort((a, b) => b.date.compareTo(a.date));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          children: [
            EventSelector(
              value: eventId,
              onChanged: (v) => setState(() => eventId = v),
            ),
            const SizedBox(height: 14),
            Card(
              color: primaryColor,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Budget Left'),
                        style: const TextStyle(color: Colors.white70)),
                    Text(fmtMoney(remaining, currency),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: budgetUsedPercent(limit, expenses),
                      backgroundColor: Colors.white24,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${tr('Budget limit')}: ${fmtMoney(limit, currency)}  •  ${tr('Spent')}: ${fmtMoney(spent, currency)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      '${tr('Paid')}: ${fmtMoney(totalPaid(expenses), currency)}  •  ${tr('Unpaid')}: ${fmtMoney(totalUnpaid(expenses), currency)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            if (byCat.isNotEmpty) ...[
              SectionTitle(tr('Expenses by category')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    height: 190,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 42,
                        sections: [
                          for (var i = 0; i < byCat.length; i++)
                            PieChartSectionData(
                              value: byCat.values.elementAt(i),
                              color: eventColors[i % eventColors.length],
                              title:
                                  '${(byCat.values.elementAt(i) / (spent == 0 ? 1 : spent) * 100).round()}%',
                              radius: 58,
                              titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < byCat.length; i++)
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 7,
                    backgroundColor: eventColors[i % eventColors.length],
                  ),
                  title: Text(tr(byCat.keys.elementAt(i))),
                  trailing: Text(
                      fmtMoney(byCat.values.elementAt(i), currency)),
                ),
            ],
            SectionTitle(tr('Budget')),
            if (sorted.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: tr('No expenses yet'),
                  subtitle: tr('Add your first expense'),
                ),
              )
            else
              for (final x in sorted)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: primaryColor.withValues(alpha: 0.12),
                      child: const Icon(Icons.payments, color: primaryColor),
                    ),
                    title: Text(x.title),
                    subtitle: Text(
                        '${app.eventTitle(x.eventId)} • ${tr(x.category)} • ${tr(x.paymentMethod)} • ${x.paid ? tr('Paid') : tr('Unpaid')}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(fmtMoney(x.amount, currency),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              Get.to(() => ExpenseFormScreen(
                                  eventId: x.eventId, existing: x));
                            } else if (v == 'delete') {
                              if (await confirmDelete(context, x.title)) {
                                app.deleteExpense(x.id);
                                snack(tr('Deleted'));
                              }
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'edit', child: Text(tr('Edit'))),
                            PopupMenuItem(
                                value: 'delete', child: Text(tr('Delete'))),
                          ],
                        ),
                      ],
                    ),
                    onTap: () => Get.to(() =>
                        ExpenseFormScreen(eventId: x.eventId, existing: x)),
                  ),
                ),
          ],
        );
      }),
    );
  }
}

class ExpenseFormScreen extends StatefulWidget {
  final String eventId;
  final ExpenseModel? existing;
  const ExpenseFormScreen({super.key, required this.eventId, this.existing});
  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final titleC = TextEditingController(text: widget.existing?.title ?? '');
  late final amountC = TextEditingController(
      text: widget.existing == null
          ? ''
          : widget.existing!.amount.toStringAsFixed(0));
  late final noteC = TextEditingController(text: widget.existing?.note ?? '');
  late String eventId = widget.eventId;
  late String category = widget.existing?.category ?? 'Venue';
  late String payment = widget.existing?.paymentMethod ?? 'Cash';
  late bool paid = widget.existing?.paid ?? true;
  late DateTime date = widget.existing?.date ?? DateTime.now();

  @override
  void dispose() {
    titleC.dispose();
    amountC.dispose();
    noteC.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    if (eventId.isEmpty) {
      snack(tr('Select event'));
      return;
    }
    final amount = double.parse(amountC.text.trim());
    if (widget.existing == null) {
      app.addExpense(ExpenseModel(
        id: newId(),
        eventId: eventId,
        title: titleC.text.trim(),
        category: category,
        amount: amount,
        paymentMethod: payment,
        paid: paid,
        date: date,
        note: noteC.text.trim(),
      ));
    } else {
      final x = widget.existing!;
      x.eventId = eventId;
      x.title = titleC.text.trim();
      x.category = category;
      x.amount = amount;
      x.paymentMethod = payment;
      x.paid = paid;
      x.date = date;
      x.note = noteC.text.trim();
      app.updateExpense(x);
    }
    Navigator.of(context).pop();
    snack(tr('Saved'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.existing == null
              ? tr('Add Expense')
              : tr('Edit Expense'))),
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
                    label: tr('Expense title'),
                    icon: Icons.payments),
                formField(
                  controller: amountC,
                  label: tr('Amount'),
                  icon: Icons.attach_money,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                EventSelector(
                  value: eventId,
                  allowAll: false,
                  onChanged: (v) => setState(() => eventId = v),
                ),
                const SizedBox(height: 14),
                ExpansionTile(
                  title: Text(tr('More details (optional)')),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    dropdownField(
                      label: tr('Category'),
                      value: category,
                      items: expenseCategories,
                      onChanged: (v) => setState(() => category = v),
                    ),
                    dropdownField(
                      label: tr('Payment method'),
                      value: payment,
                      items: paymentMethods,
                      onChanged: (v) => setState(() => payment = v),
                    ),
                    dateField(
                      context: context,
                      label: tr('Date'),
                      date: date,
                      onChanged: (d) => setState(() => date = d),
                    ),
                    SwitchListTile(
                      title: Text(tr('Paid')),
                      value: paid,
                      onChanged: (v) => setState(() => paid = v),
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
