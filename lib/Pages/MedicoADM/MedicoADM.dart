import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';

import 'MedicoCriar.dart';
import 'MedicoEditarADM.dart';

class MedicoADM extends StatefulWidget {
  @override
  _MedicoADMState createState() => _MedicoADMState();
}

class _MedicoADMState extends State<MedicoADM> {
  String searchQuery = '';

  void _toggleMedicoStatus(String email, bool isActive) async {
    try {
      if (isActive) {
        await FirebaseFirestore.instance
            .collection('Medico')
            .doc(email)
            .update({'IsActive': "0"});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profissinal de Saúde $email desativado com sucesso!')),
        );
      } else {
        await FirebaseFirestore.instance
            .collection('Medico')
            .doc(email)
            .update({'IsActive': "1"});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profissinal de Saúde $email ativado com sucesso!')),
        );
      }
    } catch (e) {
      debugPrint('Erro ao atualizar Profissional de Saúde: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível atualizar o estado do Profissional de Saúde.')),
      );
    }
  }

  void _editMedico(String email) async {
    bool isConfirmed = await SecurityUtils.confirmAdminPassword(context);

    if (!mounted) return;
    if (isConfirmed) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MedicoEditarADM(email: email)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Autenticação de administrador cancelada ou inválida.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Gerenciar Profissinal de Saúde'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Pesquisar Profissinal de Saúde por email...',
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
              stream:
                  FirebaseFirestore.instance.collection('Medico').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('Nenhum Profissinal de Saúde encontrado.'));
                }

                final medicos = snapshot.data!.docs.where((doc) {
                  final email = (doc.data() as Map<String, dynamic>)['Email']
                          ?.toString()
                          .toLowerCase() ??
                      '';
                  return email.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: medicos.length,
                  itemBuilder: (context, index) {
                    final medico = medicos[index];
                    final data = medico.data() as Map<String, dynamic>;
                    final email = data['Email'] ?? '';
                    final isActive = data['IsActive'] == "1";

                    return ListTile(
                      title: Text(email),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editMedico(email),
                          ),
                          IconButton(
                            icon: Icon(
                              isActive ? Icons.delete : Icons.check,
                              color: isActive ? Colors.red : Colors.green,
                            ),
                            onPressed: () => _toggleMedicoStatus(email, isActive),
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
            MaterialPageRoute(builder: (context) => MedicoCriar()),
          );
        },
        child: Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
