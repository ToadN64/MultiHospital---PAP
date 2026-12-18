import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class MedicoApagar extends StatefulWidget {
  @override
  _MedicoApagarState createState() => _MedicoApagarState();
}

class _MedicoApagarState extends State<MedicoApagar> {
  String searchQuery = '';

  void _deleteMedico(String email) async {
    try {
      // Apagar o médico da coleção 'Medico'
      await FirebaseFirestore.instance.collection('Medico').doc(email).delete();

      // Adicionar mais ações se necessário, por exemplo, apagar a conta de autenticação, etc.

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Médico $email apagado com sucesso!')),
      );
    } catch (e) {
      debugPrint('Erro ao apagar médico: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível apagar o médico.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Apagar Médico'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Pesquisar médico por email...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase().trim();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('Medico').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('Nenhum médico encontrado.'));
                }

                final medicos = snapshot.data!.docs.where((doc) {
                  final email = (doc.data() as Map<String, dynamic>)['Email']?.toString().toLowerCase() ?? '';
                  return email.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: medicos.length,
                  itemBuilder: (context, index) {
                    final medico = medicos[index];
                    final email = (medico.data() as Map<String, dynamic>)['Email'] ?? '';

                    return ListTile(
                      title: Text(email),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('Apagar Médico'),
                              content: Text('Você tem certeza que deseja apagar o médico $email?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _deleteMedico(email);
                                  },
                                  child: Text('Apagar'),
                                ),
                              ],
                            ),
                          );
                        },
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


