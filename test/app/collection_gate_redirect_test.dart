import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/user_collection.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';

void main() {
  const system = ColorSystem(
    id: 'sys',
    brand: 'B',
    name: 'N',
    medium: 'm',
    version: '1',
    attribution: 'a',
    items: [],
    sets: [],
  );
  const ready = CollectionReady(
    system: system,
    collection: UserCollection(systemId: 'sys'),
    overrides: [],
    palette: [],
  );

  final states = <String, AsyncValue<CollectionStatus>>{
    'loading': const AsyncLoading(),
    'error': AsyncError(StateError('boom'), StackTrace.empty),
    'missing': const AsyncData(CollectionMissing()),
    'ready': const AsyncData(ready),
  };

  const splash = AppRoutes.splash;
  const onboarding = AppRoutes.onboarding;
  const wheel = AppRoutes.wheel;

  // state → {location → expected redirect (null = stay)}
  final expected = <String, Map<String, String?>>{
    'loading': {splash: null, onboarding: splash, wheel: splash},
    'error': {splash: onboarding, onboarding: null, wheel: onboarding},
    'missing': {splash: onboarding, onboarding: null, wheel: onboarding},
    'ready': {splash: wheel, onboarding: wheel, wheel: null},
  };

  for (final MapEntry(key: name, value: cases) in expected.entries) {
    for (final MapEntry(key: location, value: target) in cases.entries) {
      test('$name at $location → ${target ?? 'stay'}', () {
        expect(collectionGateRedirect(states[name]!, location), target);
      });
    }
  }
}
