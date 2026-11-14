import 'package:flutter_test/flutter_test.dart';

import 'package:pawkets/core/constants/game_constants.dart';
import 'package:pawkets/models/pet.dart';

void main() {
  test('premium pricing constants are defined', () {
    expect(GameConstants.priceNprMonthly, greaterThan(0));
    expect(GameConstants.priceNprLifetime, greaterThan(0));
    expect(GameConstants.priceUsdMonthly, greaterThan(0));
    expect(GameConstants.priceUsdLifetime, greaterThan(0));
  });

  test('awakened pet stage remains highest stage', () {
    expect(PetStage.values.contains(PetStage.awakened), isTrue);
    expect(PetStage.fromLevel(5), PetStage.awakened);
  });
}
