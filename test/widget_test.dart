import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project3/main.dart';

void main() {
  testWidgets('shows login screen when no saved session exists', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập nhà hàng'), findsOneWidget);
    expect(find.text('Ordering System'), findsOneWidget);
  });
}
