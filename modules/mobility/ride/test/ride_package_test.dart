import 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart';
import 'package:test/test.dart';

void main() {
  test('public package exposes framework-independent lifecycle contracts', () {
    expect(RideStatus.values, hasLength(8));
    expect(
      const RideLifecycle(status: RideStatus.searching)
          .canTransitionTo(RideStatus.driverAssigned),
      isTrue,
    );
  });
}
