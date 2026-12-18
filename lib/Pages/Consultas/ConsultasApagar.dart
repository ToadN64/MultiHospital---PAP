import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ConsultaApagar extends StatefulWidget {
  @override
  _ConsultaApagarState createState() => _ConsultaApagarState();
}

class _ConsultaApagarState extends State<ConsultaApagar> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _deleteConsulta(String consultaId) async {
    try {
      // Atualiza o campo 'Consultas' no documento do cargo
      QuerySnapshot cargosSnapshot = await FirebaseFirestore.instance
          .collection('Cargo')
          .where('Consultas', arrayContains: consultaId)
          .get();

      for (var doc in cargosSnapshot.docs) {
        await doc.reference.update({
          'Consultas': FieldValue.arrayRemove([consultaId])
        });
      }

      // Deleta a consulta da coleção Consultas_Cargos
      await FirebaseFirestore.instance.collection('Consultas_Cargos').doc(consultaId).delete();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Consulta apagada com sucesso!')),
      );
      setState(() {});
    } catch (e) {
      debugPrint('Erro ao apagar consulta: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível apagar a consulta.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Apagar Consulta'),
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

                    return ListTile(
                      title: Text(nomeConsulta),
                      subtitle: Text(consultaId),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteConsulta(consultaId),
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


