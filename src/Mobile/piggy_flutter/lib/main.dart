import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;
import 'package:piggy_flutter/app/app.dart';
import 'package:piggy_flutter/blocs/accounts/accounts_bloc.dart';
import 'package:piggy_flutter/blocs/auth/auth.dart';
import 'package:piggy_flutter/blocs/categories/categories_bloc.dart';
import 'package:piggy_flutter/blocs/recent_transactions/recent_transactions_bloc.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:piggy_flutter/blocs/transaction/transaction_bloc.dart';
import 'package:piggy_flutter/blocs/transaction_detail/bloc.dart';
import 'package:piggy_flutter/blocs/transaction_summary/transaction_summary_bloc.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/repositories/repositories.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PiggyGlassSetup.initialize();

  await _configureLocalTimeZone();

  final ThemeModeCubit themeModeCubit = ThemeModeCubit();
  await themeModeCubit.load();

  final PiggyApiClient piggyApiClient = PiggyApiClient(
    httpClient: http.Client(),
  );
  final UserRepository userRepository = UserRepository(
    piggyApiClient: piggyApiClient,
  );

  final TransactionRepository transactionRepository = TransactionRepository(
    piggyApiClient: piggyApiClient,
  );

  final AccountRepository accountRepository = AccountRepository(
    piggyApiClient: piggyApiClient,
  );

  final CategoryRepository categoryRepository = CategoryRepository(
    piggyApiClient: piggyApiClient,
  );

  final ReportRepository reportRepository = ReportRepository(
    piggyApiClient: piggyApiClient,
  );

  // debugPrintRebuildDirtyWidgets = true;
  return runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<ThemeModeCubit>.value(value: themeModeCubit),
        BlocProvider<AuthBloc>(
          lazy: false,
          create: (BuildContext context) =>
              AuthBloc(userRepository: userRepository)..add(AppStarted()),
        ),
        BlocProvider<TransactionBloc>(
          create: (BuildContext context) =>
              TransactionBloc(transactionRepository: transactionRepository),
        ),
        BlocProvider<TransactionDetailBloc>(
          create: (BuildContext context) => TransactionDetailBloc(
            transactionRepository: transactionRepository,
          ),
        ),
        BlocProvider<CategoriesBloc>(
          create: (BuildContext context) => CategoriesBloc(
            categoryRepository: categoryRepository,
            authBloc: BlocProvider.of<AuthBloc>(context),
          ),
        ),
        BlocProvider<AccountsBloc>(
          create: (BuildContext context) => AccountsBloc(
            accountRepository: accountRepository,
            transactionsBloc: BlocProvider.of<TransactionBloc>(context),
            transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(
              context,
            ),
            authBloc: BlocProvider.of<AuthBloc>(context),
          ),
        ),
        BlocProvider<RecentTransactionsBloc>(
          create: (BuildContext context) => RecentTransactionsBloc(
            transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(
              context,
            ),
            transactionRepository: transactionRepository,
            transactionsBloc: BlocProvider.of<TransactionBloc>(context),
            authBloc: BlocProvider.of<AuthBloc>(context),
          ),
        ),
        BlocProvider<TransactionSummaryBloc>(
          create: (BuildContext context) => TransactionSummaryBloc(
            transactionDetailBloc: BlocProvider.of<TransactionDetailBloc>(
              context,
            ),
            transactionsBloc: BlocProvider.of<TransactionBloc>(context),
            authBloc: BlocProvider.of<AuthBloc>(context),
            transactionRepository: transactionRepository,
          ),
        ),
      ],
      child: PiggyGlassSetup.wrap(
        child: App(
          transactionRepository: transactionRepository,
          userRepository: userRepository,
          accountRepository: accountRepository,
          reportRepository: reportRepository,
        ),
      ),
    ),
  );
}

Future<void> _configureLocalTimeZone() async {
  tz.initializeTimeZones();
  final timeZone = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(timeZone.identifier));
}
