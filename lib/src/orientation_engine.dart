import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import 'orientation_data.dart';

/// Calculates device orientation from accelerometer and compass data.
///
/// [OrientationEngine] combines the gravity vector obtained from the
/// accelerometer with the optional compass heading to calculate:
///
/// - **Yaw**: the device's horizontal heading.
/// - **Pitch**: the device's vertical orientation.
/// - **Roll**: the device's rotation around its forward axis.
///
/// The engine does not access sensors directly. Sensor data is provided
/// through [calculate], which keeps the orientation calculations separate
/// from sensor collection.
class OrientationEngine {
  /// Calculates the current device orientation.
  ///
  /// The [accelerometer] provides the device's gravity direction, which is
  /// used to calculate pitch and roll.
  ///
  /// The optional [compassHeading] is used as the yaw value. If no valid
  /// compass heading is available, yaw defaults to `0.0`.
  ///
  /// The accelerometer vector is normalized before calculating the angles,
  /// making the calculations independent of the magnitude of the measured
  /// acceleration.
  ///
  /// Returns [OrientationData.zero] when the accelerometer vector has a
  /// magnitude of zero and therefore cannot be used to calculate orientation.
  OrientationData calculate({
    required AccelerometerEvent accelerometer,
    double? compassHeading,
  }) {
    final ax = accelerometer.x;
    final ay = accelerometer.y;
    final az = accelerometer.z;

    // Calculate the magnitude of the acceleration vector.
    final norm = math.sqrt(ax * ax + ay * ay + az * az);

    // A zero-length vector cannot be normalized.
    if (norm == 0) {
      return OrientationData.zero;
    }

    // Normalize the acceleration vector.
    final x = ax / norm;
    final z = az / norm;

    // Calculate the vertical angle.
    //
    // -90° = ground
    //   0° = horizon
    // +90° = zenith
    final pitchRad = math.asin((-z).clamp(-1.0, 1.0));

    // Calculate rotation around the device's forward axis.
    final rollRad = math.atan2(x, z);

    // Convert radians to degrees.
    final pitch = pitchRad * 180 / math.pi;
    final roll = rollRad * 180 / math.pi;

    final rawYaw = compassHeading ?? 0.0;
    final wrappedYaw = (rawYaw % 360.0 + 360.0) % 360.0;

    return OrientationData(yaw: wrappedYaw, pitch: pitch, roll: roll);
  }
}
