import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';

enum AreaFailure { nameRequired, nameTooLong, tooMany, storage }

abstract interface class AreasRepository {
  /// Las de la app primero y después las propias, en orden de creación. Sin las
  /// que se quitaron.
  Stream<List<Area>> watch();

  /// Guarda el cambio y su operación pendiente juntos, o ninguno.
  Future<Result<void, AreaFailure>> save(Area area);

  /// Sus metas quedan sin área (RF-25.2).
  Future<Result<void, AreaFailure>> remove(Area area);
}
