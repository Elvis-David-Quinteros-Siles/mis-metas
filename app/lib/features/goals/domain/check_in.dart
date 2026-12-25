/// [none] significa desmarcado: el registro no se borra.
enum CheckInStatus {
  done,
  minimal,
  none;

  bool get isFulfilled => this != none;
}
