import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

/// 次の1回の測定位置だけを一時的にずらす状態。
/// 測定後のピン修正（別の地点を編集する状態）とは混ぜない。
class NextLocationAdjustment {
  static const Duration holdDuration = Duration(seconds: 5);
  /// 未設定時の既定ピッチ。実際の移動量は設定画面の選択値を使う。
  static const double stepMeters = 0.5;

  bool arrowsVisible = false;
  LatLng? provisional;
  int _generation = 0;

  int place(LatLng point) {
    arrowsVisible = true;
    provisional = point;
    return ++_generation;
  }

  int move(LatLng point) {
    arrowsVisible = true;
    provisional = point;
    return ++_generation;
  }

  void disarm() {
    arrowsVisible = false;
    provisional = null;
    _generation++;
  }

  /// 最後の操作から持っていた世代だけが時間切れを適用できる。
  /// GPSが無いときは矢印だけ消し、現在地へ戻したことにはしない。
  LocationHoldOutcome expire(int generation, LatLng? gps) {
    if (generation != _generation) return LocationHoldOutcome.stale;
    arrowsVisible = false;
    provisional = null;
    _generation++;
    if (gps == null) return LocationHoldOutcome.gpsUnavailable;
    return LocationHoldOutcome.resumedToGps;
  }
}

enum LocationHoldOutcome { stale, resumedToGps, gpsUnavailable }

class LocationHoldApplication {
  const LocationHoldApplication({
    required this.clearManual,
    required this.resumeToGps,
    required this.gpsUnavailable,
  });

  final bool clearManual;
  final bool resumeToGps;
  final bool gpsUnavailable;

  static LocationHoldApplication? fromOutcome(LocationHoldOutcome outcome) {
    switch (outcome) {
      case LocationHoldOutcome.stale:
        return null;
      case LocationHoldOutcome.resumedToGps:
        return const LocationHoldApplication(
          clearManual: true,
          resumeToGps: true,
          gpsUnavailable: false,
        );
      case LocationHoldOutcome.gpsUnavailable:
        return const LocationHoldApplication(
          clearManual: true,
          resumeToGps: false,
          gpsUnavailable: true,
        );
    }
  }
}

/// 緯度方向 111,000 m/degree、経度は緯度の cos で縮める。
/// 極付近で経度スケールが潰れるときは null。
LatLng? offsetLatLngMeters(
  LatLng origin, {
  double latMeters = 0,
  double lngMeters = 0,
}) {
  const metersPerLatitudeDegree = 111000.0;
  final latDelta = latMeters / metersPerLatitudeDegree;
  final lngScale = math.cos(origin.latitude * math.pi / 180);
  if (lngScale.abs() < 0.000001) return null;
  final lngDelta = lngMeters / (metersPerLatitudeDegree * lngScale);
  return LatLng(
    origin.latitude + latDelta,
    origin.longitude + lngDelta,
  );
}
