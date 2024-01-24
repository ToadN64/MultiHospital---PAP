import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NomeEAvatar extends StatefulWidget {
  final String uid;

  NomeEAvatar({required this.uid});

  @override
  _NomeEAvatarState createState() => _NomeEAvatarState();
}

class _NomeEAvatarState extends State<NomeEAvatar> {
  late Future<DocumentSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _future =
        FirebaseFirestore.instance.collection('Paciente').doc(widget.uid).get();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: _future,
      builder:
          (BuildContext context, AsyncSnapshot<DocumentSnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError) {
            return Text("Erro: ${snapshot.error}");
          }

          Map<String, dynamic> data =
              snapshot.data!.data() as Map<String, dynamic>;
          return Scaffold(
            body: Column(
              children: <Widget>[
                TextFormField(
                  initialValue: 'Email: ${data['EmailPaci']}',
                  decoration: InputDecoration(
                    labelText: 'Email',
                  ),
                  readOnly: true,
                ),
                TextFormField(
                  initialValue: 'NIF: ${data['NIFP']}',
                  decoration: InputDecoration(
                    labelText: 'NIF',
                  ),
                  readOnly: true,
                ),
                TextFormField(
                  initialValue: 'Data de Nascimento: ${data['DataNasciP']}',
                  decoration: InputDecoration(
                    labelText: 'Data de Nascimento',
                  ),
                  readOnly: true,
                ),
              ],
            ),
          );
        } else if (snapshot.connectionState == ConnectionState.none) {
          return Text('Nenhum dado foi encontrado');
        }

        return CircularProgressIndicator();
      },
    );
  }
}
