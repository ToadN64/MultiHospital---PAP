import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CargosCriar extends StatefulWidget {
  @override
  _CargosCriarState createState() => _CargosCriarState();
}

class _CargosCriarState extends State<CargosCriar> {
  final cargoController = TextEditingController();

  Future<void> _saveCargo() async {
    String cargo = cargoController.text.trim();

    if (cargo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Por favor, insira uma Especialidade.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('Cargo').doc(cargo).set({
        'Consultas': [],
        'IsActive': 1, 
        'Nome': cargo,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Especialidade criado com sucesso!')),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Erro ao criar especialidade: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível criar a Especialidade.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Criar Especialidade'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
                width: MediaQuery.of(context).size.width, // Faz o widget ocupar toda a largura da tela
                padding: EdgeInsets.symmetric(horizontal: 0),
              child: MeuTextField(
                controller: cargoController,
                pedido: 'Nome da Especialidade',
                Textesconde: false,
                focusNode: FocusNode(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveCargo,
              child: Text('Criar Especialidade'),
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
