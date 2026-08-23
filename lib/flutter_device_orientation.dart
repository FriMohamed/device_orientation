export 'src/orientation_data.dart';

import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';

import 'src/orientation_data.dart';
import 'src/orientation_engine.dart';
import 'src/sensor_service.dart';

/// Provides processed device orientation data.
///
/// [DeviceOrientation] acts as the main entry point for the orientation
/// system. It connects:
///
/// ```text
/// SensorService
///       ↓
/// raw sensor data
///       ↓
/// OrientationEngine
///       ↓
/// OrientationData
/// ```
///
/// The class listens to raw accelerometer and magnetometer data through
/// [SensorService], passes that data to [OrientationEngine] for processing,
/// and exposes the resulting [OrientationData] through both:
///
/// - [data] for accessing the latest orientation synchronously.
/// - [stream] for reacting to orientation changes asynchronously.
class DeviceOrientation {
  /// Provides raw accelerometer and magnetometer sensor data.
  final SensorService _sensorService = SensorService();

  /// Calculates orientation from raw sensor data.
  final OrientationEngine _engine = OrientationEngine();

  /// Broadcast stream controller used to publish orientation updates.
  ///
  /// A broadcast stream allows multiple listeners to subscribe to the
  /// orientation updates simultaneously.
  final StreamController<OrientationData> _controller =
      StreamController<OrientationData>.broadcast();

  /// The most recently calculated orientation.
  ///
  /// Initialized with [OrientationData.zero] until the first sensor update
  /// is processed.
  OrientationData _data = OrientationData.zero;

  /// Returns the latest calculated orientation.
  OrientationData get data => _data;

  /// Stream of calculated orientation updates.
  ///
  /// A new [OrientationData] value is emitted whenever the sensor service
  /// provides new sensor data and the orientation engine calculates a
  /// new result.
  Stream<OrientationData> get stream => _controller.stream;

  /// Starts collecting sensor data and calculating device orientation.
  ///
  /// Sensor updates are received from [SensorService] and passed to
  /// [OrientationEngine]. The calculated result is then:
  ///
  /// 1. Stored as the current [data].
  /// 2. Added to [stream] so listeners can react to the update.
  void start() {
    _sensorService.start(
      onUpdate:
          (AccelerometerEvent accelerometer, MagnetometerEvent magnetometer) {
            final result = _engine.calculate(
              accelerometer: accelerometer,
              magnetometer: magnetometer,
            );

            _data = result;
            _controller.add(result);
          },
    );
  }

  /// Stops collecting sensor data.
  ///
  /// This does not close the orientation stream, so [start] can be called
  /// again later.
  void stop() {
    _sensorService.stop();
  }

  /// Releases all resources used by [DeviceOrientation].
  ///
  /// This stops the sensor subscriptions and closes the orientation stream.
  /// After calling [dispose], the instance should no longer be used.
  void dispose() {
    stop();
    _controller.close();
  }
}
