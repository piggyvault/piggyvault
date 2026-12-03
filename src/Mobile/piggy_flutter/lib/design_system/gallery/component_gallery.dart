import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';

/// Debug-only catalog rendering every shared `Piggy*` component.
///
/// Registered as [routeName] only when `kDebugMode` is true.
class ComponentGallery extends StatefulWidget {
  const ComponentGallery({super.key, this.brightness});

  static const String routeName = '/dev/gallery';

  /// Forces a theme brightness; uses the ambient app theme when null.
  final Brightness? brightness;

  @override
  State<ComponentGallery> createState() => _ComponentGalleryState();
}

class _ComponentGalleryState extends State<ComponentGallery> {
  Brightness? _brightness;
  int _selectedTab = 0;
  String _segment = 'month';
  String? _account = 'Wallet';

  @override
  void initState() {
    super.initState();
    _brightness = widget.brightness;
  }

  void _toggleBrightness(Brightness current) {
    setState(() {
      _brightness = current == Brightness.dark
          ? Brightness.light
          : Brightness.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Brightness? forced = _brightness;
    if (forced == null) {
      return _buildGallery(context);
    }
    return Theme(
      data: forced == Brightness.dark ? PiggyTheme.dark() : PiggyTheme.light(),
      child: PiggyDesignScope(
        child: Builder(
          builder: (BuildContext context) => _buildGallery(context),
        ),
      ),
    );
  }

  Widget _buildGallery(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final Brightness brightness = Theme.of(context).brightness;

    return PiggyScaffold(
      title: 'Component gallery',
      actions: <Widget>[
        PiggyIconButton(
          tooltip: 'Toggle brightness',
          icon: Icon(
            brightness == Brightness.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
          onPressed: () => _toggleBrightness(brightness),
        ),
      ],
      searchBar: const PiggySearchBar(placeholder: 'Search components'),
      floatingActionButton: PiggyAddButton(
        tooltip: 'Add transaction',
        onPressed: () => PiggyToast.show(context, message: 'Add tapped'),
      ),
      bottomToolbar: PiggyNavBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (int index) =>
            setState(() => _selectedTab = index),
        destinations: const <PiggyNavDestination>[
          PiggyNavDestination(icon: Icons.home_outlined, label: 'Home'),
          PiggyNavDestination(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Accounts',
          ),
          PiggyNavDestination(icon: Icons.settings_outlined, label: 'Settings'),
        ],
      ),
      slivers: <Widget>[
        SliverList(
          delegate: SliverChildListDelegate(<Widget>[
            const PiggySection(
              header: 'Amounts',
              footer: 'Semantic colors with tabular figures.',
              children: <Widget>[
                PiggyListTile(
                  title: Text('Salary'),
                  subtitle: Text('Income'),
                  trailing: PiggyAmountText(
                    '+52,000.00',
                    type: PiggyAmountType.income,
                  ),
                ),
                PiggyListTile(
                  title: Text('Groceries'),
                  subtitle: Text('Expense'),
                  trailing: PiggyAmountText(
                    '-1,250.00',
                    type: PiggyAmountType.expense,
                  ),
                ),
                PiggyListTile(
                  title: Text('To savings'),
                  subtitle: Text('Transfer'),
                  trailing: PiggyAmountText(
                    '10,000.00',
                    type: PiggyAmountType.transfer,
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.spacing.l,
                vertical: tokens.spacing.s,
              ),
              child: PiggyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Balance',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    SizedBox(height: tokens.spacing.xs),
                    PiggyAmountText(
                      '1,24,500.00',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
            ),
            PiggySection(
              header: 'Inputs',
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.all(tokens.spacing.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const PiggyTextField(
                        label: 'Description',
                        hint: 'What was it for?',
                        prefixIcon: Icons.notes_outlined,
                      ),
                      SizedBox(height: tokens.spacing.m),
                      PiggyDropdown<String>(
                        label: 'Account',
                        value: _account,
                        items: const <String>['Wallet', 'Bank', 'Card'],
                        itemLabel: (String item) => item,
                        onChanged: (String? value) =>
                            setState(() => _account = value),
                      ),
                      SizedBox(height: tokens.spacing.m),
                      PiggySegmentedControl<String>(
                        selected: _segment,
                        onChanged: (String value) =>
                            setState(() => _segment = value),
                        segments: const <PiggySegment<String>>[
                          PiggySegment<String>(value: 'week', label: 'Week'),
                          PiggySegment<String>(value: 'month', label: 'Month'),
                          PiggySegment<String>(value: 'year', label: 'Year'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            PiggySection(
              header: 'Actions',
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.all(tokens.spacing.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      PiggyButton(
                        onPressed: () =>
                            PiggyToast.show(context, message: 'Saved'),
                        label: 'Save changes',
                        expand: true,
                        child: const Text('Save changes'),
                      ),
                      SizedBox(height: tokens.spacing.s),
                      PiggyButton(
                        onPressed: () => PiggyToast.show(
                          context,
                          message: 'Secondary action',
                        ),
                        label: 'Secondary action',
                        style: PiggyButtonStyle.secondary,
                        expand: true,
                        child: const Text('Secondary action'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            PiggySection(
              header: 'Overlays',
              children: <Widget>[
                PiggyListTile(
                  title: const Text('Show sheet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => PiggySheet.show<void>(
                    context: context,
                    title: 'Sheet',
                    builder: (BuildContext context) =>
                        const Text('Sheet content'),
                  ),
                ),
                PiggyListTile(
                  title: const Text('Show confirm dialog'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final bool confirmed = await PiggyConfirmDialog.show(
                      context,
                      title: 'Delete transaction?',
                      message: 'This cannot be undone.',
                      confirmLabel: 'Delete',
                      destructive: true,
                    );
                    if (context.mounted) {
                      PiggyToast.show(
                        context,
                        message: confirmed ? 'Confirmed' : 'Cancelled',
                      );
                    }
                  },
                ),
                PiggyListTile(
                  title: const Text('Show toast'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => PiggyToast.show(
                    context,
                    message: 'Saved',
                    type: PiggyToastType.success,
                  ),
                ),
              ],
            ),
            const PiggySection(
              header: 'Loading',
              children: <Widget>[
                PiggySkeleton(
                  child: PiggyListTile(
                    leading: Icon(Icons.receipt_long_outlined),
                    title: Text('Loading transaction'),
                    subtitle: Text('Category · Account'),
                    trailing: Text('0,000.00'),
                  ),
                ),
              ],
            ),
            const PiggyEmptyState(
              title: 'No transactions yet',
              message: 'Transactions you add will appear here.',
            ),
            PiggyErrorState(
              message: 'Could not load transactions.',
              onRetry: () => PiggyToast.show(context, message: 'Retrying'),
            ),
          ]),
        ),
      ],
    );
  }
}
