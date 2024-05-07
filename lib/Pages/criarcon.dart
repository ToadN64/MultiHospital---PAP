import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:flutter/material.dart';
import 'package:dr_amigo/components/meu_dateTime.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:dr_amigo/Pages/nomeeavatar.dart';

class PagiCria extends StatefulWidget {
  final VoidCallback showPagiLogin;

  const PagiCria({Key? key, required this.showPagiLogin}) : super(key: key);
  @override
  State<PagiCria> createState() => _PagiCriaState();
}

class _PagiCriaState extends State<PagiCria> {
  final emailcontroler = TextEditingController();
  // final nifcontroler = TextEditingController();
  final passwordcontroler = TextEditingController();
  final confirmpasswordcontroler = TextEditingController();
  final primeironomecontroler = TextEditingController();
  final ultimonomecontroler = TextEditingController();
  final nifcontroler = TextEditingController();
  final datanascicontroler = TextEditingController();

  @override
  void dispose() {
    emailcontroler.dispose();
    passwordcontroler.dispose();
    confirmpasswordcontroler.dispose();
    primeironomecontroler.dispose();
    ultimonomecontroler.dispose();
    nifcontroler.dispose();
    datanascicontroler.dispose();
    super.dispose();
  }

  Future<UserCredential> iniciarS() async {
    if (PasswordConfirmed() == true) {
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailcontroler.text.trim(),
        password: passwordcontroler.text.trim(),
      );
      return userCredential;
    } else {
      print("Palavra-passe não é igual");
      throw Exception('As senhas não coincidem');
    }
  }

Future AddInfoUser(String email, String primeinome, String ultinome,
      DateTime datanasci, String nif) async {
    await FirebaseFirestore.instance.collection("Paciente").doc(email).set({
      "Primeiro Nome": primeinome,
      "Ultimo Nome": ultinome,
      "Data Nascimento": datanasci,
      "Nif": nif,
      "Email": email,
    });
  }


  bool PasswordConfirmed() {
    if (passwordcontroler.text.trim() == confirmpasswordcontroler.text.trim()) {
      return true;
    } else {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 50),
                //Logo
                // const Image(
                //   image: AssetImage('assets/images/ami.png'),
                //   width: 100,
                //   height: 100,
                // ),
                //Boas Vindas
                const SizedBox(height: 50),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    "Bem-Vindo!",
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Rubik',
                    ),
                  ),
                ),
                //Email textfield
                MeuTextEmail(
                  controller: emailcontroler,
                  pedido: "Email",
                  Textesconde: false,
                ),
                //Nif textfield
                const SizedBox(height: 10),
                MeuTextFieldNumerico(
                  controller: nifcontroler,
                ),
                //Primeiro Nome
                const SizedBox(height: 10),
                MeuTextField(
                  controller: primeironomecontroler,
                  pedido: "Primeiro Nome",
                  Textesconde: false,
                ),
                //Ultimo Nome
                const SizedBox(height: 10),
                MeuTextField(
                  controller: ultimonomecontroler,
                  pedido: "Ultimo Nome",
                  Textesconde: false,
                ),
                //Data de Nascimento
                const SizedBox(height: 10),
                Meu_DateTimePick(
                  controler: datanascicontroler,
                  pedido: "Data de Nascimento",
                ),
                //Password
                const SizedBox(height: 10),
                MeuTextField(
                  controller: passwordcontroler,
                  pedido: "Password",
                  Textesconde: true,
                ),
                //Confirmar a Password
                const SizedBox(height: 10),
                MeuTextField(
                  controller: confirmpasswordcontroler,
                  pedido: "Confirma a Password",
                  Textesconde: true,
                ),
                //butão de iniciar sessao
                const SizedBox(height: 25),
                MeuButao2(
  onTap: () async {
    UserCredential userCredential = await iniciarS();
    try {
      DateTime parsedDate =
          DateTime.parse(datanascicontroler.text);
      AddInfoUser(
        emailcontroler.text.trim(),
        primeironomecontroler.text.trim(),
        ultimonomecontroler.text.trim(),
        parsedDate,
        nifcontroler.text.trim(),
      );
    } catch (e) {
      print("Formato de data inválido");
    }
  },
                  textoBotao: "Criar Conta",
                  emailController: emailcontroler,
                  passwordController: passwordcontroler,
                  confirmpasscontrol: confirmpasswordcontroler,
                  nifcontrol: nifcontroler,
                  primeironomecontrol: primeironomecontroler,
                  ultimonomecontrol: ultimonomecontroler,
                  datanascicontrol: datanascicontroler,
                ),

                //Já tem o Dr.Amigo? Inicia Sessão!
                const SizedBox(height: 50),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Já está inscrito? ",
                      style: TextStyle(color: Colors.blue), // Mantido como azul
                    ),
                    GestureDetector(
                      onTap: widget.showPagiLogin,
                      child: Text(
                        "Inicia Sessão",
                        style: TextStyle(
                            color: Colors.blue[900],
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
