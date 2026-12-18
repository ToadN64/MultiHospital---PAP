import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'ConsultasCriar.dart';
import 'ConsultasEditarADM.dart';

class ConsultaADM extends StatefulWidget {
  @override
  _ConsultaADMState createState() => _ConsultaADMState();
}

class _ConsultaADMState extends State<ConsultaADM> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _toggleConsultaStatus(String consultaId, bool isActive) async {
    try {
      // Atualiza o campo 'IsActive' para o estado oposto
      DocumentReference consultaRef = FirebaseFirestore.instance.collection('Consultas_Cargos').doc(consultaId);

      await consultaRef.update({'IsActive': isActive ? 0 : 1});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isActive ? 'Consulta desativada com sucesso!' : 'Consulta ativada com sucesso!')),
      );

      await _notifyMedicosAboutStatusChange(consultaId, !isActive);

      setState(() {});
    } catch (e) {
      debugPrint('Erro ao alterar estado da consulta: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível ${isActive ? 'desativar' : 'ativar'} a consulta.')),
      );
    }
  }

  Future<void> _editConsulta(String consultaId) async {
    try {
      DocumentReference consultaRef = FirebaseFirestore.instance.collection('Consultas_Cargos').doc(consultaId);

      DocumentSnapshot consultaSnapshot = await consultaRef.get();
      final data = consultaSnapshot.data() as Map<String, dynamic>?;

      if (data == null || !data.containsKey('IsActive')) {
        await consultaRef.update({'IsActive': 1});
      }

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ConsultaEditarADM(consultaId: consultaId, consultaData: data)),
      );
    } catch (e) {
      debugPrint('Erro ao carregar dados da consulta: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível carregar os dados da consulta.')),
      );
    }
  }

  Future<void> _notifyMedicosAboutStatusChange(String consultaId, bool isActive) async {
    try {
      DocumentSnapshot consultaSnapshot = await FirebaseFirestore.instance.collection('Consultas_Cargos').doc(consultaId).get();
      final consultaData = consultaSnapshot.data() as Map<String, dynamic>;
      final cargoId = consultaData['Cargo'];

      QuerySnapshot medicoSnapshot = await FirebaseFirestore.instance.collection('Medico').where('Cargos', arrayContains: cargoId).get();

      for (var medicoDoc in medicoSnapshot.docs) {
        String medicoEmail = medicoDoc.id;
        await FirebaseFirestore.instance.collection('notifications').add({
          'to': medicoEmail,
          'title': 'Consulta ${isActive ? 'Ativada' : 'Desativada'}',
          'body': 'A consulta "${consultaData['ConsultaNome']}" foi ${isActive ? 'ativada' : 'desativada'}.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'consultaId': consultaId,
            'isActive': isActive,
          },
        });
      }
    } catch (e) {
      print('Error sending notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Gerenciar Consultas'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Pesquisar Consulta',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('Consultas_Cargos').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final consultas = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nomeConsulta = data['ConsultaNome']?.toString().toLowerCase() ?? '';
                  return nomeConsulta.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: consultas.length,
                  itemBuilder: (context, index) {
                    final data = consultas[index].data() as Map<String, dynamic>;
                    final consultaId = consultas[index].id;
                    final nomeConsulta = data['ConsultaNome'] ?? '';
                    final cargoId = data['Cargo'];
                    final isActive = (data['IsActive'] ?? 1) == 1;

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('Cargo').doc(cargoId).get(),
                      builder: (context, cargoSnapshot) {
                        if (!cargoSnapshot.hasData) {
                          return ListTile(
                            title: Text(nomeConsulta),
                            subtitle: Text('Carregando Especialidade...'),
                          );
                        }

                        final cargoData = cargoSnapshot.data!.data() as Map<String, dynamic>;
                        final nomeCargo = cargoData['Nome'] ?? cargoId;

                        return ListTile(
                          title: Text(nomeConsulta),
                          subtitle: Text('Especialidade: $nomeCargo'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _editConsulta(consultaId),
                              ),
                              IconButton(
                                icon: Icon(
                                  isActive ? Icons.delete : Icons.check,
                                  color: isActive ? Colors.red : Colors.green,
                                ),
                                onPressed: () {
                                  if (!isActive) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text('Ativar Consulta'),
                                        content: Text('Você deseja ativar esta consulta?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(context).pop(),
                                            child: Text('Cancelar'),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                              _toggleConsultaStatus(consultaId, isActive);
                                            },
                                            child: Text('Ativar'),
                                          ),
                                        ],
                                      ),
                                    );
                                  } else {
                                    _toggleConsultaStatus(consultaId, isActive);
                                  }
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ConsultaCriar()),
          );
        },
        child: Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

