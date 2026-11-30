import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/model/color_system.dart';
import '../../core/model/color_system_validation.dart';

/// Thrown by [ColorSystemRepository.loadSystem] for an id no bundled system
/// has.
class ColorSystemNotFoundError extends ArgumentError {
  ColorSystemNotFoundError(String id)
    : super.value(id, 'id', 'No colour system with this id');
}

/// Discovers and loads every colour system bundled under [systemsDirectory].
///
/// Systems are found through the asset manifest, so adding a new
/// `assets/systems/<name>.json` file is the whole change needed to ship a
/// new system. Every file is validated on load; an invalid file makes loading
/// fail with a [FormatException] naming the system and the problem.
class ColorSystemRepository {
  ColorSystemRepository(this._bundle);

  static const systemsDirectory = 'assets/systems/';

  final AssetBundle _bundle;
  Future<Map<String, ColorSystem>>? _systems;

  /// Summaries of every bundled system, in asset path order.
  Future<List<ColorSystemSummary>> listSystems() async {
    final systems = await _loadAll();
    return [for (final s in systems.values) ColorSystemSummary.of(s)];
  }

  /// The system with [id]. Throws [ColorSystemNotFoundError] if none exists.
  Future<ColorSystem> loadSystem(String id) async {
    final systems = await _loadAll();
    return systems[id] ?? (throw ColorSystemNotFoundError(id));
  }

  Future<Map<String, ColorSystem>> _loadAll() {
    return _systems ??= _discoverAndLoad().catchError((
      Object e,
      StackTrace st,
    ) {
      _systems = null; // Allow a retry instead of caching the failure.
      Error.throwWithStackTrace(e, st);
    });
  }

  Future<Map<String, ColorSystem>> _discoverAndLoad() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final paths =
        manifest
            .listAssets()
            .where(
              (p) =>
                  p.startsWith(systemsDirectory) &&
                  p.endsWith('.json') &&
                  !p.substring(systemsDirectory.length).contains('/'),
            )
            .toList()
          ..sort();

    final systems = <String, ColorSystem>{};
    for (final path in paths) {
      final system = parseColorSystem(
        await _bundle.loadString(path, cache: false),
        source: path,
      );
      if (systems.containsKey(system.id)) {
        throw FormatException(
          'Colour system ${system.id}: duplicate system id (in $path)',
        );
      }
      systems[system.id] = system;
    }
    return systems;
  }
}

final colorSystemRepositoryProvider = Provider<ColorSystemRepository>(
  (ref) => ColorSystemRepository(rootBundle),
);
