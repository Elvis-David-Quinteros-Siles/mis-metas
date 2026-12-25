import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).todayTitle)),
  );
}
