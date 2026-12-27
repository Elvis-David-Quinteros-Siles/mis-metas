import 'package:material_ui/material_ui.dart';

/// Con letra grande, lo que va en columnas pasa a ir en una sola.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;
