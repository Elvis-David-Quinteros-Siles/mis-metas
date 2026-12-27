import 'dart:ui';

/// Lo que Sol transmite. Ninguno es triste ni enojado (RF-15.2).
enum SolMood {
  asleep,
  awake,
  greeting,
  happy,
  party,

  /// Sigue con la mirada lo que se escribe.
  watching,

  /// Se tapa los ojos con las manos.
  covering,

  /// Espía con un ojo.
  peeking,

  /// Acompaña cuando algo no salió.
  tender,
}

/// El paso del día, de 0 (nada) a 5 (todo cumplido).
int solStage(int done, int total) {
  if (done == 0) return 0;
  if (done >= total) return 5;
  return (done * 5 ~/ total).clamp(1, 4);
}

SolMood solMood(int done, int total) {
  if (done == 0) return SolMood.asleep;
  if (done >= total) return SolMood.party;
  return done * 2 > total ? SolMood.happy : SolMood.awake;
}

enum SolEyes { open, joyful, closed }

enum SolMouth {
  smile,
  laugh,

  /// La «o» de quien duerme.
  snore;

  bool get isKind => switch (this) {
    smile || laugh || snore => true,
  };
}

enum SolBrows { none, raised, tender }

enum SolMotion { breathe, bounce, jump }

/// Una mano, medida desde el centro de un cuerpo de radio 50.
class SolHand {
  const SolHand(this.position, this.angle, {this.waves = false});

  final Offset position;

  /// En radianes.
  final double angle;
  final bool waves;

  static SolHand lerp(SolHand a, SolHand b, double t) => SolHand(
    Offset.lerp(a.position, b.position, t)!,
    lerpDouble(a.angle, b.angle, t)!,
    waves: t < 0.5 ? a.waves : b.waves,
  );
}

/// La postura de Sol. Entre dos posturas las manos se deslizan, y los ojos
/// parpadean para cambiar de gesto.
class SolPose {
  const SolPose({
    required this.eyes,
    required this.mouth,
    required this.left,
    required this.right,
    this.brows = SolBrows.none,
    this.motion = SolMotion.breathe,
    this.look = Offset.zero,
    this.wanders = false,
    this.eyeSize = 1.08,
    this.eyelid = 1,
    this.cap = 0,
  });

  factory SolPose.of(SolMood mood, {Offset look = Offset.zero}) {
    const low = SolHand(Offset(-56, 24), -0.35);
    const lowRight = SolHand(Offset(56, 24), 0.35);
    const cover = SolHand(Offset(-17, -2), 0.14);
    return switch (mood) {
      SolMood.asleep => const SolPose(
        eyes: SolEyes.closed,
        mouth: SolMouth.snore,
        left: SolHand(Offset(-32, 44), 0.2),
        right: SolHand(Offset(32, 44), -0.2),
        cap: 1,
      ),
      SolMood.awake => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.smile,
        left: low,
        right: lowRight,
        wanders: true,
      ),
      SolMood.greeting => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.laugh,
        brows: SolBrows.raised,
        left: low,
        right: SolHand(Offset(60, -22), 0.25, waves: true),
      ),
      SolMood.happy => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.laugh,
        brows: SolBrows.raised,
        left: SolHand(Offset(-57, 7), -0.5),
        right: SolHand(Offset(57, 7), 0.5),
        motion: SolMotion.bounce,
        eyeSize: 1.12,
      ),
      SolMood.party => const SolPose(
        eyes: SolEyes.joyful,
        mouth: SolMouth.laugh,
        brows: SolBrows.raised,
        left: SolHand(Offset(-54, -42), -0.5, waves: true),
        right: SolHand(Offset(54, -42), 0.5, waves: true),
        motion: SolMotion.jump,
      ),
      SolMood.watching => SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.smile,
        left: low,
        right: lowRight,
        look: look,
      ),
      SolMood.covering => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.smile,
        left: cover,
        right: SolHand(Offset(17, -2), -0.14),
      ),
      SolMood.peeking => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.smile,
        left: cover,
        right: SolHand(Offset(33, 24), -0.14),
      ),
      SolMood.tender => const SolPose(
        eyes: SolEyes.open,
        mouth: SolMouth.smile,
        brows: SolBrows.tender,
        left: SolHand(Offset(-34, 40), 0.35),
        right: SolHand(Offset(34, 40), -0.35),
        eyeSize: 1.18,
      ),
    };
  }

  final SolEyes eyes;
  final SolMouth mouth;
  final SolBrows brows;
  final SolMotion motion;
  final SolHand left;
  final SolHand right;

  /// Hacia dónde mira.
  final Offset look;

  /// Mira a los lados de vez en cuando.
  final bool wanders;
  final double eyeSize;

  /// 1 con los ojos abiertos y 0 en mitad del parpadeo.
  final double eyelid;

  /// Cuánto se ve el gorro de dormir.
  final double cap;

  static SolPose lerp(SolPose a, SolPose b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    final face = t < 0.5 ? a : b;
    final changes = a.eyes != b.eyes;
    return SolPose(
      eyes: face.eyes,
      mouth: face.mouth,
      brows: face.brows,
      motion: face.motion,
      wanders: face.wanders,
      left: SolHand.lerp(a.left, b.left, t),
      right: SolHand.lerp(a.right, b.right, t),
      look: Offset.lerp(a.look, b.look, t)!,
      eyeSize: lerpDouble(a.eyeSize, b.eyeSize, t)!,
      eyelid: changes ? (2 * t - 1).abs() : 1,
      cap: lerpDouble(a.cap, b.cap, t)!,
    );
  }
}
