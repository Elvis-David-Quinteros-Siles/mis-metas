import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/settings/domain/phrase_use_cases.dart';

/// Verdadero si Hoy muestra la frase del día. Espera a saberlo para no enseñar
/// una frase que la persona apagó.
class PhraseCubit extends Cubit<bool> {
  PhraseCubit(this._phrases) : super(false);

  final PhraseUseCases _phrases;

  Future<void> load() async => emit(await _phrases.isShown());

  Future<void> show({required bool shown}) async {
    emit(shown);
    await _phrases.show(shown: shown);
  }
}
