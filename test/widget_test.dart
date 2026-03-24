import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/app_role.dart';

void main() {
  test('Role enum has owner and servant', () {
    expect(AppRole.values.contains(AppRole.owner), isTrue);
    expect(AppRole.values.contains(AppRole.servant), isTrue);
  });
}
