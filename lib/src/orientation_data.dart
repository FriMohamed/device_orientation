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
  final double yaw;
  final double pitch;
  final double roll;

  const OrientationData({
    required this.yaw,
    required this.pitch,
    required this.roll,
  });

  static const zero = OrientationData(
    yaw: 0,
    pitch: 0,
    roll: 0,
  );
}