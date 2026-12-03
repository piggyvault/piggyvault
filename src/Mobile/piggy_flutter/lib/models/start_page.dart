enum StartPage { overview, dashboard, recent, accounts }

extension StartPageTabIndex on StartPage {
  int get tabIndex {
    switch (this) {
      case StartPage.overview:
      case StartPage.dashboard:
        return 0;
      case StartPage.recent:
        return 1;
      case StartPage.accounts:
        return 2;
    }
  }

  /// The app-shell branch location for this start page.
  String get location {
    switch (this) {
      case StartPage.overview:
      case StartPage.dashboard:
        return '/overview';
      case StartPage.recent:
        return '/transactions';
      case StartPage.accounts:
        return '/accounts';
    }
  }
}
