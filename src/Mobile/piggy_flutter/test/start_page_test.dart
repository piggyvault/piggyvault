import 'package:flutter_test/flutter_test.dart';
import 'package:piggy_flutter/models/start_page.dart';

void main() {
  test('start pages map to their corresponding main tab', () {
    expect(StartPage.overview.tabIndex, 0);
    expect(StartPage.dashboard.tabIndex, 0);
    expect(StartPage.recent.tabIndex, 1);
    expect(StartPage.accounts.tabIndex, 2);
  });
}
