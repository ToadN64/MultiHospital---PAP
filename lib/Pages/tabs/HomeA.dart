import 'package:dr_amigo/Pages/Cargos/CargosADM.dart';
import 'package:dr_amigo/Pages/Consultas/ConsultasADM.dart';
import 'package:dr_amigo/Pages/HospitalADM/HospitalADM.dart';
import 'package:dr_amigo/Pages/MedicoADM/MedicoADM.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void signOut(BuildContext context) {
  FirebaseAuth.instance.signOut();
  Navigator.of(context).pushReplacementNamed('/login');
}

class HomeA extends StatefulWidget {
  final String email;

  const HomeA({Key? key, required this.email}) : super(key: key);

  @override
  _HomeAState createState() => _HomeAState();
}

class _HomeAState extends State<HomeA> {
  
  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 255, 255, 255),
          actions: [
            IconButton(
              onPressed: () => signOut(context),
              icon: Icon(Icons.logout),
            ),
          ],
        ),
        body: Center(
          child: Text(
            'Esta página só pode ser acessada através de um navegador web.',
            style: TextStyle(fontSize: 20),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            onPressed: () => signOut(context),
            icon: Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Menu Administração",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 40),
              _buildElevatedButton(context, 'Gerenciar Profissionais de Saúde', MedicoADM()),
              SizedBox(height: 20),
              _buildElevatedButton(context, 'Gerenciar Estabelecimento de Saúde', HospitalADM()),
              SizedBox(height: 20),
              _buildElevatedButton(context, 'Gerenciar Especialidades', CargosADM()),
              SizedBox(height: 20),
              _buildElevatedButton(context, 'Gerenciar Consultas', ConsultaADM()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildElevatedButton(BuildContext context, String text, Widget destination) {
    return Center(
      child: Container(
        width: 300,
        height: 60,
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => destination),
            );
          },
          style: ElevatedButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: Colors.blueAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30.0),
            ),
            textStyle: TextStyle(fontSize: 18),
            elevation: 5,
          ),
          child: Text(text),
        ),
      ),
    );
  }
}
