/// Route paths used by the app router.
abstract final class Routes {
  static const String splash = '/splash';
  static const String intro = '/intro';
  static const String login = '/login';

  static const String overview = '/overview';
  static const String transactions = '/transactions';
  static const String accounts = '/accounts';
  static const String profile = '/profile';

  static const String transaction = '/transactions/:id';
  static const String newTransaction = '/transactions/new';
  static const String account = '/accounts/:id';
  static const String newAccount = '/accounts/new';

  static const String categories = '/profile/categories';
  static const String category = '/profile/categories/:id';
  static const String reports = '/profile/reports';
  static const String settings = '/profile/settings';

  /// Query parameter used to prefill the new-transaction description.
  static const String descriptionParam = 'description';

  /// Paths that are only reachable while signed out / bootstrapping.
  static const Set<String> unauthenticatedPaths = <String>{
    splash,
    intro,
    login,
  };

  static String transactionDetail(String id) =>
      '$transactions/${Uri.encodeComponent(id)}';

  static String accountDetail(String id) =>
      '$accounts/${Uri.encodeComponent(id)}';

  static String categoryDetail(String id) =>
      '$categories/${Uri.encodeComponent(id)}';

  static String newTransactionWith({String? description}) {
    if (description == null || description.isEmpty) {
      return newTransaction;
    }
    return Uri(
      path: newTransaction,
      queryParameters: <String, String>{descriptionParam: description},
    ).toString();
  }
}
