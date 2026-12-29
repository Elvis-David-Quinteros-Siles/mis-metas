import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';

/// La IA que acompaña en las pruebas: responde lo que se le indique.
class FakeCompanion implements CompanionRepository {
  CoachFailure? failure;
  int remaining = 20;
  ChatMessage reply = const ChatMessage(ChatAuthor.coach, 'Te leo.');
  WeekSummary summary = const WeekSummary(
    text: 'Leíste tres días seguidos.',
    nextStep: 'Deja el libro sobre la almohada.',
  );
  List<DayStep> steps = const [];

  final sent = <(String, List<ChatMessage>)>[];
  final minutes = <int>[];
  int summaries = 0;

  /// Mientras no se complete, sigue pensando.
  Completer<void>? gate;

  Future<Result<Counted<T>, CoachFailure>> _answer<T>(T value) async {
    await gate?.future;
    if (failure case final failure?) return Err(failure);
    return Ok((value: value, left: --remaining));
  }

  @override
  Future<Result<Counted<ChatMessage>, CoachFailure>> chat(
    String message,
    List<ChatMessage> history,
  ) {
    sent.add((message, history));
    return _answer(reply);
  }

  @override
  Future<Result<Counted<WeekSummary>, CoachFailure>> summarizeWeek() {
    summaries++;
    return _answer(summary);
  }

  @override
  Future<Result<Counted<List<DayStep>>, CoachFailure>> planDay(int minutes) {
    this.minutes.add(minutes);
    return _answer(steps);
  }

  @override
  Future<Result<int, CoachFailure>> left() async =>
      failure == null ? Ok(remaining) : Err(failure!);
}

class FakeCompanionStore implements CompanionStore {
  bool isAccepted = true;
  final saved = <ChatMessage>[];
  DayOrder? order;
  final _changes = StreamController<void>.broadcast(sync: true);

  Stream<T> _watch<T>(T Function() read) => Stream.multi((listener) {
    listener.add(read());
    final changes = _changes.stream.listen((_) => listener.add(read()));
    // Sin devolver el futuro: con el reloj simulado no terminaría.
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Future<bool> accepted() async => isAccepted;

  @override
  Future<void> saveAccepted() async => isAccepted = true;

  @override
  Stream<List<ChatMessage>> watchMessages() => _watch(() => [...saved]);

  @override
  Future<List<ChatMessage>> messages() async => [...saved];

  @override
  Future<void> add(ChatMessage message) async {
    saved.add(
      ChatMessage(
        message.author,
        message.text,
        proposals: message.proposals,
        id: (saved.lastOrNull?.id ?? 0) + 1,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> update(ChatMessage message) async {
    saved[saved.indexWhere((m) => m.id == message.id)] = message;
    _changes.add(null);
  }

  @override
  Future<void> forgetMessages() async {
    saved.clear();
    _changes.add(null);
  }

  @override
  Stream<DayOrder?> watchOrder() => _watch(() => order);

  @override
  Future<void> saveOrder(DayOrder order) async {
    this.order = order;
    _changes.add(null);
  }

  @override
  Future<void> forgetOrder() async {
    order = null;
    _changes.add(null);
  }
}
