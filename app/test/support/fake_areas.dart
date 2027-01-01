import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';

/// Áreas en memoria.
class FakeAreas implements AreasRepository {
  FakeAreas([List<Area> own = const []]) : areas = [...Area.builtIn, ...own];

  final List<Area> areas;
  AreaFailure? nextFailure;
  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<List<Area>> watch() => Stream.multi((listener) {
    listener.add([...areas]);
    final changes = _changes.stream.listen((_) => listener.add([...areas]));
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Future<Result<void, AreaFailure>> save(Area area) => _change(() {
    final index = areas.indexWhere((a) => a.id == area.id);
    index < 0 ? areas.add(area) : areas[index] = area;
  });

  @override
  Future<Result<void, AreaFailure>> remove(Area area) =>
      _change(() => areas.removeWhere((a) => a.id == area.id));

  Future<Result<void, AreaFailure>> _change(void Function() change) async {
    if (nextFailure case final failure?) return Err(failure);
    change();
    _changes.add(null);
    return const Ok(null);
  }
}
