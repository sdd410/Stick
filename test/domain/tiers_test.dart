import 'package:flutter_test/flutter_test.dart';
import 'package:stick/domain/entitlement.dart';
import 'package:stick/domain/tiers.dart';

void main() {
  test('every launch feature is Pro', () {
    for (final f in Feature.values) {
      expect(tiers[f], Tier.pro);
      expect(canUse(f, Entitlement.free), isFalse);
      expect(canUse(f, const Entitlement(source: ProSource.monthly)), isTrue);
    }
  });
}
