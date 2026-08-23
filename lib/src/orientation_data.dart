/// Represents the current orientation of the device.
///
/// All angles are expressed in degrees.
///
/// [yaw]
/// The horizontal direction the device is facing.
/// 0° = North, 90° = East, 180° = South, 270° = West.
///
/// [pitch]
/// The vertical angle of the device's viewing direction.
/// -90° = straight down
///   0° = horizon
/// +90° = straight up.
///
/// [roll]
/// Rotation around the viewing direction.
class OrientationData {
  /// Rear-camera azimuth in degrees, normalized to `[0, 360)`.
  final double yaw;

  /// Rear-camera altitude in degrees, from down (`-90`) to up (`+90`).
  final double pitch;

  /// Signed rotation around the camera axis, approximately `-180` to `+180`.
  final double roll;

  const OrientationData({
    required this.yaw,
    required this.pitch,
    required this.roll,
  });

  /// The initial value before a valid sensor pair is available.
  static const zero = OrientationData(yaw: 0, pitch: 0, roll: 0);
}
