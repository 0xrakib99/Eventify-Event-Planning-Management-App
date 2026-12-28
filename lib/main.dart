import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core.dart';
import 'screens_main.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox('eventify');
  final controller = Get.put(AppController());
  await controller.init(box);
  controller.refreshReminders();
  NotificationService.init();
  runApp(const EventifyApp());
}

class EventifyApp extends StatelessWidget {
  const EventifyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    return Obx(() {
      final dark = controller.darkMode.value;
      final _ = langRx.value;
      return GetMaterialApp(
        title: 'Eventify',
        debugShowCheckedModeBanner: false,
        theme: lightTheme(),
        darkTheme: darkTheme(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        // Authentication is bypassed (v14): splash goes straight to Home.
        // The auth code (screens_auth.dart, store auth) is kept for later.
        home: const ShellScreen(),
      );
    });
  }
}
