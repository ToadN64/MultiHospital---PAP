import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ConsultaEditarADM extends StatefulWidget {
  final String consultaId;
  final Map<String, dynamic>? consultaData;

  ConsultaEditarADM({required this.consultaId, this.consultaData});

  @override
  _ConsultaEditarADMState createState() => _ConsultaEditarADMState();
}

class _ConsultaEditarADMState extends State<ConsultaEditarADM> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomeController;
  String? _selectedCargo;
  List<Map<String, dynamic>> _cargos = [];

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.consultaData?['ConsultaNome']);
    _selectedCargo = widget.consultaData?['Cargo'];
    _fetchCargos();
  }

  Future<void> _fetchCargos() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('Cargo').get();
      setState(() {
        _cargos = snapshot.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          return data != null && data['IsActive'] == 1;
        }).map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {'id': doc.id, 'nome': data['Nome']};
        }).toList();
      });
    } catch (e) {
      print('Error fetching cargos: $e');
    }
  }

  Future<void> _saveConsulta() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Busca os dados atuais da consulta
        DocumentSnapshot consultaSnapshot = await FirebaseFirestore.instance.collection('Consultas_Cargos').doc(widget.consultaId).get();
        final consultaData = consultaSnapshot.data() as Map<String, dynamic>?;
        final oldCargoId = consultaData != null ? consultaData['Cargo'] : null;

        // Atualiza a consulta com os novos dados
        await FirebaseFirestore.instance.collection('Consultas_Cargos').doc(widget.consultaId).update({
          'ConsultaNome': _nomeController.text.trim(),
          'Cargo': _selectedCargo,
        });

        // Remove a consulta do cargo antigo, se diferente do novo
        if (oldCargoId != null && oldCargoId != _selectedCargo) {
          await FirebaseFirestore.instance.collection('Cargo').doc(oldCargoId).update({
            'Consultas': FieldValue.arrayRemove([widget.consultaId]),
          });

          await FirebaseFirestore.instance.collection('Cargo').doc(_selectedCargo).update({
            'Consultas': FieldValue.arrayUnion([widget.consultaId]),
          });
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Consulta atualizada com sucesso!')),
        );

        Navigator.pop(context);
      } catch (e) {
        debugPrint('Error updating consulta: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar a consulta.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Consulta'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nomeController,
                decoration: InputDecoration(labelText: 'Nome da Consulta'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, insira o nome da consulta';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCargo,
                decoration: InputDecoration(labelText: 'Especialidade'),
                items: _cargos.map((cargo) {
                  return DropdownMenuItem<String>(
                    value: cargo['id'],
                    child: Text(cargo['nome']),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCargo = value!;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, selecione uma Especialidade';
                  }
                  return null;
                },
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saveConsulta,
                child: Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
