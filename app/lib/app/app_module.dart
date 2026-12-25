import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:mismetas/app/router.dart';

@module
abstract class AppModule {
  @lazySingleton
  GoRouter get router => buildRouter();
}
