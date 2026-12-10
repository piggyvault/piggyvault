import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/utils/uidata.dart';

class MyAboutTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AboutListTile(
      applicationIcon: logo,
      icon: const Icon(Icons.info_outline),
      aboutBoxChildren: <Widget>[
        const SizedBox(height: 10.0),
        const Text("Developed By @AbhithRajan"),
      ],
      applicationName: UIData.appName,
      applicationVersion: UIData.appVersion,
      applicationLegalese: "Apache License 2.0",
    );
  }

  final logo = Hero(
    tag: 'hero',
    child: CircleAvatar(
      backgroundColor: Colors.transparent,
      radius: 48.0,
      child: Image.asset('graphics/logo.png'),
    ),
  );

  MyAboutTile({super.key});
}
