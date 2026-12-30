import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'core.dart';
import 'logic.dart';
import 'models.dart';
import 'store.dart';

AppController get app => Get.find<AppController>();

void snack(String message) {
  Get.snackbar(
    'Eventify',
    message,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(12),
    duration: const Duration(seconds: 2),
  );
}

Future<bool> confirmDelete(BuildContext context, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('Delete this?')),
      content: Text('$name\n${tr('This cannot be undone.')}'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('Delete')),
        ),
      ],
    ),
  );
  return result ?? false;
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: primaryColor.withValues(alpha: 0.12),
              child: Icon(icon, size: 36, color: primaryColor),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6)),
                textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(height: 8),
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(label,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

Widget eventCover(EventModel e, {double height = 110}) {
  final color = eventColors[e.colorIndex % eventColors.length];
  if (e.coverPath.isNotEmpty && File(e.coverPath).existsSync()) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Image.file(File(e.coverPath),
          height: height, width: double.infinity, fit: BoxFit.cover),
    );
  }
  return Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -18,
          top: -18,
          child: CircleAvatar(
              radius: 46, backgroundColor: Colors.white.withValues(alpha: 0.18)),
        ),
        Positioned(
          left: 16,
          bottom: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(categoryIcon(e.category), color: Colors.white, size: 30),
              const SizedBox(height: 4),
              Text(tr(e.category),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}

IconData categoryIcon(String category) => switch (category) {
      'Wedding' => Icons.favorite,
      'Birthday' => Icons.cake,
      'Corporate' => Icons.business,
      'Conference' => Icons.groups,
      'Workshop' => Icons.handyman,
      'Concert' => Icons.music_note,
      'Festival' => Icons.celebration,
      'Sports' => Icons.sports_soccer,
      'Charity' => Icons.volunteer_activism,
      'Graduation' => Icons.school,
      'Baby Shower' => Icons.child_care,
      _ => Icons.event,
    };

String countdownLabel(EventModel e) {
  final d = daysUntil(e.date);
  if (d < 0) return fmtDate(e.date);
  if (d == 0) return tr('Today');
  if (d == 1) return tr('Tomorrow');
  return '$d ${tr('days left')}';
}

Widget formField({
  required TextEditingController controller,
  required String label,
  IconData? icon,
  TextInputType? keyboardType,
  bool obscure = false,
  int maxLines = 1,
  String? Function(String?)? validator,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
      ),
      validator: validator ??
          (v) => (v == null || v.trim().isEmpty)
              ? tr('This field is required')
              : null,
    ),
  );
}

Widget dropdownField({
  required String label,
  required String value,
  required List<String> items,
  required ValueChanged<String> onChanged,
  bool translateItems = true,
}) {
  final safeValue = items.contains(value) ? value : items.first;
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: DropdownButtonFormField<String>(
      initialValue: safeValue,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((i) => DropdownMenuItem(
              value: i, child: Text(translateItems ? tr(i) : i)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    ),
  );
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
}

Widget dateField({
  required BuildContext context,
  required String label,
  required DateTime date,
  required ValueChanged<DateTime> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final picked = await pickDate(context, date);
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today),
        ),
        child: Text(fmtDate(date)),
      ),
    ),
  );
}

Future<String> pickImagePath() async {
  try {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    return file?.path ?? '';
  } catch (_) {
    return '';
  }
}

/// Event selector used by Guests / Budget / Tasks / Invitations / Reports.
/// Value '' means all events (when [allowAll]).
class EventSelector extends StatelessWidget {
  final String value;
  final bool allowAll;
  final ValueChanged<String> onChanged;
  const EventSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowAll = true,
  });
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final events = app.activeEvents;
      // Read observables synchronously for Obx tracking.
      final _ = events.length;
      final items = <DropdownMenuItem<String>>[
        if (allowAll)
          DropdownMenuItem(value: '', child: Text(tr('All events'))),
        ...events.map(
            (e) => DropdownMenuItem(value: e.id, child: Text(e.title))),
      ];
      final safe = items.any((i) => i.value == value)
          ? value
          : (items.isEmpty ? '' : items.first.value!);
      return DropdownButtonFormField<String>(
        initialValue: safe,
        decoration: InputDecoration(
          labelText: tr('Select event'),
          prefixIcon: const Icon(Icons.event),
        ),
        items: items,
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      );
    });
  }
}

/// Guest row right side (v23): money hole amount, gift hole gift icon box.
/// Both given -> amount + gift box side by side; neither -> nothing.
/// Gift item name stays out of the row (tooltip only); address under name only.
Widget? guestGiftTrailing(GuestModel g) {
  final hasMoney = g.giftMoney > 0;
  final hasGift = g.giftItem.trim().isNotEmpty;
  if (!hasMoney && !hasGift) return null;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (hasMoney)
        Text(
          fmtMoney(g.giftMoney, app.currency.value),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      if (hasMoney && hasGift) const SizedBox(width: 8),
      if (hasGift)
        Tooltip(
          message: g.giftItem.trim(),
          child: Container(
            key: Key('guest-gift-box-${g.id}'),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: goldColor.withValues(alpha: 0.16),
              border: Border.all(color: goldColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.card_giftcard,
                size: 18, color: primaryColor),
          ),
        ),
    ],
  );
}
