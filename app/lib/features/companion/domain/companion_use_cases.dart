import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

/// Conversar, resumir la semana y ordenar el día (RF-23). Sin la aceptación de
/// la persona no se envía nada.
class CompanionUseCases {
  const CompanionUseCases(this._repository, this._store, this._goals);

  /// Lo que admite el servidor.
  static const maxHistory = 10;
  static const _maxReply = 800;
  static const maxMinutes = 720;

  final CompanionRepository _repository;
  final CompanionStore _store;
  final GoalUseCases _goals;

  Future<bool> accepted() => _store.accepted();

  Future<void> accept() => _store.saveAccepted();

  Stream<List<ChatMessage>> watchMessages() => _store.watchMessages();

  /// Para decir qué meta cambiaría una propuesta.
  Stream<List<TrackedGoal>> watchGoals() => _goals.watchGoals();

  /// RF-23.9.
  Future<void> forgetConversation() => _store.forgetMessages();

  Future<Result<int, CoachFailure>> left() => _repository.left();

  /// Guarda el mensaje y pide la respuesta. Si falla, el mensaje se queda para
  /// repetirlo con [retry]. Devuelve cuántas consultas quedan.
  Future<Result<int, CoachFailure>> send(String text) async {
    final clean = text.trim();
    if (!ChatMessage.canSend(clean)) {
      return const Err(CoachFailure.tooLong);
    }
    if (!await _store.accepted()) return const Err(CoachFailure.unavailable);
    await _store.add(ChatMessage(ChatAuthor.person, clean));
    return retry();
  }

  /// Pide la respuesta al último mensaje, si le falta.
  Future<Result<int, CoachFailure>> retry() async {
    final messages = await _store.messages();
    final last = messages.lastOrNull;
    if (last?.author != ChatAuthor.person || !await _store.accepted()) {
      return const Err(CoachFailure.unavailable);
    }
    final before = messages
        .take(messages.length - 1)
        .where((m) => m.author != ChatAuthor.support)
        .toList();
    final skipped = before.length - maxHistory;
    final answer = await _repository.chat(last!.text, [
      for (final message in before.skip(skipped > 0 ? skipped : 0))
        _remembered(message),
    ]);
    switch (answer) {
      case Ok(:final value):
        // Si borró la conversación mientras tanto, no se responde a nada.
        if ((await _store.messages()).lastOrNull?.id == last.id) {
          await _store.add(value.value);
        }
        return Ok(value.left);
      case Err(:final failure):
        return Err(failure);
    }
  }

  /// Para que la IA recuerde qué propuso.
  static ChatMessage _remembered(ChatMessage message) {
    if (message.proposals.isEmpty) return message;
    final proposed = [for (final p in message.proposals) p.draft.text];
    final text = '${message.text}\n(Propuse: ${proposed.join('; ')})';
    return ChatMessage(
      message.author,
      String.fromCharCodes(text.runes.take(_maxReply)),
    );
  }

  /// Guarda la propuesta como meta nueva o como cambio (RF-23.3).
  Future<Result<void, GoalFailure>> acceptProposal(
    int messageId,
    int index,
  ) async {
    final proposal = await _pending(messageId, index);
    if (proposal == null) return const Ok(null);
    final result = switch (proposal.goalId) {
      null => await _goals.create(proposal.draft),
      final id => await _change(id, proposal),
    };
    if (result case Err(:final failure)) return Err(failure);
    await decide(messageId, index, ProposalState.accepted);
    return const Ok(null);
  }

  Future<Result<void, GoalFailure>> _change(
    String goalId,
    ChatProposal proposal,
  ) async {
    final goals = await _goals.watchGoals().first;
    final current = goals.where((g) => g.goal.id == goalId).firstOrNull;
    if (current == null) return const Err(GoalFailure.notFound);
    final own = GoalDraft.of(current.goal);
    return _goals.edit(goalId, proposal.appliedTo(own));
  }

  /// Anota qué decidió la persona, también si la guardó desde el formulario.
  Future<void> decide(int messageId, int index, ProposalState state) async {
    final message = await _find(messageId);
    if (message == null) return;
    await _store.update(message.withProposal(index, state));
  }

  Future<ChatProposal?> _pending(int messageId, int index) async {
    final proposal = (await _find(messageId))?.proposals.elementAtOrNull(index);
    return proposal?.state == ProposalState.pending ? proposal : null;
  }

  Future<ChatMessage?> _find(int id) async =>
      (await _store.messages()).where((m) => m.id == id).firstOrNull;

  Future<WeekNumbers> weekNumbers() async =>
      WeekNumbers.of(await _goals.watchGoals().first, _goals.today);

  Future<Result<Counted<WeekSummary>, CoachFailure>> summarizeWeek() async =>
      await _store.accepted()
      ? _repository.summarizeWeek()
      : const Err(CoachFailure.unavailable);

  /// Propone un orden para hoy. Siempre hay uno: si la IA no puede, lo hace el
  /// teléfono (RF-23.8). No se guarda hasta [useOrder].
  Future<OrderOffer> offerOrder(int minutes) async {
    final date = _goals.today;
    final answer = await _store.accepted()
        ? await _repository.planDay(minutes.clamp(1, maxMinutes))
        : const Err<Counted<List<DayStep>>, CoachFailure>(
            CoachFailure.unavailable,
          );
    // Se lee al final: pudo marcar una meta mientras esperaba.
    final pending = await pendingToday();
    return switch (answer) {
      Ok(:final value) => OrderOffer(
        DayOrder(date, value.value).fittedTo(pending),
        left: value.left,
      ),
      Err(:final failure) => OrderOffer(
        DayOrder.byImportance(pending, date),
        failure: failure,
      ),
    };
  }

  /// Un hábito para dejar no ocupa un lugar en el día (S-121).
  Future<List<TrackedGoal>> pendingToday() async {
    final goals = await _goals.watchGoals().first;
    return [
      for (final goal in DayPlan.of(
        goals,
        _goals.today,
        today: _goals.today,
      ).pending)
        if (!goal.goal.details.quitting) goal,
    ];
  }

  Future<void> useOrder(DayOrder order) => _store.saveOrder(order);

  Future<void> forgetOrder() => _store.forgetOrder();

  Stream<DayOrder?> watchOrder() => _store.watchOrder();
}
