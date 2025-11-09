import 'package:flutter/material.dart';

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
