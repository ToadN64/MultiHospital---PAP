import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/leituradados/obter_nome_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

class Homepage extends StatefulWidget {
  const Homepage({Key? key}) : super(key: key);

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<Homepage> {
  final user = FirebaseAuth.instance.currentUser!;
  int _selectedIndex = 0;

  //Documentar ID's
  List<String> docuIDs = [];

  // ter docuID's
  Future getDocId() async {
    await FirebaseFirestore.instance.collection("Paciente").get().then(
      (snapshot) => snapshot.docs.forEach((documento) {
        print(documento.reference);
        docuIDs.add(documento.reference.id);
      }),
    );
  }
//Isto é um template de como vai ficar 

  // void _onItemTapped(int index) {
  //   setState(() {
  //     _selectedIndex = index;
  //     // Adicione o código para lidar com a seleção aqui
  //   });
  // }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    // body: Center(
    //   child: Column(
    //     mainAxisAlignment: MainAxisAlignment.center,
    //     children: [
    //       Text("Iniciado a Sessão como: " + user.email!),
    //       MaterialButton(
    //         onPressed: () {
    //           FirebaseAuth.instance.signOut();
    //         },
    //         color: Colors.blue,
    //         child: Text("Sair Sessão"),
    //       ),
    //       //Listagem de Nome
    //       Expanded(
    //         child: FutureBuilder(
    //           future: getDocId(),
    //           builder: (context, snapshot) {
    //             if (snapshot.connectionState == ConnectionState.waiting) {
    //               return const Image(
    //                 image: AssetImage('assets/images/ami.png'),
    //                 width: 100,
    //                 height: 100,
    //               );
    //             } else if (snapshot.hasError) {
    //               return Text('Error: ${snapshot.error}');
    //             } else {
    //               return ListView.builder(
    //                 itemCount: docuIDs.length,
    //                 itemBuilder: (context, index) {
    //                   return ListTile(
    //                     title: TerNomeUser(documentId: docuIDs[index]),
    //                   );
    //                 },
    //               );
    //             }
    //           },
    //         ),
    //       )
    //     ],
    //   ),
    // ),
  );
}


  // Widget _buildIcon(IconData iconData, String text, int index) {
  //   return CircleAvatar(
  //     radius: 30,
  //     backgroundColor: _selectedIndex == index ? Colors.white : Colors.transparent,
  //     child: Icon(iconData, color: _selectedIndex == index ? Colors.blue : Colors.white),
  //   );
  // }
}
          //mainAxisAlignment: MainAxisAlignment.center,
          //children: [
            // Text("Iniciado a Sessão como: " + user.email!),
            // MaterialButton(
            //   onPressed: () {
            //     FirebaseAuth.instance.signOut();
            //   },
            //   color: Colors.blue,
            //   child: Text("Sair Sessão"),
            // ),
            //Listagem de Nome
            // Expanded(
            //   child: FutureBuilder(
            //     future: getDocId(),
            //     builder: (context, snapshot) {
            //       if (snapshot.connectionState == ConnectionState.waiting) {
            //         return const Image(
            //           image: AssetImage('assets/images/ami.png'),
            //           width: 100,
            //           height: 100,
            //         );
            //       } else if (snapshot.hasError) {
            //         return Text('Error: ${snapshot.error}');
            //       } else {
            //         return ListView.builder(
            //           itemCount: docuIDs.length,
            //           itemBuilder: (context, index) {
            //             return ListTile(
            //               title: TerNomeUser(documentId: docuIDs[index]),
            //             );
            //           },
            //         );
            //       }
            //     },
            //   ),
            // )
          //],