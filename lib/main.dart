// Adiciona import para permission_handler
import 'package:permission_handler/permission_handler.dart';
import 'package:kva_rent/core/models/user_model.dart';
import 'package:flutter/material.dart';
import 'core/bluetooth/bluetooth_serial_screen.dart';
import 'core/database/database_helper.dart';
import 'core/models/consumption_model.dart';
import 'core/bluetooth/bluetooth_service.dart';
import 'dart:async';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

void main() {
  runApp(const KvaRentApp());
}

class KvaRentApp extends StatelessWidget {
  const KvaRentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Leitor RFID & Energia',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const ConsumptionPage(),
    );
  }
}

class ConsumptionPage extends StatefulWidget {
  const ConsumptionPage({super.key});

  @override
  State<ConsumptionPage> createState() => _ConsumptionPageState();
// Adiciona métodos para iniciar e parar o servidor Bluetooth
  // Removidos métodos _startBluetoothServer e _stopBluetoothServer pois não são suportados
}

class _ConsumptionPageState extends State<ConsumptionPage> {
  final _dbHelper = DatabaseHelper();
  final _userNameController = TextEditingController();
  final _energyController = TextEditingController();

  final BluetoothService _bluetoothService = BluetoothService();

  // Métodos para iniciar e parar servidor Bluetooth removidos pois não são suportados
  StreamSubscription<String>? _btSubscription;

  String? _currentUser;
  double _currentTotal = 0.0;
  String _connectionStatus = 'Desconectado';

  final List<User> _users = [
    User(name: 'Usuario 1', rfid: '123456789'),
    User(name: 'Usuario 2', rfid: '987654321'),
  ];

  @override
  void initState() {
    super.initState();
    _initBluetooth();
  }

  Future<void> _initBluetooth() async {
    bool enabled = await _bluetoothService.isEnabled();
    if (!enabled) {
      setState(() {
        _connectionStatus = 'Bluetooth desligado';
      });
    }
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _energyController.dispose();
    _btSubscription?.cancel();
    _bluetoothService.disconnect();
    super.dispose();
  }

  Future<void> _addConsumption() async {
    final userName = _userNameController.text.trim();
    final energyText = _energyController.text.trim();
    if (userName.isEmpty || energyText.isEmpty) return;

    final energy = double.tryParse(energyText);
    if (energy == null) return;

    if (_currentUser != null && _currentUser != userName) {
      // Salvar histórico do usuário anterior
      await _dbHelper.insertConsumption(ConsumptionModel(
        userName: _currentUser!,
        consumedEnergy: _currentTotal,
        timestamp: DateTime.now(),
      ));
      _currentTotal = 0.0;
    }

    _currentUser = userName;
    _currentTotal += energy;

    setState(() {
      _energyController.clear();
    });
  }

  void _navigateToReport(BuildContext context, String reportType) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportPage(reportType: reportType),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leitor RFID & Energia'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue),
              child: Text('Relatórios',
                  style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
            ListTile(
              title: const Text('Por Usuário'),
              onTap: () {
                Navigator.pop(context);
                _navigateToReport(context, 'usuario');
              },
            ),
            ListTile(
              title: const Text('Por Dia'),
              onTap: () {
                Navigator.pop(context);
                _navigateToReport(context, 'dia');
              },
            ),
            ListTile(
              title: const Text('Por Faixa de Horário'),
              onTap: () {
                Navigator.pop(context);
                _navigateToReport(context, 'faixa');
              },
            ),
            ListTile(
              title: const Text('Comunicação Serial Bluetooth'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BluetoothSerialScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Status da conexão: $_connectionStatus'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _scanAndConnect,
              child: const Text('Conectar Bluetooth'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _userNameController,
              decoration: const InputDecoration(
                labelText: 'Nome do Usuário',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _readCard,
              child: const Text('Ler cartão'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _energyController,
              decoration: const InputDecoration(
                labelText: 'Energia Consumida (kWh)',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _addConsumption,
              child: const Text('Adicionar Consumo'),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 32),
            if (_currentUser != null)
              Text(
                'Usuário: $_currentUser\nConsumo Total: ${_currentTotal.toStringAsFixed(2)} kWh',
                style: const TextStyle(fontSize: 20),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    bool allGranted =
        statuses.values.every((status) => status.isGranted);
    return allGranted;
  }

  Future<void> _scanAndConnect() async {
    print('Iniciando _scanAndConnect');
    bool granted = await _requestPermissions();
    if (!granted) {
      setState(() {
        _connectionStatus = 'Permissões Bluetooth negadas';
      });
      print('Permissões Bluetooth negadas');
      return;
    }

    // Solicita ligar o Bluetooth se estiver desligado
    bool isEnabled = await _bluetoothService.isEnabled();
    if (!isEnabled) {
      print('Bluetooth desligado, solicitando ativação...');
      bool? turnedOn = await FlutterBluetoothSerial.instance.requestEnable();
      if (turnedOn != true) {
        setState(() {
          _connectionStatus = 'Bluetooth não ativado';
        });
        print('Usuário não ativou o Bluetooth');
        return;
      }
      print('Bluetooth ativado pelo usuário');
    }

    setState(() {
      _connectionStatus = 'Escaneando dispositivos...';
    });
    print('Permissões concedidas, iniciando descoberta');

    List<BluetoothDevice> devices = [];
    await _bluetoothService.startDiscovery((device) {
      print(
          'Dispositivo adicionado na lista: ${device.name} - ${device.address}');
      devices.add(device);
    });

    // Aguarda o término da descoberta
    await Future.delayed(const Duration(seconds: 5));
    print('Descoberta finalizada, dispositivos encontrados: ${devices.length}');

    if (devices.isEmpty) {
      setState(() {
        _connectionStatus = 'Nenhum dispositivo encontrado';
      });
      print('Nenhum dispositivo encontrado');
      return;
    }

    // Exibe diálogo para o usuário escolher o dispositivo
    BluetoothDevice? selectedDevice = await showDialog<BluetoothDevice>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Selecione um dispositivo Bluetooth'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: devices.length,
              itemBuilder: (context, index) {
                final device = devices[index];
                final deviceName = device.name ?? 'Dispositivo sem nome';
                return ListTile(
                  title: Text(deviceName),
                  subtitle: Text(device.address),
                  onTap: () {
                    Navigator.of(context).pop(device);
                  },
                );
              },
            ),
          ),
        );
      },
    );

    if (selectedDevice == null) {
      setState(() {
        _connectionStatus = 'Nenhum dispositivo selecionado';
      });
      print('Nenhum dispositivo selecionado');
      return;
    }

    // Conecta ao dispositivo selecionado
    bool connected = await _bluetoothService.connect(selectedDevice);
    if (connected) {
      setState(() {
        _connectionStatus =
            'Conectado a ${selectedDevice.name ?? selectedDevice.address}';
        _userNameController.text = selectedDevice.name ?? '';
      });
      print('Conectado a ${selectedDevice.name ?? selectedDevice.address}');

      _btSubscription = _bluetoothService.inputStream?.listen((data) {
        _processBluetoothData(data);
      });
    } else {
      setState(() {
        _connectionStatus = 'Falha na conexão';
      });
      print('Falha na conexão');
    }

    // _bluetoothService.cancelDiscovery(); // Removido para evitar cancelamento prematuro da descoberta
  }

  void _readCard() {
    // Solicita a leitura do cartão via Bluetooth
    _bluetoothService.sendMessage("READ_RFID");
  }

  void _processBluetoothData(String data) {
    // Tenta converter o dado para número, se falhar, considera como RFID
    final energy = double.tryParse(data);
    if (energy != null) {
      setState(() {
        _energyController.text = data;
      });
    } else {
      // É um RFID, verifica se corresponde a algum usuário
      final user = _users.firstWhere((user) => user.rfid == data,
          orElse: () => User(name: "Desconhecido", rfid: ""));
      if (user.name != "Desconhecido") {
        setState(() {
          _userNameController.text = user.name;
        });
      }
    }
  }
}

class ReportPage extends StatelessWidget {
  final String reportType;

  const ReportPage({super.key, required this.reportType});

  @override
  Widget build(BuildContext context) {
    String title;
    switch (reportType) {
      case 'usuario':
        title = 'Relatório por Usuário';
        break;
      case 'dia':
        title = 'Relatório por Dia';
        break;
      case 'faixa':
        title = 'Relatório por Faixa de Horário';
        break;
      default:
        title = 'Relatório';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Text('Aqui será exibido o relatório: $title'),
      ),
    );
  }
}
