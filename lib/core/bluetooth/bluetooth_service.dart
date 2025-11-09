import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class BluetoothService {
  final FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;

  StreamSubscription<BluetoothDiscoveryResult>? _discoveryStreamSubscription;
  final List<BluetoothDevice> devicesList = [];

  BluetoothDevice? connectedDevice;
  BluetoothConnection? connection;

  Future<bool> isEnabled() async {
    return await _bluetooth.isEnabled ?? false;
  }

  Future<void> startDiscovery(void Function(BluetoothDevice) onDeviceFound) async {
    devicesList.clear();
    print('BluetoothService: Iniciando descoberta de dispositivos...');
    final completer = Completer<void>();
    _discoveryStreamSubscription = _bluetooth.startDiscovery().listen((r) {
      final device = r.device;
      print('BluetoothService: Dispositivo encontrado: ${device.name} - ${device.address}');
      if (!devicesList.any((d) => d.address == device.address)) {
        devicesList.add(device);
        onDeviceFound(device);
      }
    }, onDone: () {
      print('BluetoothService: Descoberta finalizada.');
      completer.complete();
    }, onError: (error) {
      print('BluetoothService: Erro na descoberta: $error');
      completer.completeError(error);
    });
    return completer.future;
  }

  void cancelDiscovery() {
    _discoveryStreamSubscription?.cancel();
    _discoveryStreamSubscription = null;
  }

  Future<bool> connect(BluetoothDevice device) async {
    const int maxRetries = 3;
    int attempt = 0;
    while (attempt < maxRetries) {
      try {
        // Verifica se o dispositivo está pareado
        bool bonded = device.isBonded;
        if (!bonded) {
          print('Dispositivo não pareado, solicitando pareamento...');
          bool? bondedResult = await FlutterBluetoothSerial.instance.bondDeviceAtAddress(device.address);
          if (bondedResult != true) {
            print('Falha no pareamento com o dispositivo');
            return false;
          }
          print('Dispositivo pareado com sucesso');
        }
        print('Tentando conectar, tentativa ${attempt + 1}');
        connection = await BluetoothConnection.toAddress(device.address);
        connectedDevice = device;
        print('Conexão estabelecida');
        return true;
      } catch (e) {
        print('Erro ao conectar na tentativa ${attempt + 1}: $e');
        attempt++;
        if (attempt < maxRetries) {
          print('Tentando reconectar após delay...');
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    }
    print('Falha ao conectar após $maxRetries tentativas');
    return false;
  }

  void disconnect() {
    connection?.dispose();
    connection = null;
    connectedDevice = null;
  }

  Stream<String>? get inputStream {
    return connection?.input?.map((data) => String.fromCharCodes(data));
  }

  Future<void> sendMessage(String message) async {
    if (connection != null && connection!.isConnected) {
      connection!.output.add(Uint8List.fromList(message.codeUnits));
      await connection!.output.allSent;
    }
  }
}