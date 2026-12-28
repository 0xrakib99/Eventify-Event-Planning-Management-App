import 'dart:convert';

String newId() =>
    DateTime.now().microsecondsSinceEpoch.toString() +
    (DateTime.now().millisecond * 7919 % 100000).toString();

const eventCategories = <String>[
  'Wedding',
  'Birthday',
  'Corporate',
  'Conference',
  'Workshop',
  'Concert',
  'Festival',
  'Sports',
  'Charity',
  'Graduation',
  'Baby Shower',
  'Other',
];

const expenseCategories = <String>[
  'Venue',
  'Food & Catering',
  'Decoration',
  'Photography',
  'Music & Sound',
  'Transport',
  'Gifts',
  'Marketing',
  'Staff',
  'Other',
];

const vendorCategories = <String>[
  'Venue',
  'Catering',
  'Decoration',
  'Photography',
  'Videography',
  'Music / DJ',
  'Makeup',
  'Transport',
  'Printing',
  'Other',
];

const paymentMethods = <String>['Cash', 'Card', 'Bank Transfer', 'Mobile Banking'];
const rsvpOptions = <String>['Pending', 'Accepted', 'Declined', 'Maybe'];

const bloodGroupOptions = <String>[
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];
const priorityOptions = <String>['Low', 'Medium', 'High'];
const eventStatuses = <String>['Upcoming', 'Ongoing', 'Completed', 'Cancelled'];

class UserModel {
  String name;
  String email;
  String phone;
  String passwordHash;
  String photoPath;
  UserModel({
    required this.name,
    required this.email,
    this.phone = '',
    required this.passwordHash,
    this.photoPath = '',
  });
  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'passwordHash': passwordHash,
        'photoPath': photoPath,
      };
  factory UserModel.fromMap(Map<String, dynamic> m) => UserModel(
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        passwordHash: m['passwordHash'] as String? ?? '',
        photoPath: m['photoPath'] as String? ?? '',
      );
}

class EventModel {
  String id;
  String ownerEmail;
  String title;
  String category;
  DateTime date;
  String time;
  String venue;
  String description;
  double budgetLimit;
  String status;
  bool archived;
  String coverPath;
  int colorIndex;
  EventModel({
    required this.id,
    required this.ownerEmail,
    required this.title,
    this.category = 'Other',
    required this.date,
    this.time = '',
    this.venue = '',
    this.description = '',
    this.budgetLimit = 0,
    this.status = 'Upcoming',
    this.archived = false,
    this.coverPath = '',
    this.colorIndex = 0,
  });
  EventModel copy({String? id, String? title, bool? archived}) => EventModel(
        id: id ?? this.id,
        ownerEmail: ownerEmail,
        title: title ?? this.title,
        category: category,
        date: date,
        time: time,
        venue: venue,
        description: description,
        budgetLimit: budgetLimit,
        status: status,
        archived: archived ?? this.archived,
        coverPath: coverPath,
        colorIndex: colorIndex,
      );
  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerEmail': ownerEmail,
        'title': title,
        'category': category,
        'date': date.toIso8601String(),
        'time': time,
        'venue': venue,
        'description': description,
        'budgetLimit': budgetLimit,
        'status': status,
        'archived': archived,
        'coverPath': coverPath,
        'colorIndex': colorIndex,
      };
  factory EventModel.fromMap(Map<String, dynamic> m) => EventModel(
        id: m['id'] as String? ?? newId(),
        ownerEmail: m['ownerEmail'] as String? ?? '',
        title: m['title'] as String? ?? '',
        category: m['category'] as String? ?? 'Other',
        date: DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(),
        time: m['time'] as String? ?? '',
        venue: m['venue'] as String? ?? '',
        description: m['description'] as String? ?? '',
        budgetLimit: (m['budgetLimit'] as num?)?.toDouble() ?? 0,
        status: m['status'] as String? ?? 'Upcoming',
        archived: m['archived'] as bool? ?? false,
        coverPath: m['coverPath'] as String? ?? '',
        colorIndex: (m['colorIndex'] as num?)?.toInt() ?? 0,
      );
}

class GuestModel {
  String id;
  String eventId;
  String name;
  String address;
  int age; // 0 = not given
  String bloodGroup; // '' = not given, else one of bloodGroupOptions
  String phone; // contact number
  String email;
  String group;
  String rsvp;
  bool checkedIn;
  int plusOnes;
  double giftMoney; // money given by the guest (gift), 0 = none
  String giftItem; // gift item name e.g. Glass, '' = none
  GuestModel({
    required this.id,
    required this.eventId,
    required this.name,
    this.address = '',
    this.age = 0,
    this.bloodGroup = '',
    this.phone = '',
    this.email = '',
    this.group = 'Family',
    this.rsvp = 'Pending',
    this.checkedIn = false,
    this.plusOnes = 0,
    this.giftMoney = 0,
    this.giftItem = '',
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'eventId': eventId,
        'name': name,
        'address': address,
        'age': age,
        'bloodGroup': bloodGroup,
        'phone': phone,
        'email': email,
        'group': group,
        'rsvp': rsvp,
        'checkedIn': checkedIn,
        'plusOnes': plusOnes,
        'giftMoney': giftMoney,
        'giftItem': giftItem,
      };
  factory GuestModel.fromMap(Map<String, dynamic> m) => GuestModel(
        id: m['id'] as String? ?? newId(),
        eventId: m['eventId'] as String? ?? '',
        name: m['name'] as String? ?? '',
        address: m['address'] as String? ?? '',
        // Old records have no age/bloodGroup keys -> 0 / ''.
        age: (m['age'] as num?)?.toInt() ?? 0,
        bloodGroup: m['bloodGroup'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        email: m['email'] as String? ?? '',
        group: m['group'] as String? ?? 'Family',
        rsvp: m['rsvp'] as String? ?? 'Pending',
        checkedIn: m['checkedIn'] as bool? ?? false,
        plusOnes: (m['plusOnes'] as num?)?.toInt() ?? 0,
        // Old v1 records have no giftMoney key -> 0, data stays intact.
        giftMoney: (m['giftMoney'] as num?)?.toDouble() ?? 0,
        // Old records have no giftItem key -> ''.
        giftItem: m['giftItem'] as String? ?? '',
      );
}

class ExpenseModel {
  String id;
  String eventId;
  String title;
  String category;
  double amount;
  String paymentMethod;
  bool paid;
  DateTime date;
  String note;
  ExpenseModel({
    required this.id,
    required this.eventId,
    required this.title,
    this.category = 'Other',
    required this.amount,
    this.paymentMethod = 'Cash',
    this.paid = true,
    required this.date,
    this.note = '',
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'eventId': eventId,
        'title': title,
        'category': category,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'paid': paid,
        'date': date.toIso8601String(),
        'note': note,
      };
  factory ExpenseModel.fromMap(Map<String, dynamic> m) => ExpenseModel(
        id: m['id'] as String? ?? newId(),
        eventId: m['eventId'] as String? ?? '',
        title: m['title'] as String? ?? '',
        category: m['category'] as String? ?? 'Other',
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        paymentMethod: m['paymentMethod'] as String? ?? 'Cash',
        paid: m['paid'] as bool? ?? true,
        date: DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(),
        note: m['note'] as String? ?? '',
      );
}

class TaskModel {
  String id;
  String eventId;
  String title;
  String priority;
  DateTime deadline;
  bool done;
  bool reminder;
  String note;
  TaskModel({
    required this.id,
    required this.eventId,
    required this.title,
    this.priority = 'Medium',
    required this.deadline,
    this.done = false,
    this.reminder = false,
    this.note = '',
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'eventId': eventId,
        'title': title,
        'priority': priority,
        'deadline': deadline.toIso8601String(),
        'done': done,
        'reminder': reminder,
        'note': note,
      };
  factory TaskModel.fromMap(Map<String, dynamic> m) => TaskModel(
        id: m['id'] as String? ?? newId(),
        eventId: m['eventId'] as String? ?? '',
        title: m['title'] as String? ?? '',
        priority: m['priority'] as String? ?? 'Medium',
        deadline:
            DateTime.tryParse(m['deadline'] as String? ?? '') ?? DateTime.now(),
        done: m['done'] as bool? ?? false,
        reminder: m['reminder'] as bool? ?? false,
        note: m['note'] as String? ?? '',
      );
}

class VendorModel {
  String id;
  String ownerEmail;
  String name;
  String category;
  String phone;
  String email;
  double price;
  double rating;
  bool booked;
  String note;
  VendorModel({
    required this.id,
    required this.ownerEmail,
    required this.name,
    this.category = 'Other',
    this.phone = '',
    this.email = '',
    this.price = 0,
    this.rating = 0,
    this.booked = false,
    this.note = '',
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerEmail': ownerEmail,
        'name': name,
        'category': category,
        'phone': phone,
        'email': email,
        'price': price,
        'rating': rating,
        'booked': booked,
        'note': note,
      };
  factory VendorModel.fromMap(Map<String, dynamic> m) => VendorModel(
        id: m['id'] as String? ?? newId(),
        ownerEmail: m['ownerEmail'] as String? ?? '',
        name: m['name'] as String? ?? '',
        category: m['category'] as String? ?? 'Other',
        phone: m['phone'] as String? ?? '',
        email: m['email'] as String? ?? '',
        price: (m['price'] as num?)?.toDouble() ?? 0,
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        booked: m['booked'] as bool? ?? false,
        note: m['note'] as String? ?? '',
      );
}

class NoticeModel {
  String id;
  String ownerEmail;
  String title;
  String body;
  DateTime date;
  bool read;
  NoticeModel({
    required this.id,
    required this.ownerEmail,
    required this.title,
    required this.body,
    required this.date,
    this.read = false,
  });
  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerEmail': ownerEmail,
        'title': title,
        'body': body,
        'date': date.toIso8601String(),
        'read': read,
      };
  factory NoticeModel.fromMap(Map<String, dynamic> m) => NoticeModel(
        id: m['id'] as String? ?? newId(),
        ownerEmail: m['ownerEmail'] as String? ?? '',
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        date: DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(),
        read: m['read'] as bool? ?? false,
      );
}

String encodeList(List<Map<String, dynamic>> list) => jsonEncode(list);

List<Map<String, dynamic>> decodeList(dynamic raw) {
  if (raw == null) return [];
  try {
    final decoded = jsonDecode(raw as String) as List;
    return decoded
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  } catch (_) {
    return [];
  }
}
