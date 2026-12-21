import 'package:ky_fnb_domain/ky_fnb_domain.dart';
import 'package:test/test.dart';

void main() {
  test('dietary tags retain stable display labels', () {
    expect(FnbDietaryTag.vegetarian.label, 'Vegetarian');
    expect(FnbDietaryTag.glutenFree.label, 'Gluten free');
    expect(FnbDietaryTag.halalFriendly.label, 'Halal friendly');
  });

  test('only explicitly modelled allergen tags are classified as allergens', () {
    expect(FnbDietaryTag.containsNuts.isAllergen, isTrue);
    expect(FnbDietaryTag.containsShellfish.isAllergen, isTrue);
    expect(FnbDietaryTag.vegan.isAllergen, isFalse);
  });

  test('all dietary tags remain enumerable', () {
    expect(FnbDietaryTag.values, hasLength(8));
  });
}
