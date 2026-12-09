import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/about/licenses.dart';

import 'support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the license page names every font the app bundles or downloads', () async {
    registerLicenses(FakeKeyboardBridge());

    final packages = {await for (final entry in LicenseRegistry.licenses) ...entry.packages};
    expect(
      packages,
      containsAll([
        'Inter',
        'Plus Jakarta Sans',
        'Comfortaa',
        'Orbitron',
        'Playfair Display',
        'Pacifico',
      ]),
    );
  });
}
