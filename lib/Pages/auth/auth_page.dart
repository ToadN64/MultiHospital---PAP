import 'package:dr_amigo/Pages/criarcon.dart';
import 'package:dr_amigo/Pages/login.dart';
import 'package:flutter/material.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({Key? key}) : super(key: key);

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool showLoginPage = true;

  void toggleScreens() {
    setState(() {
      showLoginPage = !showLoginPage;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (showLoginPage) {
      return PagiLogin(showCriarConta: toggleScreens);
    } else {
      return PagiCria(showPagiLogin: toggleScreens);
    }
  }
}
