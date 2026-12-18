import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'CargosCriar.dart';
import 'CargosEditarADM.dart';

class CargosADM extends StatefulWidget {
  @override
  _CargosADMState createState() => _CargosADMState();
}

class _CargosADMState extends State<CargosADM> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _toggleCargoStatus(String cargoId, bool isActive) async {
    try {
      DocumentReference cargoRef = FirebaseFirestore.instance.collection('Cargo').doc(cargoId);

      await cargoRef.update({'IsActive': isActive ? 0 : 1});

      String action = isActive ? 'desativada' : 'ativada';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Especialidade $action com sucesso!')),
      );

      await _notifyMedicosAboutStatusChange(cargoId, !isActive);

      setState(() {});
    } catch (e) {
      debugPrint('Erro ao alterar estado da especialidade: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível ${isActive ? 'desativar' : 'ativar'} a Especialidade.')),
      );
    }
  }

  Future<void> _editCargo(String cargoId) async {
    DocumentReference cargoRef = FirebaseFirestore.instance.collection('Cargo').doc(cargoId);

    DocumentSnapshot cargoSnapshot = await cargoRef.get();
    final data = cargoSnapshot.data() as Map<String, dynamic>?;

    if (data == null || !data.containsKey('IsActive')) {
      await cargoRef.update({'IsActive': 1});
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CargosEditarADM(cargoId: cargoId)),
    );
  }

  Future<void> _notifyMedicosAboutStatusChange(String cargoId, bool isActive) async {
    try {
      QuerySnapshot medicoSnapshot = await FirebaseFirestore.instance
          .collection('Medico')
          .where('Cargos', arrayContains: cargoId)
          .get();

      for (var medicoDoc in medicoSnapshot.docs) {
        String medicoEmail = medicoDoc.id;
        await FirebaseFirestore.instance.collection('notifications').add({
          'to': medicoEmail,
          'title': 'Especialidade ${isActive ? 'Ativada' : 'Desativada'}',
          'body': 'A especialidade "${medicoDoc['Nome']}" foi ${isActive ? 'ativada' : 'desativada'}. Recomenda-se pedir outra especialidade.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'cargoId': cargoId,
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
        title: Text('Gerenciar Especialidades'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Pesquisar Especialidade',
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
              stream: FirebaseFirestore.instance.collection('Cargo').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final cargos = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nomeCargo = data['Nome']?.toString().toLowerCase() ?? '';
                  return nomeCargo.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: cargos.length,
                  itemBuilder: (context, index) {
                    final data = cargos[index].data() as Map<String, dynamic>;
                    final cargoId = cargos[index].id;
                    final nomeCargo = data['Nome'] ?? '';

                    final isActive = (data['IsActive'] ?? 1) == 1;

                    return ListTile(
                      title: Text(nomeCargo),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editCargo(cargoId),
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
                                    title: Text('Ativar Especialidade'),
                                    content: Text('Você deseja ativar esta Especialidade?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(),
                                        child: Text('Cancelar'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                          _toggleCargoStatus(cargoId, isActive);
                                        },
                                        child: Text('Ativar'),
                                      ),
                                    ],
                                  ),
                                );
                              } else {
                                _toggleCargoStatus(cargoId, isActive);
                              }
                            },
                          ),
                        ],
                      ),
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
            MaterialPageRoute(builder: (context) => CargosCriar()),
          );
        },
        child: Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
