import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PagiRecuperarPassword extends StatefulWidget {
  @override
  _PagiRecuperarPasswordState createState() => _PagiRecuperarPasswordState();
}

class _PagiRecuperarPasswordState extends State<PagiRecuperarPassword> {
  TextEditingController emailController = TextEditingController();
  FocusNode emailFocusNode = FocusNode();
  @override
  void dispose() {
    emailController.dispose();
    emailFocusNode.dispose();
    super.dispose();
  }
  Future PasswordReset() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: emailController.text.trim());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Email de recuperação de password enviado com sucesso"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      String errorMessage = "Erro ao enviar email de recuperação de password";
      if ((e as FirebaseAuthException).code == "user-not-found") {
        errorMessage = "O email não existe na base de dados";
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Recuperar Password"),
        backgroundColor: Colors.blue[9],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25.0),
              child: Text("Insere o teu email para recuperar a password", textAlign: TextAlign.center,),
            ),
            SizedBox(height: 10),
            MeuTextEmail(
              controller: emailController,
              pedido: "Email",
              Textesconde: false,
              focusNode: emailFocusNode,
            ),
            SizedBox(height: 10),
            MaterialButton(
              onPressed: () {
                PasswordReset();
              },
              child: Text("Resetar a Password"),
              color: Colors.blue,
            )
          ],
        ),
      ),
    );
  }
}