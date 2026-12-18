import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CargosEditarADM extends StatefulWidget {
  final String cargoId;

  CargosEditarADM({required this.cargoId});

  @override
  _CargosEditarADMState createState() => _CargosEditarADMState();
}

class _CargosEditarADMState extends State<CargosEditarADM> {
  final cargoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchCargoDetails();
  }

  Future<void> _fetchCargoDetails() async {
    try {
      DocumentSnapshot cargoSnapshot = await FirebaseFirestore.instance
          .collection('Cargo')
          .doc(widget.cargoId)
          .get();

      final data = cargoSnapshot.data() as Map<String, dynamic>?;

      if (cargoSnapshot.exists) {
        setState(() {
          cargoController.text = data?['Nome'] ?? '';

          if (data == null || !data.containsKey('IsActive')) {
            FirebaseFirestore.instance
                .collection('Cargo')
                .doc(widget.cargoId)
                .update({'IsActive': 1});
          }
        });
      }
    } catch (e) {
      print('Error fetching cargo details: $e');
    }
  }

  Future<void> _updateCargo() async {
    if (cargoController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Por favor, preencha o nome da Especialidade.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('Cargo')
          .doc(widget.cargoId)
          .update({
        'Nome': cargoController.text.trim(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Especialidade atualizada com sucesso!')),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error updating Especialidade: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível atualizar a Especialidade.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Especialidade'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: cargoController,
              decoration: InputDecoration(
                labelText: 'Nome do Especialidade',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _updateCargo,
              child: Text('Salvar Alterações'),
              style: ElevatedButton.styleFrom(
                minimumSize: Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
