import 'dart:async';

import 'package:flutter_compass/flutter_compass.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Provides access to the device's raw motion and compass sensor data.
///
/// [SensorService] listens to two sensor sources:
/// - The accelerometer, provided by `sensors_plus`.
/// - The compass heading, provided by `flutter_compass`.
///
/// Whenever either sensor produces a new value, [onUpdate] is called with
/// the latest accelerometer event and the most recent compass heading.
///
/// The service does not perform any orientation calculations. Its
/// responsibility is only to collect and forward sensor data.
class SensorService {
  /// Subscription to the accelerometer sensor stream.
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  /// Subscription to the compass sensor stream.
  StreamSubscription<CompassEvent>? _compassSubscription;

  /// The most recent accelerometer reading.
  ///
  /// This is cached so that a compass update can also provide the latest
  /// accelerometer value.
  AccelerometerEvent? _accelerometer;

  /// The most recent compass heading in degrees.
  ///
  /// This value can be `null` when the compass does not provide a valid
  /// heading.
  double? _heading;

  /// Starts listening to the accelerometer and compass sensors.
  ///
  /// [onUpdate] is called whenever a new accelerometer or compass value
  /// is received.
  ///
  /// The callback receives:
  /// - The latest accelerometer reading.
  /// - The latest available compass heading.
  ///
  /// If a compass event is received before any accelerometer event,
  /// the callback is not invoked because there is no accelerometer
  /// reading available yet.
  void start({
    required void Function(AccelerometerEvent accelerometer, double? heading)
    onUpdate,
  }) {
    _compassSubscription = FlutterCompass.events?.listen((event) {
      _heading = event.heading;

      if (_accelerometer != null) {
        onUpdate(_accelerometer!, _heading);
      }
    });

    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      _accelerometer = event;
      onUpdate(event, _heading);
    });
  }

  /// Stops listening to both sensor streams.
  ///
  /// This cancels the accelerometer and compass subscriptions and releases
  /// their associated stream resources.
  void stop() {
    _accelerometerSubscription?.cancel();
    _compassSubscription?.cancel();

    _accelerometerSubscription = null;
    _compassSubscription = null;
  }

  /// Releases all resources used by the service.
  ///
  /// Currently this is equivalent to calling [stop].
  void dispose() {
    stop();
  }
}