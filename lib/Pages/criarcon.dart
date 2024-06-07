import 'package:dr_amigo/components/alert.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:flutter/material.dart';
import 'package:dr_amigo/components/meu_dateTime.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PagiCria extends StatefulWidget {
  final VoidCallback showPagiLogin;

  const PagiCria({Key? key, required this.showPagiLogin}) : super(key: key);

  @override
  State<PagiCria> createState() => _PagiCriaState();
}

class _PagiCriaState extends State<PagiCria> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final primeiroNomeController = TextEditingController();
  final ultimoNomeController = TextEditingController();
  final nifController = TextEditingController();
  final dataNasciController = TextEditingController();

  final emailFocusNode = FocusNode();
  final passwordFocusNode = FocusNode();
  final confirmPasswordFocusNode = FocusNode();
  final primeiroNomeFocusNode = FocusNode();
  final ultimoNomeFocusNode = FocusNode();
  final nifFocusNode = FocusNode();
  final dataNasciFocusNode = FocusNode();

  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    primeiroNomeController.dispose();
    ultimoNomeController.dispose();
    nifController.dispose();
    dataNasciController.dispose();

    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    confirmPasswordFocusNode.dispose();
    primeiroNomeFocusNode.dispose();
    ultimoNomeFocusNode.dispose();
    nifFocusNode.dispose();
    dataNasciFocusNode.dispose();

    super.dispose();
  }

  Future<void> iniciarS() async {
    if (passwordConfirmed()) {
      try {
        UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim(),
        );
        DateTime parsedDate = DateTime.parse(dataNasciController.text); // Convertendo a string em um objeto DateTime
        await addInfoUser(
          emailController.text.trim(),
          primeiroNomeController.text.trim(),
          ultimoNomeController.text.trim(),
          parsedDate,
          nifController.text.trim(),
        );
      } catch (e) {
        print("Erro ao criar conta: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Erro ao criar conta: $e')
        );
      }
    } else {
      print("Palavra-passe não é igual");
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('As senhas não coincidem')
      );
    }
  }

  Future<void> addInfoUser(String email, String primeiroNome, String ultimoNome, DateTime dataNasci, String nif) async {
    await FirebaseFirestore.instance.collection("Paciente").doc(email).set({
      "Primeiro Nome": primeiroNome,
      "Ultimo Nome": ultimoNome,
      "Data Nascimento": dataNasci,
      "Nif": nif,
      "Email": email,
      "Username": email.split("@")[0],
      "Bio": "Uma bio vazia",
      "Pfp": "",
      "CoverImg": "",
    });
  }

  bool passwordConfirmed() {
    return passwordController.text.trim() == confirmPasswordController.text.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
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
                  MeuTextEmail(
                    controller: emailController,
                    pedido: "Email",
                    Textesconde: false,
                    focusNode: emailFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextFieldNumerico(
                    controller: nifController,
                    focusNode: nifFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextField(
                    controller: primeiroNomeController,
                    pedido: "Primeiro Nome",
                    Textesconde: false,
                    focusNode: primeiroNomeFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextField(
                    controller: ultimoNomeController,
                    pedido: "Ultimo Nome",
                    Textesconde: false,
                    focusNode: ultimoNomeFocusNode,
                  ),
                  const SizedBox(height: 10),
                  Meu_DateTimePick(
                    controler: dataNasciController,
                    pedido: "Data de Nascimento",
                  ),
                  const SizedBox(height: 10),
                  MeuTextField(
                    controller: passwordController,
                    pedido: "Password",
                    Textesconde: true,
                    focusNode: passwordFocusNode,
                  ),
                  const SizedBox(height: 10),
                  MeuTextField(
                    controller: confirmPasswordController,
                    pedido: "Confirma a Password",
                    Textesconde: true,
                    focusNode: confirmPasswordFocusNode,
                  ),
                  const SizedBox(height: 25),
                  MeuButao2(
                    onTap: () async {
                      if (_formKey.currentState!.validate()) {
                        await iniciarS();
                      }
                    },
                    textoBotao: "Criar Conta",
                    emailController: emailController,
                    passwordController: passwordController,
                    confirmpasscontrol: confirmPasswordController,
                    nifcontrol: nifController,
                    primeironomecontrol: primeiroNomeController,
                    ultimonomecontrol: ultimoNomeController,
                    datanascicontrol: dataNasciController,
                  ),
                  const SizedBox(height: 50),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Já está inscrito? ",
                        style: TextStyle(color: Colors.blue),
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
      ),
    );
  }
}

