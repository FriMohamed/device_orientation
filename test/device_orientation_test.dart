import 'package:flutter_device_orientation/src/orientation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  final engine = OrientationEngine();
  final timestamp = DateTime.fromMillisecondsSinceEpoch(0);

  AccelerometerEvent accelerometer(double x, double y, double z) =>
      AccelerometerEvent(x, y, z, timestamp);

  MagnetometerEvent magnetometer(double x, double y, double z) =>
      MagnetometerEvent(x, y, z, timestamp);

  group('OrientationEngine', () {
    test('returns zero for a zero accelerometer vector', () {
      final result = engine.calculate(
        accelerometer: accelerometer(0, 0, 0),
        magnetometer: magnetometer(0, 0, 1),
      );

      expect(result.yaw, 0);
      expect(result.pitch, 0);
      expect(result.roll, 0);
    });

    test('returns zero for a zero magnetometer vector', () {
      final result = engine.calculate(
        accelerometer: accelerometer(0, -1, 0),
        magnetometer: magnetometer(0, 0, 0),
      );

      expect(result.yaw, 0);
      expect(result.pitch, 0);
      expect(result.roll, 0);
    });

    test('returns zero for parallel gravity and magnetic vectors', () {
      final result = engine.calculate(
        accelerometer: accelerometer(0, -1, 0),
        magnetometer: magnetometer(0, -2, 0),
      );

      expect(result.yaw, 0);
      expect(result.pitch, 0);
      expect(result.roll, 0);
    });

    test('maps cardinal camera directions to normalized yaw', () {
      final cases = <({MagnetometerEvent magnetic, double yaw})>[
        (magnetic: magnetometer(0, 0, -1), yaw: 0),
        (magnetic: magnetometer(1, 0, 0), yaw: 90),
        (magnetic: magnetometer(0, 0, 1), yaw: 180),
        (magnetic: magnetometer(-1, 0, 0), yaw: 270),
      ];

      for (final testCase in cases) {
        final result = engine.calculate(
          accelerometer: accelerometer(0, -1, 0),
          magnetometer: testCase.magnetic,
        );

        expect(result.yaw, closeTo(testCase.yaw, 1e-9));
        expect(result.yaw, inInclusiveRange(0, 359.999999999));
        expect(result.pitch, closeTo(0, 1e-9));
      }
    });

    test('uses the public down, horizon, and up pitch convention', () {
      final down = engine.calculate(
        accelerometer: accelerometer(0, 0, 1),
        magnetometer: magnetometer(0, 1, 0),
      );
      final horizon = engine.calculate(
        accelerometer: accelerometer(0, -1, 0),
        magnetometer: magnetometer(0, 0, -1),
      );
      final up = engine.calculate(
        accelerometer: accelerometer(0, 0, -1),
        magnetometer: magnetometer(0, 1, 0),
      );

      expect(down.pitch, closeTo(-90, 1e-9));
      expect(horizon.pitch, closeTo(0, 1e-9));
      expect(up.pitch, closeTo(90, 1e-9));
    });

    test('keeps North yaw while reporting clockwise camera-axis roll', () {
      final result = engine.calculate(
        accelerometer: accelerometer(-1, 0, 0),
        magnetometer: magnetometer(0, 0, -1),
      );

      expect(result.yaw, closeTo(0, 1e-9));
      expect(result.pitch, closeTo(0, 1e-9));
      expect(result.roll, closeTo(90, 1e-9));
    });

    test('uses zero yaw at the azimuth singularity', () {
      final result = engine.calculate(
        accelerometer: accelerometer(0, 0, -1),
        magnetometer: magnetometer(0, 1, 0),
      );

      expect(result.yaw, 0);
      expect(result.pitch, closeTo(90, 1e-9));
    });
  });
}
