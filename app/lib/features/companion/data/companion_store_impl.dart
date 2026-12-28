import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

typedef _Json = Map<String, dynamic>;

class CompanionStoreImpl implements CompanionStore {
  const CompanionStoreImpl(this._database);

  final AppDatabase _database;

  @override
  Future<bool> accepted() async =>
      await _database.readState(StateKey.coachAccepted) != null;

  @override
  Future<void> saveAccepted() =>
      _database.writeState(StateKey.coachAccepted, 'true');

  Selectable<ChatMessage> get _messages => (_database.select(
    _database.chatMessages,
  )..orderBy([(m) => OrderingTerm(expression: m.id)])).map(_toDomain);

  @override
  Stream<List<ChatMessage>> watchMessages() => _messages.watch();

  @override
  Future<List<ChatMessage>> messages() => _messages.get();

  @override
  Future<void> add(ChatMessage message) => _database
      .into(_database.chatMessages)
      .insert(
        ChatMessagesCompanion.insert(
          author: message.author.wireName,
          content: message.text,
          proposals: Value(_encode(message.proposals)),
        ),
      );

  @override
  Future<void> update(ChatMessage message) =>
      (_database.update(
        _database.chatMessages,
      )..where((m) => m.id.equals(message.id))).write(
        ChatMessagesCompanion(proposals: Value(_encode(message.proposals))),
      );

  @override
  Future<void> forgetMessages() =>
      _database.delete(_database.chatMessages).go();

  @override
  Stream<DayOrder?> watchOrder() =>
      _database.watchState(StateKey.dayPlan).distinct().map((value) {
        if (value == null) return null;
        final json = jsonDecode(value) as _Json;
        return DayOrder(LocalDate.parse(json['date'] as String), [
          for (final step in (json['steps'] as List).cast<_Json>())
            DayStep(
              step['goalId'] as String,
              useMinimal: step['useMinimal'] as bool,
            ),
        ]);
      });

  @override
  Future<void> saveOrder(DayOrder order) => _database.writeState(
    StateKey.dayPlan,
    jsonEncode({
      'date': '${order.date}',
      'steps': [
        for (final step in order.steps)
          {'goalId': step.goalId, 'useMinimal': step.useMinimal},
      ],
    }),
  );

  @override
  Future<void> forgetOrder() => _database.deleteState(StateKey.dayPlan);

  static ChatMessage _toDomain(ChatMessageRow row) => ChatMessage(
    enumOf(ChatAuthor.values, row.author),
    row.content,
    id: row.id,
    proposals: [
      for (final p in (jsonDecode(row.proposals) as List).cast<_Json>())
        ChatProposal(
          GoalDraft(
            text: p['text'] as String,
            days: {...(p['days'] as List).cast<int>()},
            dayPart: enumOf(DayPart.values, p['dayPart'] as String),
            cue: p['cue'] as String,
            minimalVersion: p['minimalVersion'] as String,
          ),
          goalId: p['goalId'] as String?,
          state: enumOf(ProposalState.values, p['state'] as String),
        ),
    ],
  );

  static String _encode(List<ChatProposal> proposals) => jsonEncode([
    for (final ChatProposal(:draft, :goalId, :state) in proposals)
      {
        'text': draft.text,
        'days': [...draft.days],
        'dayPart': draft.dayPart.wireName,
        'cue': draft.cue,
        'minimalVersion': draft.minimalVersion,
        'goalId': goalId,
        'state': state.wireName,
      },
  ]);
}
