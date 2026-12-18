import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:flutter/material.dart';

class ConsultaCriar extends StatefulWidget {
  @override
  _ConsultaCriarState createState() => _ConsultaCriarState();
}

class _ConsultaCriarState extends State<ConsultaCriar> {
  final consultaController = TextEditingController();
  String selectedCargo = '';
  List<Map<String, dynamic>> cargos = [];

  @override
  void initState() {
    super.initState();
    _fetchCargos();
  }

  Future<void> _fetchCargos() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('Cargo').get();
      setState(() {
        cargos = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {'id': doc.id, 'nome': data['Nome'], 'isActive': data['IsActive']};
        }).where((cargo) => cargo['isActive'] == 1).toList();
      });
    } catch (e) {
      debugPrint('Error fetching cargos: $e');
    }
  }

  Future<void> _saveConsulta() async {
    if (consultaController.text.isEmpty || selectedCargo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Por favor, preencha todos os campos.')),
      );
      return;
    }

    try {
      String consultaId = consultaController.text.trim();

      DocumentReference consultaDocRef = FirebaseFirestore.instance
          .collection('Consultas_Cargos')
          .doc(consultaId);

      await consultaDocRef.set({
        'ConsultaNome': consultaId,
        'Cargo': selectedCargo,
        'IsActive': 1, 
      });

      DocumentReference cargoDocRef = FirebaseFirestore.instance
          .collection('Cargo')
          .doc(selectedCargo);

      await cargoDocRef.update({
        'Consultas': FieldValue.arrayUnion([consultaId])
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Consulta criada com sucesso!')),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error saving consulta: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível criar a consulta.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Criar Consulta'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
                width: MediaQuery.of(context).size.width, 
                padding: EdgeInsets.symmetric(horizontal: 0),
              child: MeuTextField(
                controller: consultaController,
                pedido: 'Nome da Consulta',
                Textesconde: false,
                focusNode: FocusNode(),
              ),
            ),
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25.0),
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Especialidade',
                  border: OutlineInputBorder(),
                ),
                items: cargos.map((cargo) {
                  return DropdownMenuItem<String>(
                    value: cargo['id'],
                    child: Text(cargo['nome']),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedCargo = value!;
                  });
                },
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveConsulta,
              child: Text('Criar Consulta'),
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
