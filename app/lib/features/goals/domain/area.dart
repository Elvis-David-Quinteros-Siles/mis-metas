import 'package:equatable/equatable.dart';

/// Parte de la vida a la que pertenece una meta (RF-25).
final class Area extends Equatable {
  const Area({required this.id, required this.style, this.name});

  final String id;

  /// Nulo en las de la app que la persona no renombró: su nombre está en los
  /// archivos de idioma.
  final String? name;

  /// Color e ícono, de 0 a [styles] - 1.
  final int style;

  static const styles = 12;
  static const maxName = 30;

  /// Las que se pueden tener a la vez (RF-25.2).
  static const maxAreas = 12;

  /// Las que trae la app. Sus ids son los mismos en todas las cuentas, así dos
  /// teléfonos no las crean dos veces.
  static const builtIn = [
    Area(id: '00000000-0000-7000-8000-000000000001', style: 0),
    Area(id: '00000000-0000-7000-8000-000000000002', style: 1),
    Area(id: '00000000-0000-7000-8000-000000000003', style: 2),
    Area(id: '00000000-0000-7000-8000-000000000004', style: 3),
    Area(id: '00000000-0000-7000-8000-000000000005', style: 4),
    Area(id: '00000000-0000-7000-8000-000000000006', style: 5),
  ];

  @override
  List<Object?> get props => [id, name, style];

  @override
  bool get stringify => false;
}
