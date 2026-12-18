import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'HospitalCriar.dart';
import 'HospitalEditarADM.dart';

class HospitalADM extends StatefulWidget {
  @override
  _HospitalADMState createState() => _HospitalADMState();
}

class _HospitalADMState extends State<HospitalADM> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _toggleHospitalStatus(String email, bool isActive) async {
    try {
      final docRef = FirebaseFirestore.instance.collection('Hospital').doc(email);
      if (isActive) {
        await docRef.update({'IsActive': '0'});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Estabelecimento de Saúde desativado com sucesso!')),
        );
      } else {
        await docRef.update({'IsActive': '1'});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Estabelecimento de Saúde ativado com sucesso!')),
        );
      }
      setState(() {});
    } catch (e) {
      debugPrint('Erro ao atualizar Estabelecimento de Saúde: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível atualizar o Estabelecimento de Saúde.')),
      );
    }
  }

  Future<void> _editHospital(String email) async {
    final isAdmin = await SecurityUtils.confirmAdminPassword(context);
    if (!mounted) return;
    if (isAdmin) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => HospitalEditarADM(email: email)),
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
        title: Text('Gerenciar Estabelecimentos de Saúde'),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Pesquisar Estabelecimento de Saúde',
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
              stream: FirebaseFirestore.instance.collection('Hospital').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final hospitals = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nome = data['Nome']?.toString().toLowerCase() ?? '';
                  return nome.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: hospitals.length,
                  itemBuilder: (context, index) {
                    final data = hospitals[index].data() as Map<String, dynamic>;
                    final email = data['Email'] ?? '';
                    final nome = data['Nome'] ?? '';
                    final isActive = data['IsActive'] == '1';

                    return ListTile(
                      title: Text(nome),
                      subtitle: Text(email),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editHospital(email),
                          ),
                          IconButton(
                            icon: Icon(
                              isActive ? Icons.delete : Icons.check,
                              color: isActive ? Colors.red : Colors.green,
                            ),
                            onPressed: () => _toggleHospitalStatus(email, isActive),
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
            MaterialPageRoute(builder: (context) => HospitalCriar()),
          );
        },
        child: Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
