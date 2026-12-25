import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';
import 'package:mismetas/features/settings/domain/theme_use_cases.dart';

class ThemeCubit extends Cubit<ThemeChoice> {
  ThemeCubit(this._themes) : super(ThemeChoice.system);

  final ThemeUseCases _themes;

  Future<void> load() async => emit(await _themes.current());

  Future<void> choose(ThemeChoice choice) async {
    emit(choice);
    await _themes.choose(choice);
  }
}
