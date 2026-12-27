import 'package:mismetas/features/auth/domain/local_data.dart';

class FakeLocalData implements LocalData {
  String? currentOwner;
  bool goals = false;
  bool pending = false;
  int clears = 0;

  @override
  Future<String?> owner() async => currentOwner;

  @override
  Future<void> saveOwner(String userId) async => currentOwner = userId;

  @override
  Future<bool> hasGoals() async => goals;

  @override
  Future<bool> hasPendingChanges() async => pending;

  @override
  Future<void> clear() async {
    clears++;
    currentOwner = null;
    goals = false;
    pending = false;
  }
}
