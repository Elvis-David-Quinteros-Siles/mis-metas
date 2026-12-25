import 'dart:io';

/// RNF-04: el dominio mantiene al menos 90 % de cobertura.
void main() {
  var enDominio = false;
  var total = 0;
  var cubiertas = 0;
  for (final linea in File('coverage/lcov.info').readAsLinesSync()) {
    if (linea.startsWith('SF:')) {
      enDominio = linea.replaceAll(r'\', '/').contains('/domain/');
    } else if (enDominio && linea.startsWith('DA:')) {
      total++;
      if (!linea.endsWith(',0')) cubiertas++;
    }
  }
  if (total == 0) {
    stdout.writeln('Todavía no hay código de dominio que medir.');
    return;
  }
  final porcentaje = cubiertas * 100 / total;
  stdout.writeln('Cobertura del dominio: ${porcentaje.toStringAsFixed(1)} %');
  if (porcentaje < 90) exitCode = 1;
}
