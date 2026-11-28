import '../main.dart';
import 'demo_seed.dart';

/// Demo build: `flutter build apk -t lib/demo/main_demo.dart`. Same app,
/// filled with demo data on first launch.
Future<void> main() => runSahaay(prepare: seedDemoData);
