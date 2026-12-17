import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'utils.dart';
import 'widget_test_stubs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'dispose() does not throw when initialized with a custom access token',
    () async {
      mockSharedPreferences();
      mockAppLink();

      await Supabase.initialize(
        url: 'http://localhost:54321',
        publishableKey: '',
        accessToken: () async => 'custom-access-token',
      );

      await expectLater(Supabase.instance.dispose(), completes);
    },
  );
}
