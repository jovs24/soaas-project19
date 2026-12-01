import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soaas_web/api.dart';
import 'package:soaas_web/main.dart';

void main() {
  // The client points to an unused port; these tests never reach a server.
  ApiClient offlineClient() => ApiClient(baseUrl: 'http://127.0.0.1:9');

  testWidgets('Login screen renders ID, password and login button',
      (tester) async {
    await tester.pumpWidget(SoaasApp(api: offlineClient()));
    expect(find.text('Student Organization Activity Approval System'),
        findsOneWidget);
    expect(find.byKey(const Key('idField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);
    expect(find.byKey(const Key('loginButton')), findsOneWidget);
  });

  testWidgets('Blank login shows a validation message without calling the API',
      (tester) async {
    await tester.pumpWidget(SoaasApp(api: offlineClient()));
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pump();
    expect(find.text('Status: ID number and password are required'),
        findsOneWidget);
  });
}
