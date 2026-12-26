import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

sealed class PhotoState {
  const PhotoState();
}

final class PhotoLoading extends PhotoState {
  const PhotoLoading();
}

final class PhotoReady extends PhotoState {
  const PhotoReady(this.content);
  final Uint8List content;
}

final class PhotoUnavailable extends PhotoState {
  const PhotoUnavailable();
}

class PhotoCubit extends Cubit<PhotoState> {
  PhotoCubit(this._photos) : super(const PhotoLoading());

  final PhotoUseCases _photos;

  Future<void> open(String id) async {
    final result = await _photos.open(id);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => PhotoReady(Uint8List.fromList(value)),
      Err() => const PhotoUnavailable(),
    });
  }
}

/// La foto de una meta. Sin internet se ve si ya estuvo en este teléfono.
class GoalPhoto extends StatelessWidget {
  GoalPhoto(this.photoId, {required this.label})
    : super(key: ValueKey(photoId));

  final String photoId;
  final String label;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PhotoCubit(getIt())..open(photoId),
    child: BlocBuilder<PhotoCubit, PhotoState>(
      builder: (context, state) => switch (state) {
        PhotoLoading() => const SizedBox(height: _height),
        PhotoReady(:final content) => ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            content,
            height: _height,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: label,
          ),
        ),
        PhotoUnavailable() => Text(
          AppLocalizations.of(context).photoUnavailable,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      },
    ),
  );

  static const _height = 220.0;
}
