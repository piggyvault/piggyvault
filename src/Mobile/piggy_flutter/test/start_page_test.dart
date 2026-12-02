import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/models/start_page.dart';

void main() {
  test('start pages map to their corresponding main tab', () {
    expect(StartPage.Overview.tabIndex, 0);
    expect(StartPage.Dashboard.tabIndex, 0);
    expect(StartPage.Recent.tabIndex, 1);
    expect(StartPage.Accounts.tabIndex, 2);
  });
}
