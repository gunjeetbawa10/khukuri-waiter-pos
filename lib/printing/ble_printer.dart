import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BlePrinterInfo {
  const BlePrinterInfo({required this.id, required this.name});

  final String id;
  final String name;
}

/// A Bluetooth LE receipt printer (for example the NETUM NT-H861, which
/// shows up as "Printer001"). iPhones and iPads can only reach printers this
/// way. The choice is kept on this device, because iOS gives every printer a
/// different id on each iPad.
class BlePrinter {
  static final _ble = FlutterReactiveBle();

  static final _printerService = Uuid.parse('18f0');
  static final _printerWrite = Uuid.parse('2af1');
  static final _isscService = Uuid.parse(
    '49535343-fe7d-4ae5-8fa9-9fafd205e455',
  );
  static final _isscWrite = Uuid.parse('49535343-8841-43f4-a8d4-ecbe34729bb3');
  static final _altService = Uuid.parse('e7810a71-73ae-499d-8c15-faa9aef0c3f2');

  static const _idKey = 'ble_printer_id';
  static const _nameKey = 'ble_printer_name';

  static Future<BlePrinterInfo?> saved() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_idKey);
    if (id == null || id.isEmpty) return null;
    return BlePrinterInfo(id: id, name: prefs.getString(_nameKey) ?? 'Printer');
  }

  static Future<void> save(BlePrinterInfo printer) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_idKey, printer.id);
    await prefs.setString(_nameKey, printer.name);
    if (_linkedId != printer.id) await _drop();
  }

  static Future<void> forget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_idKey);
    await prefs.remove(_nameKey);
    await _drop();
  }

  /// Reconnects to the saved printer in the background when the app opens,
  /// so the first bill prints straight away.
  static Future<void> warmUp() async {
    try {
      final printer = await saved();
      if (printer == null) return;
      await _serial(() => _ready(printer));
    } catch (_) {
      // The next print tries again.
    }
  }

  /// Receipt printers nearby, as they are found.
  static Stream<BlePrinterInfo> scan() {
    return _ble
        .scanForDevices(
          withServices: [_printerService, _isscService, _altService],
          requireLocationServicesEnabled: false,
        )
        .map(
          (device) => BlePrinterInfo(
            id: device.id,
            name: device.name.isEmpty ? 'Receipt printer' : device.name,
          ),
        );
  }

  static StreamSubscription<ConnectionStateUpdate>? _link;
  static String? _linkedId;
  static Characteristic? _target;
  static Future<void> _queue = Future.value();

  /// One print or connection attempt at a time.
  static Future<T> _serial<T>(Future<T> Function() work) {
    final result = _queue.then((_) => work());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Future<void> _drop() async {
    _target = null;
    _linkedId = null;
    final link = _link;
    _link = null;
    await link?.cancel();
  }

  /// Stays connected between receipts. After the app restarts, iOS only
  /// knows the printer again once it has seen it advertise, so it scans first.
  static Future<Characteristic> _ready(BlePrinterInfo printer) async {
    final current = _target;
    if (_linkedId == printer.id && current != null) return current;
    await _drop();
    final connected = Completer<void>();
    _linkedId = printer.id;
    _link = _ble
        .connectToAdvertisingDevice(
          id: printer.id,
          withServices: [_printerService, _isscService, _altService],
          prescanDuration: const Duration(seconds: 4),
          connectionTimeout: const Duration(seconds: 10),
        )
        .listen(
          (update) {
            if (update.connectionState == DeviceConnectionState.connected) {
              if (!connected.isCompleted) connected.complete();
            } else if (update.connectionState ==
                DeviceConnectionState.disconnected) {
              _target = null;
              if (!connected.isCompleted) {
                connected.completeError(StateError('Printer disconnected.'));
              }
            }
          },
          onError: (Object error) {
            _target = null;
            if (!connected.isCompleted) connected.completeError(error);
          },
        );
    await connected.future.timeout(const Duration(seconds: 16));
    await _ble.discoverAllServices(printer.id);
    final services = await _ble.getDiscoveredServices(printer.id);
    final target = _pickWritable(services);
    if (target == null) {
      throw StateError('This Bluetooth device does not accept receipts.');
    }
    _target = target;
    return target;
  }

  static Future<void> _write(
    Characteristic target,
    List<int> bytes,
    void Function() accepted,
  ) async {
    // These printers take write-without-response. A write-with-response often
    // reports an error after the bytes are already on the paper.
    final withResponse =
        !target.isWritableWithoutResponse && target.isWritableWithResponse;
    const chunk = 100;
    for (var start = 0; start < bytes.length; start += chunk) {
      final end = start + chunk < bytes.length ? start + chunk : bytes.length;
      final slice = bytes.sublist(start, end);
      if (withResponse) {
        await target.write(slice, withResponse: true);
      } else {
        await target.write(slice, withResponse: false);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      accepted();
    }
  }

  /// Sends a receipt once. Reconnects only when nothing was accepted: the
  /// printer often drops Bluetooth after it has already printed, and sending
  /// the job again produces a second copy.
  static Future<void> printBytes(BlePrinterInfo printer, List<int> bytes) {
    return _serial(() async {
      var accepted = false;
      Future<void> send() async =>
          _write(await _ready(printer), bytes, () => accepted = true);
      try {
        await send();
      } catch (_) {
        if (accepted) return;
        await _drop();
        await send();
      }
    });
  }

  static Characteristic? _pickWritable(List<Service> services) {
    Characteristic? find(Uuid service, Uuid characteristic) {
      for (final candidate in services) {
        if (candidate.id != service) continue;
        for (final item in candidate.characteristics) {
          if (item.id == characteristic) return item;
        }
      }
      return null;
    }

    final preferred =
        find(_printerService, _printerWrite) ?? find(_isscService, _isscWrite);
    if (preferred != null) return preferred;
    for (final service in services) {
      for (final item in service.characteristics) {
        if (item.isWritableWithResponse || item.isWritableWithoutResponse) {
          return item;
        }
      }
    }
    return null;
  }
}
