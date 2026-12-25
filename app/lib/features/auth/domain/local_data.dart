/// Las metas guardadas en este teléfono y la cuenta a la que pertenecen.
abstract interface class LocalData {
  Future<String?> owner();

  Future<void> saveOwner(String userId);

  Future<bool> hasGoals();

  /// Si hay cambios que todavía no llegaron al servidor.
  Future<bool> hasPendingChanges();

  /// Borra todo lo de la cuenta. El tema es del teléfono y se conserva.
  Future<void> clear();
}
