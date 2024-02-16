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
  final emailcontroler = TextEditingController();
  final nifcontroler = TextEditingController();
  final passwordcontroler = TextEditingController();
  Future iniS() async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailcontroler.text.trim(),
      password: passwordcontroler.text.trim(),
    );
  }

  @override
  void dispose() {
    emailcontroler.dispose();
    passwordcontroler.dispose();
    nifcontroler.dispose();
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
                //Logo
                const Image(
                  image: AssetImage('assets/images/ami.png'),
                  width: 100,
                  height: 100,
                ),

                const SizedBox(height: 50),
                //Olá De novo
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text("Bem-Vindo de volta! Deixas-te muitas saudades!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      )),
                ),
                //Email textfield
                MeuTextField(
                  controller: emailcontroler,
                  pedido: "Email",
                  Textesconde: false,
                ),
                const SizedBox(height: 10),
                //Nif textfield
                MeuTextFieldNumerico(
                  controller: nifcontroler,
                ),
                const SizedBox(height: 10),
                //Password~
                MeuTextField(
                  controller: passwordcontroler,
                  pedido: "Password",
                  Textesconde: true,
                ),
                const SizedBox(height: 10),
                //Esqueceu a pass?
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 25.0),
                  child: Container(
                    width:
                        600, // A mesma largura que você definiu para o TextField
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Esqueceu da sua Password?",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                //butão de iniciar sessao
                MeuButao(
                  onTap: iniS,
                  textoBotao: "Iniciar Sessão",
                  emailController: emailcontroler,
                  passwordController: passwordcontroler,
                ),
                const SizedBox(height: 50),
                //não usa Dr.Amigo? Inscreve!
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Não está inscrito? ",
                      style:
                          TextStyle(color: Colors.blue), // Alterado para azul
                    ),
                    GestureDetector(
                      onTap: widget.showCriarConta,
                      child: Text(
                        "Regista-se!",
                        style: TextStyle(
                            color:
                                Colors.blue[900], // Alterado para azul escuro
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
