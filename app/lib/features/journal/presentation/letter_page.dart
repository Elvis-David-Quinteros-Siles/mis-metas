import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/presentation/envelope.dart';
import 'package:mismetas/features/journal/presentation/letter_actions.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Una carta ya abierta (RF-34.3).
class LetterPage extends StatelessWidget {
  const LetterPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final state = context.watch<MemoriesCubit>().state;
    final letter = switch (state) {
      final MemoriesReady ready => ready.letter(id),
      MemoriesLoading() || MemoriesError() => null,
    };
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Header(letter),
          if (state is MemoriesError)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(texts.loadFailed),
            ),
          if (letter != null) _Body(letter),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.letter);

  final Letter? letter;

  Future<void> _delete(BuildContext context, Letter letter) async {
    final router = GoRouter.of(context);
    if (await deleteLetter(context, letter)) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final sky = Theme.of(context).extension<SkyColors>()!.stages.last;
    final letter = this.letter;
    return ColoredBox(
      color: sky.sky,
      child: CustomPaint(
        painter: _Hills(sky),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              const SizedBox(
                height: 212,
                width: double.infinity,
                child: Align(
                  alignment: Alignment(0, 0.3),
                  child: Envelope(size: 160, isOpen: true),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BackButton(color: sky.text),
                    if (letter != null)
                      IconButton(
                        tooltip: AppLocalizations.of(context).deleteLetter,
                        color: sky.text,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => unawaited(_delete(context, letter)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.letter);

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = context.read<MemoriesCubit>().today;
    final text = letter.readableText;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              child: SceneTitle(texts.fromYouToYou),
            ),
            Text(
              text == null
                  ? texts.letterWaits(texts.longDate(letter.openOn, today))
                  : texts.letterWrittenOn(texts.dateWithYear(letter.writtenOn)),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (text != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 18,
                      height: 28 / 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => unawaited(context.push(Routes.writeLetter)),
                child: Text(texts.writeAnother),
              ),
              const SizedBox(height: 10),
              Text(
                texts.letterKept,
                textAlign: TextAlign.center,
                style: soft(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Las montañas de detrás del sobre.
class _Hills extends CustomPainter {
  const _Hills(this.sky);

  final SkyStage sky;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, height - 56)
          ..cubicTo(
            width * 0.2,
            height - 104, //
            width * 0.34,
            height - 88,
            width * 0.53,
            height - 62,
          )
          ..cubicTo(
            width * 0.7,
            height - 40, //
            width * 0.86,
            height - 48,
            width,
            height - 70,
          )
          ..lineTo(width, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = sky.far,
      )
      ..drawPath(
        Path()
          ..moveTo(0, height - 24)
          ..cubicTo(
            width * 0.22,
            height - 56, //
            width * 0.42,
            height - 34,
            width * 0.61,
            height - 30,
          )
          ..quadraticBezierTo(width * 0.84, height - 28, width, height - 48)
          ..lineTo(width, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = sky.near,
      );
  }

  @override
  bool shouldRepaint(_Hills old) => old.sky != sky;
}
