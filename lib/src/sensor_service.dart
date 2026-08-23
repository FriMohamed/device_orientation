import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';

/// Provides access to the device's raw motion sensor data.
///
/// [SensorService] listens to two sensor sources:
/// - The accelerometer, provided by `sensors_plus`.
/// - The magnetometer, provided by `sensors_plus`.
///
/// Whenever either sensor produces a new value, [onUpdate] is called with
/// the latest accelerometer and magnetometer events.
///
/// The service does not perform any orientation calculations. Its
/// responsibility is only to collect and forward sensor data.
class SensorService {
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<MagnetometerEvent>? _magnetometerSubscription;

  AccelerometerEvent? _accelerometer;
  MagnetometerEvent? _magnetometer;

  /// Starts listening and combines the latest values from both streams.
  void start({
    required void Function(
      AccelerometerEvent accelerometer,
      MagnetometerEvent magnetometer,
    )
    onUpdate,
  }) {
    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      _accelerometer = event;

      _notifyIfReady(onUpdate);
    });

    _magnetometerSubscription = magnetometerEventStream().listen((event) {
      _magnetometer = event;

      _notifyIfReady(onUpdate);
    });
  }

  void _notifyIfReady(
    void Function(
      AccelerometerEvent accelerometer,
      MagnetometerEvent magnetometer,
    )
    onUpdate,
  ) {
    final accelerometer = _accelerometer;
    final magnetometer = _magnetometer;

    if (accelerometer == null || magnetometer == null) {
      return;
    }

    onUpdate(accelerometer, magnetometer);
  }

  /// Stops listening to both sensor streams and clears cached samples.
  void stop() {
    _accelerometerSubscription?.cancel();
    _magnetometerSubscription?.cancel();

    _accelerometerSubscription = null;
    _magnetometerSubscription = null;

    _accelerometer = null;
    _magnetometer = null;
  }

  /// Releases the sensor stream subscriptions.
  void dispose() {
    stop();
  }
}
