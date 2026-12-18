import 'package:cloud_functions/cloud_functions.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CargosApagar extends StatefulWidget {
  @override
  _CargosApagarState createState() => _CargosApagarState();
}

class _CargosApagarState extends State<CargosApagar> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _deleteCargo(String cargoId) async {
    try {
      final medicosSnapshot = await FirebaseFirestore.instance
          .collection('Medico')
          .where('Cargos', arrayContains: cargoId)
          .get();

      if (medicosSnapshot.docs.isNotEmpty) {
        final confirmed = await _showConfirmationDialog();
        if (!confirmed || !mounted) return;

        final pinConfirmed = await SecurityUtils.confirmAdminPassword(context);
        if (!pinConfirmed) return;

        for (var medicoDoc in medicosSnapshot.docs) {
          await medicoDoc.reference.update({
            'Cargos': FieldValue.arrayRemove([cargoId])
          });
          final token = medicoDoc['token'];
          if (token != null) {
            await _sendNotification(token, 'Cargo Removido', 'Um dos cargos aos quais você estava associado foi removido.');
          }
        }

        await FirebaseFirestore.instance.collection('Cargo').doc(cargoId).delete();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cargo apagado com sucesso!')),
        );
        setState(() {});
      }
    } catch (e) {
      debugPrint('Erro ao apagar cargo: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível apagar a especialidade.')),
        );
      }
    }
  }

  Future<void> _sendNotification(String token, String title, String body) async {
    final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('sendNotification');
    final results = await callable.call(<String, dynamic>{
      'token': token,
      'title': title,
      'body': body,
    });
    if (!results.data['success']) {
      print('Error sending notification: ${results.data['error']}');
    }
  }

  Future<bool> _showConfirmationDialog() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Confirmação'),
          content: Text('Existem médicos associados a esta Especialidade. Deseja continuar?'),
          actions: [
            TextButton(
              child: Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: Text('Sim'),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Apagar Cargo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Pesquisar Cargo',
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
                  final nome = doc.id.toLowerCase();
                  return nome.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: cargos.length,
                  itemBuilder: (context, index) {
                    final cargoId = cargos[index].id;
                    final nome = cargos[index].id;

                    return ListTile(
                      title: Text(nome),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteCargo(cargoId),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

