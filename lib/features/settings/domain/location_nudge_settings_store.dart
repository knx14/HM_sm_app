import 'package:shared_preferences/shared_preferences.dart';

/// 位置微調整（測定前の仮位置・測定後のピン修正）の1回あたり移動量。
class LocationNudgeSettingsStore {
  static const _stepMetersKey = 'location_nudge_step_meters';
  static const double defaultStepMeters = 0.5;
  static const List<double> allowedStepMeters = [0.1, 0.25, 0.5, 0.75, 1.0];

  Future<double> loadStepMeters() async {
    final prefs = await SharedPreferences.getInstance();
    return normalizeStepMeters(prefs.getDouble(_stepMetersKey));
  }

  Future<void> saveStepMeters(double meters) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_stepMetersKey, normalizeStepMeters(meters));
  }

  static double normalizeStepMeters(double? meters) {
    if (meters == null) return defaultStepMeters;
    for (final allowed in allowedStepMeters) {
      if ((meters - allowed).abs() < 0.000001) return allowed;
    }
    return defaultStepMeters;
  }

  static String labelFor(double meters) {
    final normalized = normalizeStepMeters(meters);
    if (normalized == 1.0) return '1.0 m';
    if (normalized == normalized.roundToDouble()) {
      return '${normalized.toInt()} m';
    }
    return '$normalized m';
  }
}
