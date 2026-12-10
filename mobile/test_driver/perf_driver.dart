import 'package:integration_test/integration_test_driver.dart';

/// Runs `integration_test/app_test.dart` with `flutter drive --profile` and saves the frame
/// timings of its scrolling to `build/perf/scrolling.timeline_summary.json` (npm run perf).
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) return;
    for (final entry in data.entries) {
      await writeResponseData(
        entry.value as Map<String, dynamic>,
        testOutputFilename: entry.key,
        destinationDirectory: 'build/perf',
      );
    }
  },
);
