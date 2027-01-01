import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';

class AreaUseCases {
  const AreaUseCases(this._repository, this._newId);

  final AreasRepository _repository;
  final String Function() _newId;

  Stream<List<Area>> watch() => _repository.watch();

  Future<Result<Area, AreaFailure>> create(String name, int style) async {
    // Otro teléfono puede haber dejado más (S-122).
    if ((await _repository.watch().first).length >= Area.maxAreas) {
      return const Err(AreaFailure.tooMany);
    }
    return _save(Area(id: _newId(), name: name.trim(), style: style));
  }

  Future<Result<Area, AreaFailure>> edit(Area area, String name, int style) =>
      _save(Area(id: area.id, name: name.trim(), style: style));

  Future<Result<void, AreaFailure>> remove(Area area) =>
      _repository.remove(area);

  Future<Result<Area, AreaFailure>> _save(Area area) async {
    final length = area.name!.runes.length;
    if (length == 0) return const Err(AreaFailure.nameRequired);
    if (length > Area.maxName) return const Err(AreaFailure.nameTooLong);
    return switch (await _repository.save(area)) {
      Ok() => Ok(area),
      Err(:final failure) => Err(failure),
    };
  }
}
