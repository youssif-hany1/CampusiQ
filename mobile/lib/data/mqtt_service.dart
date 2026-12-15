import 'dart:async';
import 'dart:convert';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../config.dart';

/// One decoded MQTT message from a prototype node.
class MqttEvent {
  const MqttEvent({
    required this.deviceId,
    required this.kind, // telemetry | status | availability | ack
    required this.payload,
  });

  final String deviceId;
  final String kind;

  /// Decoded JSON map, or {'value': 'online'|'offline'} for availability.
  final Map<String, dynamic> payload;
}

/// Live-mode MQTT client. Same broker, topics and payloads as
/// the web app (docs/API-CONTRACT.md):
///   college/{deviceId}/telemetry     ESP32 -> app (QoS 0)
///   college/{deviceId}/status        ESP32 -> app (QoS 1, retained)
///   college/{deviceId}/availability  online/offline Last Will
///   college/{deviceId}/commands      app -> ESP32 (QoS 1)
///   college/{deviceId}/ack           ESP32 -> app (QoS 1)
class MqttService {
  MqttServerClient? _client;
  final _events = StreamController<MqttEvent>.broadcast();
  Stream<MqttEvent> get events => _events.stream;

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  /// Connect using the broker values from Settings (drawer),
  /// which default to the placeholders in lib/config.dart.
  Future<bool> connect({
    required String brokerUrl,
    required String username,
    required String password,
  }) async {
    disconnect();
    final uri = Uri.parse(brokerUrl);
    final useWebSocket = uri.scheme == 'ws' || uri.scheme == 'wss';
    final secure = uri.scheme == 'wss' || uri.scheme == 'mqtts';
    final port = uri.hasPort ? uri.port : (useWebSocket ? 8884 : 8883);

    final client = MqttServerClient.withPort(
      uri.host,
      'campusiq-mobile-${DateTime.now().millisecondsSinceEpoch}',
      port,
    )
      ..useWebSocket = useWebSocket
      ..secure = secure
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..logging(on: false);
    if (useWebSocket && uri.path.isNotEmpty) {
      client.websocketProtocols = ['mqtt'];
    }
    client.connectionMessage = MqttConnectMessage()
        .authenticateAs(username, password)
        .withClientIdentifier(client.clientIdentifier)
        .startClean();

    _client = client;
    try {
      await client.connect();
    } catch (_) {
      return false;
    }
    if (!isConnected) return false;

    for (final deviceId in AppConfig.prototypeRooms.keys) {
      client.subscribe('college/$deviceId/telemetry', MqttQos.atMostOnce);
      client.subscribe('college/$deviceId/status', MqttQos.atLeastOnce);
      client.subscribe('college/$deviceId/availability', MqttQos.atLeastOnce);
      client.subscribe('college/$deviceId/ack', MqttQos.atLeastOnce);
    }
    client.updates?.listen(_onMessages);
    return true;
  }

  void _onMessages(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final message in messages) {
      final parts = message.topic.split('/');
      if (parts.length != 3 || parts[0] != 'college') continue;
      final publish = message.payload as MqttPublishMessage;
      final text =
          MqttPublishPayload.bytesToStringAsString(publish.payload.message);
      Map<String, dynamic> payload;
      try {
        final decoded = jsonDecode(text);
        payload = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : {'value': text};
      } catch (_) {
        payload = {'value': text.trim()};
      }
      _events.add(MqttEvent(
        deviceId: parts[1],
        kind: parts[2],
        payload: payload,
      ));
    }
  }

  /// Publish a command; returns false when not connected.
  bool publishCommand(String deviceId, Map<String, dynamic> command) {
    if (!isConnected) return false;
    final builder = MqttClientPayloadBuilder()..addString(jsonEncode(command));
    _client!.publishMessage(
      'college/$deviceId/commands',
      MqttQos.atLeastOnce,
      builder.payload!,
    );
    return true;
  }

  void disconnect() {
    _client?.disconnect();
    _client = null;
  }

  void dispose() {
    disconnect();
    _events.close();
  }
}
