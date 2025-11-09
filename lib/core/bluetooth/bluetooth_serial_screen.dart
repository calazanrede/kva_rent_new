import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

import 'bluetooth_service.dart';

class BluetoothSerialScreen extends StatefulWidget {
  const BluetoothSerialScreen({Key? key}) : super(key: key);

  @override
  State<BluetoothSerialScreen> createState() => _BluetoothSerialScreenState();
}

class _BluetoothSerialScreenState extends State<BluetoothSerialScreen> {
  final BluetoothService _bluetoothService = BluetoothService();

  List<BluetoothDevice> _devicesList = [];
  BluetoothDevice? _connectedDevice;
  StreamSubscription<String>? _inputSubscription;
  List<String> _messages = [];
  final TextEditingController _messageController = TextEditingController();

  bool _isDiscovering = false;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _startDiscovery();
  }

  @override
  void dispose() {
    _inputSubscription?.cancel();
    _bluetoothService.disconnect();
    super.dispose();
  }

  void _startDiscovery() async {
    setState(() {
      _isDiscovering = true;
      _devicesList.clear();
    });
    try {
      await _bluetoothService.startDiscovery((device) {
        setState(() {
          _devicesList = List.from(_bluetoothService.devicesList);
        });
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro na descoberta: $e')),
      );
    } finally {
      setState(() {
        _isDiscovering = false;
      });
    }
  }

  void _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _isConnecting = true;
    });
    bool connected = await _bluetoothService.connect(device);
    if (connected) {
      setState(() {
        _connectedDevice = device;
        _messages.clear();
      });
      _inputSubscription = _bluetoothService.inputStream?.listen((data) {
        setState(() {
          _messages.add(data);
        });
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao conectar ao dispositivo')),
      );
    }
    setState(() {
      _isConnecting = false;
    });
  }

  void _disconnect() {
    _inputSubscription?.cancel();
    _bluetoothService.disconnect();
    setState(() {
      _connectedDevice = null;
      _messages.clear();
    });
  }

  void _sendMessage() async {
    String message = _messageController.text.trim();
    if (message.isNotEmpty && _connectedDevice != null) {
      await _bluetoothService.sendMessage(message);
      setState(() {
        _messages.add('Você: $message');
        _messageController.clear();
      });
    }
  }

  Widget _buildDeviceList() {
    if (_isDiscovering) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_devicesList.isEmpty) {
      return const Center(child: Text('Nenhum dispositivo encontrado'));
    }
    return ListView.builder(
      itemCount: _devicesList.length,
      itemBuilder: (context, index) {
        final device = _devicesList[index];
        bool isConnected = _connectedDevice?.address == device.address;
        return ListTile(
          title: Text(device.name ?? 'Desconhecido'),
          subtitle: Text(device.address),
          trailing: isConnected
              ? ElevatedButton(
                  onPressed: _disconnect,
                  child: const Text('Desconectar'),
                )
              : ElevatedButton(
                  onPressed: _isConnecting ? null : () => _connectToDevice(device),
                  child: const Text('Conectar'),
                ),
        );
      },
    );
  }

  Widget _buildMessageArea() {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        color: Colors.black12,
        child: ListView.builder(
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            return Text(_messages[index]);
          },
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _messageController,
            decoration: const InputDecoration(
              labelText: 'Mensagem',
            ),
            enabled: _connectedDevice != null,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.send),
          onPressed: _connectedDevice != null ? _sendMessage : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comunicação Serial Bluetooth'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isDiscovering ? null : _startDiscovery,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 200,
            child: _buildDeviceList(),
          ),
          if (_connectedDevice != null) ...[
            const Divider(),
            _buildMessageArea(),
            _buildInputArea(),
          ],
        ],
      ),
    );
  }
}