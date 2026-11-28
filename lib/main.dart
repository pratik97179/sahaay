import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'core/storage/app_directories.dart';
import 'features/medicines/data/sample_photo_capture.dart';
import 'features/medicines/medicines_providers.dart';
import 'features/notifications/data/local_notification_scheduler.dart';
import 'features/notifications/notifications_providers.dart';

/// Debug only: use sample photos instead of the camera (the iOS simulator
/// has none).
const _sampleCamera = bool.fromEnvironment('SAHAAY_SAMPLE_CAMERA');

Future<void> main() => runSahaay();

/// Starts the app. [prepare] runs once the providers exist and before the
/// first frame; the demo build uses it to fill an empty database.
Future<void> runSahaay({
  Future<void> Function(ProviderContainer container, Directory documents)?
  prepare,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final documents = await getApplicationDocumentsDirectory();
  final notifications = await LocalNotificationScheduler.create();
  final container = ProviderContainer(
    overrides: [
      appDocumentsDirectoryProvider.overrideWithValue(documents),
      notificationSchedulerProvider.overrideWithValue(notifications),
      if (kDebugMode && _sampleCamera)
        photoCaptureProvider.overrideWithValue(
          SamplePhotoCapture(Directory('${documents.path}/medicine_photos')),
        ),
    ],
  );
  await prepare?.call(container, documents);
  runApp(
    UncontrolledProviderScope(container: container, child: const SahaayApp()),
  );
}
