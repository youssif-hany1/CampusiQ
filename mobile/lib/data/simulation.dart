import 'dart:math';

import '../models/models.dart';

/// One simulation tick (every 2 s in demo mode, and for the
/// 44 simulated rooms in live mode). Small realistic drifts:
/// temperature wanders, occupancy changes occasionally, power
/// follows occupancy + device state. Live (real) rooms are
/// never touched by the simulator.
class Simulation {
  Simulation([int seed = 42]) : _rand = Random(seed);
  final Random _rand;

  double _drift(double v, double amount) =>
      v + (_rand.nextDouble() - 0.5) * 2 * amount;

  List<Room> tickRooms(List<Room> rooms, List<Device> devices) {
    final now = DateTime.now();
    return [
      for (final room in rooms)
        if (room.isOffline || room.isLive)
          room
        else
          _tickRoom(room, devices, now),
    ];
  }

  Room _tickRoom(Room room, List<Device> devices, DateTime now) {
    var occupancy = room.occupancy;
    // Occasionally people arrive/leave (about 1 tick in 25 per room).
    if (_rand.nextDouble() < 0.04) {
      occupancy = (occupancy + _rand.nextInt(7) - 3)
          .clamp(0, room.capacity);
    }
    final occupied = occupancy > 0;
    final temp = room.temperature == null
        ? null
        : (_drift(room.temperature!, 0.06) * 10).round() / 10;
    final roomDevices = devices.where((d) => d.roomId == room.id);
    final deviceLoad = roomDevices.fold<int>(
      0,
      (sum, d) =>
          sum +
          (!d.on
              ? 0
              : d.isLight
                  ? (d.brightness * 1.8).round()
                  : 900),
    );
    final base = occupied ? 250 + occupancy * 12 : 40;
    return room.copyWith(
      occupancy: occupancy,
      temperature: temp?.clamp(19.5, 27.0),
      humidity: room.humidity == null
          ? null
          : (room.humidity! + _rand.nextInt(3) - 1).clamp(30, 65),
      motion: occupied && _rand.nextDouble() > 0.15,
      powerW: max(20, base + deviceLoad + _rand.nextInt(41) - 20),
      status: occupied ? RoomStatus.occupied : RoomStatus.available,
      lastSeen: now,
    );
  }

  /// Live demand (kW) derived from room power, eased toward the
  /// design value so the Home card stays believable.
  double tickDemand(double currentKw, List<Room> rooms) {
    final roomKw =
        rooms.fold<int>(0, (s, r) => s + r.powerW) / 1000.0;
    // Scale simulated room load to building demand around 42.8 kW.
    final target = 42.8 + (roomKw - 34.0) * 0.35;
    final next = currentKw + (target - currentKw) * 0.25;
    return (next * 10).round() / 10;
  }
}
