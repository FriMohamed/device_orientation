import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import 'orientation_data.dart';

/// Calculates rear-camera orientation from accelerometer and magnetometer data.
///
/// [OrientationEngine] combines the accelerometer gravity vector and the
/// magnetometer field vector to calculate:
///
/// - **Yaw**: rear-camera azimuth.
/// - **Pitch**: rear-camera altitude.
/// - **Roll**: phone rotation around the camera axis.
///
/// The engine does not access sensors directly. Sensor data is provided
/// through [calculate], which keeps the orientation calculations separate
/// from sensor collection.
class OrientationEngine {
  /// Calculates the current device orientation.
  ///
  /// [accelerometer] provides the gravity direction and [magnetometer]
  /// provides the magnetic north reference. Together they define an
  /// Earth-relative basis for the rear camera, modeled as device `-Z`.
  ///
  /// The accelerometer vector is normalized before calculating the angles,
  /// making the calculations independent of the magnitude of the measured
  /// acceleration.
  ///
  /// Returns [OrientationData.zero] when either sensor vector is unusable or
  /// the vectors cannot define an Earth-relative basis.
  OrientationData calculate({
    required AccelerometerEvent accelerometer,
    required MagnetometerEvent magnetometer,
  }) {
    // ============================================================
    // 1. SENSOR VECTORS
    // ============================================================

    final ax = accelerometer.x;
    final ay = accelerometer.y;
    final az = accelerometer.z;

    final mx = magnetometer.x;
    final my = magnetometer.y;
    final mz = magnetometer.z;

    // ============================================================
    // 2. NORMALIZE GRAVITY
    // ============================================================

    final gravityLength = math.sqrt(ax * ax + ay * ay + az * az);

    if (gravityLength < 1e-6) {
      return OrientationData.zero;
    }

    final gx = ax / gravityLength;
    final gy = ay / gravityLength;
    final gz = az / gravityLength;

    // ============================================================
    // 3. NORMALIZE MAGNETIC FIELD
    // ============================================================

    final magneticLength = math.sqrt(mx * mx + my * my + mz * mz);

    if (magneticLength < 1e-6) {
      return OrientationData.zero;
    }

    final mxn = mx / magneticLength;
    final myn = my / magneticLength;
    final mzn = mz / magneticLength;

    // ============================================================
    // 4. EARTH BASIS
    //
    // Earth:
    //
    // X = East
    // Y = North
    // Z = Up
    // ============================================================

    // East = magnetic × gravity
    var eastX = myn * gz - mzn * gy;
    var eastY = mzn * gx - mxn * gz;
    var eastZ = mxn * gy - myn * gx;

    final eastLength = math.sqrt(eastX * eastX + eastY * eastY + eastZ * eastZ);

    if (eastLength < 1e-6) {
      return OrientationData.zero;
    }

    eastX /= eastLength;
    eastY /= eastLength;
    eastZ /= eastLength;

    // North = gravity × East
    var northX = gy * eastZ - gz * eastY;
    var northY = gz * eastX - gx * eastZ;
    var northZ = gx * eastY - gy * eastX;

    final northLength = math.sqrt(
      northX * northX + northY * northY + northZ * northZ,
    );

    if (northLength < 1e-6) {
      return OrientationData.zero;
    }

    northX /= northLength;
    northY /= northLength;
    northZ /= northLength;

    // Up = opposite of accelerometer gravity direction.
    final upX = -gx;
    final upY = -gy;
    final upZ = -gz;

    // ============================================================
    // 5. CAMERA FORWARD VECTOR
    //
    // Rear camera ≈ device -Z.
    // ============================================================

    const cameraX = 0.0;
    const cameraY = 0.0;
    const cameraZ = -1.0;

    final cameraEast = eastX * cameraX + eastY * cameraY + eastZ * cameraZ;

    final cameraNorth = northX * cameraX + northY * cameraY + northZ * cameraZ;

    final cameraUp = upX * cameraX + upY * cameraY + upZ * cameraZ;

    // ============================================================
    // 6. CAMERA ALTITUDE
    // ============================================================

    final altitudeRad = math.asin(cameraUp.clamp(-1.0, 1.0));

    final altitude = -_radToDeg(altitudeRad);

    // ============================================================
    // 7. CAMERA AZIMUTH
    // ============================================================

    final horizontalLength = math.sqrt(
      cameraEast * cameraEast + cameraNorth * cameraNorth,
    );

    double yaw;

    if (horizontalLength < 1e-6) {
      // Azimuth is undefined near zenith/nadir.
      yaw = 0.0;
    } else {
      final azimuthRad = math.atan2(cameraEast, cameraNorth);

      yaw = _normalizeDegrees(_radToDeg(azimuthRad));
    }

    // ============================================================
    // 8. PHONE TOP VECTOR
    //
    // Device +Y = top of the phone.
    // ============================================================

    final phoneTopEast = eastY;
    final phoneTopNorth = northY;
    final phoneTopUp = upY;

    // ============================================================
    // 9. PROJECT PHONE TOP ONTO CAMERA PLANE
    // ============================================================

    final topDotCamera =
        phoneTopEast * cameraEast +
        phoneTopNorth * cameraNorth +
        phoneTopUp * cameraUp;

    final topPlaneEast = phoneTopEast - topDotCamera * cameraEast;

    final topPlaneNorth = phoneTopNorth - topDotCamera * cameraNorth;

    final topPlaneUp = phoneTopUp - topDotCamera * cameraUp;

    // ============================================================
    // 10. PROJECT EARTH UP ONTO CAMERA PLANE
    // ============================================================

    final referenceDotCamera = cameraUp;

    final referenceEast = -referenceDotCamera * cameraEast;

    final referenceNorth = -referenceDotCamera * cameraNorth;

    final referenceUp = 1.0 - referenceDotCamera * cameraUp;

    // ============================================================
    // 11. SIGNED ROLL ANGLE
    // ============================================================

    final crossEast = referenceNorth * topPlaneUp - referenceUp * topPlaneNorth;

    final crossNorth = referenceUp * topPlaneEast - referenceEast * topPlaneUp;

    final crossUp =
        referenceEast * topPlaneNorth - referenceNorth * topPlaneEast;

    final sinRoll =
        cameraEast * crossEast + cameraNorth * crossNorth + cameraUp * crossUp;

    final cosRoll =
        referenceEast * topPlaneEast +
        referenceNorth * topPlaneNorth +
        referenceUp * topPlaneUp;

    final rollRad = math.atan2(sinRoll, cosRoll);

    final roll = _normalizeSignedDegrees(_radToDeg(rollRad));

    // ============================================================
    // 12. RESULT
    // ============================================================

    return OrientationData(yaw: yaw, pitch: altitude, roll: roll);
  }

  double _radToDeg(double radians) {
    return radians * 180.0 / math.pi;
  }

  double _normalizeDegrees(double degrees) {
    return (degrees % 360.0 + 360.0) % 360.0;
  }

  double _normalizeSignedDegrees(double degrees) {
    var result = degrees % 360.0;

    if (result > 180.0) {
      result -= 360.0;
    }

    if (result <= -180.0) {
      result += 360.0;
    }

    return result;
  }
}
