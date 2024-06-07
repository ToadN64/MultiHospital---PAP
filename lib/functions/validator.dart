import 'dart:async';

class Validators {
  bool isValidEmail(String emailValue) {
    final RegExp regex = new RegExp(
        r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,253}[a-zA-Z0-9])?)*$");
    return regex.hasMatch(emailValue);
  }

  String isValidPass(String passValue) {
    final RegExp regex = RegExp(r'^(?=.*?[a-z])(?=.*?[0-9]).{8,}$');

    if (passValue.isEmpty) {
      return "Por favor insere uma palavra-passe";
    } else if (!regex.hasMatch(passValue)) {
      return "A palavra-passe deve ter pelo menos 8 caracteres, incluindo letras e números";
    }
    return "Palavra-passe válida";
  }

  
}

final validatorBloc = Validators();
