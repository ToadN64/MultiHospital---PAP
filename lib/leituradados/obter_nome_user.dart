import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TerNomeUser extends StatelessWidget {
  final String documentId;
  TerNomeUser({required this.documentId});
  @override
  Widget build(BuildContext context) {
    //Ter a Tabela
    CollectionReference users =
        FirebaseFirestore.instance.collection("Paciente");

    return FutureBuilder<DocumentSnapshot>(
      future:
          users.doc(documentId).get(), 
      builder: ((context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
            Map<String, dynamic> data =
            snapshot.data!.data() as Map<String, dynamic>;
          return Text("Olá ${data['Primeiro Nome']}");
        } else{
          return Text(
              'Erro: ${snapshot.error}'); // Mostra mensagem de erro 
        } 
      }),
    );
  }
}
