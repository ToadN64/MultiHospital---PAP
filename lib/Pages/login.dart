import 'package:dr_amigo/Pages/forgotpwpage.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  Future<void> _saveTokenToFirestore(String email) async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();

      if (token != null) {
        final userCollections = ['Paciente', 'Medico', 'Hospital', 'Admin'];
        for (var collection in userCollections) {
          final userDoc = await FirebaseFirestore.instance.collection(collection).doc(email).get();
          if (userDoc.exists) {
            await userDoc.reference.update({'token': token});
            break;
          }
        }
      }
    } catch (e) {
      debugPrint('Aviso ao guardar token FCM: $e');
    }
  }

  Future<void> iniS() async {
    final String email = emailController.text.trim().toLowerCase();
    final String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showAlertDialog('Erro', 'Por favor, preencha todos os campos.');
      return;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      for (final String collection in ['Paciente', 'Medico', 'Hospital']) {
        final DocumentSnapshot userDoc =
            await FirebaseFirestore.instance.collection(collection).doc(email).get();
        if (userDoc.exists) {
          final Map<String, dynamic>? userData =
              userDoc.data() as Map<String, dynamic>?;
          if (SecurityUtils.isAccountInactive(userData)) {
            await FirebaseAuth.instance.signOut();
            if (mounted) {
              _showAlertDialog('Erro', 'Conta inativa. Entre em contacto com o suporte.');
            }
            return;
          }
        }
      }

      await _saveTokenToFirestore(email);
    } catch (e) {
      debugPrint('Erro ao iniciar sessão: $e');
      String errorMessage = _translateErrorMessage(e);
      if (mounted) {
        _showAlertDialog('Erro ao iniciar sessão', errorMessage);
      }
    }
  }

  String _translateErrorMessage(dynamic error) {
    String errorMessage = error.toString();
    if (errorMessage.contains('user-not-found') ||
        errorMessage.contains('wrong-password') ||
        errorMessage.contains('invalid-credential') ||
        errorMessage.contains('The supplied auth credential is incorrect, malformed or has expired')) {
      return 'Email ou palavra-passe incorretos.';
    } else if (errorMessage.contains('network-request-failed')) {
      return 'Falha na conexão de rede.';
    } else if (errorMessage.contains('invalid-email')) {
      return 'O endereço de email é inválido.';
    } else if (errorMessage.contains('user-disabled')) {
      return 'Esta conta foi desativada.';
    } else if (errorMessage.contains('too-many-requests')) {
      return 'Muitas tentativas de login. Por favor, tente novamente mais tarde.';
    } else if (errorMessage.contains('operation-not-allowed')) {
      return 'O login com palavra-passe está desativado para este projeto.';
    } else {
      return 'Ocorreu um erro inesperado. Tente novamente.';
    }
  }

  void _showAlertDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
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
                const Image(
                  image: AssetImage('assets/images/ami.png'),
                  width: 100,
                  height: 100,
                ),
                const SizedBox(height: 50),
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
                MeuTextEmail(
                  controller: emailController,
                  pedido: "Email",
                  Textesconde: false,
                  focusNode: emailFocusNode,
                ),
                const SizedBox(height: 10),
                MeuTextField(
                  controller: passwordController,
                  pedido: "Password",
                  Textesconde: true,
                  focusNode: passwordFocusNode,
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 25.0),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) {
                        return PagiRecuperarPassword();
                      }));
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 25.0),
                      child: Container(
                        width: 600,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Esqueceu da sua Password?",
                          style: TextStyle(
                            color: Colors.blue[900],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                MeuButao(
                  onTap: iniS,
                  textoBotao: "Iniciar Sessão",
                  emailController: emailController,
                  passwordController: passwordController,
                ),
                const SizedBox(height: 50),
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
