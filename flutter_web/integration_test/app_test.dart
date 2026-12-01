// Browser integration tests (Week 15/17).
//
// flutter drive --driver=test_driver/integration_test.dart \
//   --target=integration_test/app_test.dart -d web-server \
//   --browser-name=chrome --driver-port=4444 --no-headless \
//   --dart-define=SOAAS_IT_STUDENT_PASSWORD=<your demo student password>
//
// The third test logs in against the RUNNING backend and is skipped when no
// password is supplied. The password is passed at run time, never committed.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:soaas_web/api.dart';
import 'package:soaas_web/main.dart';

const studentPassword = String.fromEnvironment('SOAAS_IT_STUDENT_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Login interface renders in the browser', (tester) async {
    await tester.pumpWidget(SoaasApp(api: ApiClient()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('loginButton')), findsOneWidget);
  });

  testWidgets('Blank credentials show the client-side validation message',
      (tester) async {
    await tester.pumpWidget(SoaasApp(api: ApiClient()));
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pumpAndSettle();
    expect(find.text('Status: ID number and password are required'),
        findsOneWidget);
  });

  testWidgets('Student logs in and authorized data loads', (tester) async {
    await tester.pumpWidget(SoaasApp(api: ApiClient()));
    await tester.enterText(find.byKey(const Key('idField')), 'STU-0001');
    await tester.enterText(
        find.byKey(const Key('passwordField')), studentPassword);
    await tester.tap(find.byKey(const Key('loginButton')));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Status: Data loaded (authorized session)').evaluate().isNotEmpty) break;
    }
    expect(find.byKey(const Key('signedInText')), findsOneWidget);
    expect(find.text('Status: Data loaded (authorized session)'), findsOneWidget);
  }, skip: studentPassword.isEmpty);
}
