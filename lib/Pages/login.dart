import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PagiLogin extends StatefulWidget {
  final VoidCallback showCriarConta;
  const PagiLogin({Key? key, required this.showCriarConta}) : super(key: key);

  @override
  _PagiLoginState createState() => _PagiLoginState();
}

class _PagiLoginState extends State<PagiLogin> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final emailFocusNode = FocusNode();
  final passwordFocusNode = FocusNode();

  Future iniS() async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    emailFocusNode.dispose();
    passwordFocusNode.dispose();

    super.dispose();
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
                // Logo
                const Image(
                  image: AssetImage('assets/images/ami.png'),
                  width: 100,
                  height: 100,
                ),
                const SizedBox(height: 50),
                // Olá De novo
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    "Bem-Vindo de volta! Deixaste muitas saudades!",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                    ),
                  ),
                ),
                // Email textfield
                MeuTextEmail(
                  controller: emailController,
                  pedido: "Email",
                  Textesconde: false,
                  focusNode: emailFocusNode,
                ),
                const SizedBox(height: 10),
                // Password
                MeuTextField(
                  controller: passwordController,
                  pedido: "Password",
                  Textesconde: true,
                  focusNode: passwordFocusNode,
                ),
                const SizedBox(height: 10),
                // Esqueceu a pass?
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 25.0),
                  child: Container(
                    width: 600,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Esqueceu da sua Password?",
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                // Botão de iniciar sessão
                MeuButao(
                  onTap: iniS,
                  textoBotao: "Iniciar Sessão",
                  emailController: emailController,
                  passwordController: passwordController,
                ),
                const SizedBox(height: 50),
                // Não usa Dr.Amigo? Inscreve!
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Não está inscrito? ",
                      style: TextStyle(color: Colors.blue),
                    ),
                    GestureDetector(
                      onTap: widget.showCriarConta,
                      child: Text(
                        "Regista-se!",
                        style: TextStyle(
                          color: Colors.blue[900],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
