import 'package:dio/dio.dart';
import 'package:mismetas/core/network.dart';
import 'package:mismetas/features/sync/data/pending_operation.dart';

typedef Json = Map<String, dynamic>;

/// Respuesta a una operación. Con `CONFLICT`, [goal] o [note] es la versión del
/// servidor.
typedef OperationAnswer = ({
  String? error,
  Json? goal,
  Json? checkIn,
  Json? restDay,
  Json? reminders,
  Json? reward,
  Json? challenge,
  Json? area,
  Json? planned,
  Json? note,
  Json? review,
  Json? letter,
  Json? win,
});

class SyncApi {
  SyncApi(this._dio);

  static const _goal =
      'id text dayPart cue why minimalVersion photoId '
      'schedules { effectiveFrom days weeklyTimes } createdOn deletedAt restartedOn '
      'target unit durationMinutes important areaId '
      'quitting ramp { to by since } revision';
  static const _checkIn =
      'id goalId localDate status skipped reason reasonText doneHour '
      'amount target revision';
  static const _area = 'id name style removed revision';
  static const _project =
      'id name why areaId dueOn finishedOn removed revision';
  static const _projectStep =
      'id projectId text position plannedOn doneOn removed revision';
  static const _task = 'id text plannedOn doneOn removed revision';
  static const _specialDate =
      'id name date yearly remindBefore removed revision';
  static const _dayFocus = 'localDate itemIds revision';
  static const _dayNote = 'localDate text mood revision';
  static const _monthReview = 'month helped change revision';
  static const _letter = 'id text writtenOn openOn openedOn removed revision';
  static const _win = 'id text date removed revision';
  static const _restDay = 'localDate resting revision';

  static const _reward =
      'id goalId milestone challengeId text enjoyedOn removed revision';
  static const _challenge = 'id goalId days startedOn endedOn end revision';

  static const _reminders =
      'morningTime morningEnabled eveningTime eveningEnabled';

  /// Lo que se envía y lo que se pide de cada operación.
  static const _operations = {
    'createGoal': ('CreateGoalInput', 'goal { $_goal }'),
    'updateGoal': ('UpdateGoalInput', 'goal { $_goal }'),
    // Sin datos agrupados: cada campo va suelto.
    'deleteGoal': (null, 'goal { $_goal }'),
    'restoreGoal': (null, 'goal { $_goal }'),
    'recordCheckIn': ('CheckInInput', 'checkIn { $_checkIn }'),
    'addAmount': ('AmountInput', 'checkIn { $_checkIn }'),
    'setRestDay': ('RestDayInput', 'restDay { $_restDay }'),
    'saveArea': ('AreaInput', 'area { $_area }'),
    'saveProject': ('ProjectInput', 'project { $_project }'),
    'saveProjectStep': ('ProjectStepInput', 'step { $_projectStep }'),
    'saveTask': ('TaskInput', 'task { $_task }'),
    'saveSpecialDate': ('SpecialDateInput', 'specialDate { $_specialDate }'),
    'setDayFocus': ('DayFocusInput', 'dayFocus { $_dayFocus }'),
    'saveDayNote': ('DayNoteInput', 'note { $_dayNote }'),
    'saveMonthReview': ('MonthReviewInput', 'review { $_monthReview }'),
    'writeLetter': ('WriteLetterInput', 'letter { $_letter }'),
    'openLetter': (null, 'letter { $_letter }'),
    'removeLetter': (null, 'letter { $_letter }'),
    'saveWin': ('WinInput', 'win { $_win }'),
    'updateReminders': ('ReminderInput', 'reminders { $_reminders }'),
    'saveReward': ('RewardInput', 'reward { $_reward }'),
    'startChallenge': ('StartChallengeInput', 'challenge { $_challenge }'),
    'endChallenge': ('EndChallengeInput', 'challenge { $_challenge }'),
  };

  final Dio _dio;

  Future<OperationAnswer> send(PendingOperation operation) async {
    final type = operation.row.type;
    final (input, entity) = _operations[type]!;
    final kinds = input == null
        ? {
            'id': 'ID',
            if (operation.payload.containsKey('openedOn')) 'openedOn': 'Date',
          }
        : {'input': input};
    final declared = [
      for (final MapEntry(:key, :value) in kinds.entries) '\$$key: $value!',
    ].join(', ');
    final passed = [for (final name in kinds.keys) '$name: \$$name'].join(', ');
    final data = await _dio.graphQl(
      'mutation(\$operationId: ID!, $declared) { '
      '$type(operationId: \$operationId, $passed) '
      '{ $entity errors { code } } }',
      {
        'operationId': operation.row.operationId,
        if (input != null)
          'input': operation.payload
        else
          for (final name in kinds.keys) name: operation.payload[name],
      },
    );
    final payload = data[type] as Json;
    final errors = (payload['errors'] as List).cast<Json>();
    return (
      error: errors.firstOrNull?['code'] as String?,
      goal: payload['goal'] as Json?,
      checkIn: payload['checkIn'] as Json?,
      restDay: payload['restDay'] as Json?,
      reminders: payload['reminders'] as Json?,
      reward: payload['reward'] as Json?,
      challenge: payload['challenge'] as Json?,
      area: payload['area'] as Json?,
      note: payload['note'] as Json?,
      review: payload['review'] as Json?,
      letter: payload['letter'] as Json?,
      win: payload['win'] as Json?,
      planned: payload[operation.planned?.answer] as Json?,
    );
  }

  /// Devuelve el id de la foto en el servidor.
  Future<String> upload(List<int> photo) async {
    const limit = Duration(minutes: 1);
    final response = await _dio.post<Json>(
      '/media',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(photo, filename: 'foto.jpg'),
      }),
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        sendTimeout: limit,
        receiveTimeout: limit,
      ),
    );
    return response.data!['id'] as String;
  }

  Future<Json> changes(int sinceRevision) async {
    final data = await _dio.graphQl(
      'query(\$since: Int!) { changes(sinceRevision: \$since) { '
      'goals { $_goal } checkIns { $_checkIn } '
      'restDays { $_restDay } areas { $_area } '
      'projects { $_project } projectSteps { $_projectStep } '
      'tasks { $_task } specialDates { $_specialDate } '
      'dayFocus { $_dayFocus } '
      'dayNotes { $_dayNote } monthReviews { $_monthReview } '
      'letters { $_letter } wins { $_win } '
      'challenges { $_challenge } rewards { $_reward } '
      'garden { purgedDays } '
      'reminders { $_reminders } '
      'purgedGoalIds nextRevision hasMore } }',
      {'since': sinceRevision},
    );
    return data['changes'] as Json;
  }

  Future<void> updateTimeZone(String timeZone) => _dio.graphQl(
    r'mutation($timeZone: String!) { '
    r'updateTimeZone(timeZone: $timeZone) { timeZone } }',
    {'timeZone': timeZone},
  );
}
