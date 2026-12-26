import 'package:flutter_test/flutter_test.dart';

import 'package:fas_inventory_management/app.dart';
import 'package:fas_inventory_management/screens/home_screen.dart';

void main() {
  test('FasInventoryApp constructs cleanly', () {
    const app = FasInventoryApp();
    expect(app, isNotNull);
  });

  test('HomeScreen constructs cleanly', () {
    const screen = HomeScreen();
    expect(screen, isNotNull);
  });
}
