import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/data/phone_photo_picker.dart';

void main() {
  test('rf07.2 el lado largo queda en 1600, acostada o de pie', () {
    expect(reductionOf((4000, 3000)), (side: 1200, sample: 2));
    expect(reductionOf((3000, 4000)), (side: 1200, sample: 2));
    expect(reductionOf((8000, 6000)), (side: 1200, sample: 4));
    expect(reductionOf((3000, 2000)), (side: 1066, sample: 1));
  });

  test('rf07.2 una foto pequeña no se agranda', () {
    expect(reductionOf((800, 600)), (side: 600, sample: 1));
    expect(reductionOf((1600, 1600)), (side: 1600, sample: 1));
  });
}
