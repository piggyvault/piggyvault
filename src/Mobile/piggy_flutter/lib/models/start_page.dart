enum StartPage { Overview, Dashboard, Recent, Accounts }

extension StartPageTabIndex on StartPage {
  int get tabIndex {
    switch (this) {
      case StartPage.Overview:
      case StartPage.Dashboard:
        return 0;
      case StartPage.Recent:
        return 1;
      case StartPage.Accounts:
        return 2;
    }
  }
}
