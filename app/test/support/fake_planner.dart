import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';

class FakePlanner implements PlannerRepository {
  FakePlanner([Iterable<PlannerItem> items = const []]) {
    _put(items);
  }

  final _items = <Object, PlannerItem>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Cada vez que se guardó, qué se guardó junto.
  final saved = <List<PlannerItem>>[];
  bool fails = false;

  Planner get planner => Planner.of(_items.values);

  void _put(Iterable<PlannerItem> items) {
    for (final item in items) {
      _items[item.key] = item;
    }
  }

  @override
  Stream<Planner> watch() => Stream.multi((listener) {
    listener.add(planner);
    final changes = _changes.stream.listen((_) => listener.add(planner));
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Future<Result<void, PlannerFailure>> save(
    Iterable<PlannerItem> items, {
    Iterable<PlannerItem> removed = const [],
  }) async {
    if (fails) return const Err(PlannerFailure.storage);
    saved.add([...items, ...removed]);
    _put(items);
    for (final item in removed) {
      _items.remove(item.key);
    }
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void, PlannerFailure>> remove(PlannerItem item) async {
    if (fails) return const Err(PlannerFailure.storage);
    _items.removeWhere(
      (key, other) =>
          key == item.key ||
          (other is ProjectStep && other.projectId == item.key),
    );
    _changes.add(null);
    return const Ok(null);
  }
}
