import 'package:firebase_core/firebase_core.dart';
import 'package:workmanager/workmanager.dart';
import 'notif_checker.dart';
import 'notif_service.dart';
import '../firebase_options.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await NotifService.init();
      await cekNotifikasi();
    } catch (_) {}
    return true;
  });
}

Future<void> startBackgroundCheck() async {
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'cek-notif',
    'cekNotif',
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
  );
}

Future<void> stopBackgroundCheck() => Workmanager().cancelAll();