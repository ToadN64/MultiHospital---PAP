import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';

class HospitalCriar extends StatefulWidget {
  @override
  _HospitalCriarState createState() => _HospitalCriarState();
}

class _HospitalCriarState extends State<HospitalCriar> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nomeController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final localidadeController = TextEditingController();
  final nifController = TextEditingController();
  File? _profileImage;
  Uint8List? _webImageBytes;
  String selectedCountryCode = '+351';
  String selectedEstablishmentType = '';
  List<String> establishmentTypes = ['Hospital', 'Clínica', 'Centro de Saúde'];
  List<String> localidadeSuggestions = [];

  Future<void> _selectProfileImage() async {
    try {
      final ImageSource? source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Selecione a fonte da imagem'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.camera),
              child: const Text('Câmera'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.gallery),
              child: const Text('Galeria'),
            ),
          ],
        ),
      );

      if (source != null) {
        final XFile? pickedFile = await ImagePicker().pickImage(source: source);
        if (pickedFile != null) {
          _processImage(pickedFile);
        }
      }
    } catch (e) {
      debugPrint('Error selecting profile image: $e');
    }
  }

  Future<void> _processImage(XFile pickedFile) async {
    try {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        final image = img.decodeImage(Uint8List.fromList(bytes));
        if (image != null) {
          final cropped = img.copyCrop(image, 0, 0, 400, 400);
          setState(() {
            _webImageBytes = Uint8List.fromList(img.encodePng(cropped));
            _profileImage = null;
          });
        }
      } else {
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatioPresets: [
            CropAspectRatioPreset.square,
          ],
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Image',
              toolbarColor: Colors.blue,
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Crop Image',
            ),
          ],
        );

        if (croppedFile != null) {
          setState(() {
            _profileImage = File(croppedFile.path);
            _webImageBytes = null;
          });
        }
      }
    } catch (e) {
      print('Error processing image: $e');
    }
  }

  Future<void> _saveHospital() async {
    final String email = emailController.text.trim().toLowerCase();
    final String password = passwordController.text.trim();
    final String nif = nifController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        nomeController.text.trim().isEmpty ||
        numeroTelemovelController.text.trim().isEmpty ||
        localidadeController.text.trim().isEmpty ||
        nif.isEmpty ||
        selectedEstablishmentType.isEmpty ||
        (_profileImage == null && _webImageBytes == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, preencha todos os campos e selecione uma imagem de perfil.'),
      );
      return;
    }
    if (!validatorBloc.isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, insira um email válido.'),
      );
      return;
    }
    final String? passErr = SecurityUtils.validateStrongPassword(password);
    if (passErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(customSnackBar(passErr));
      return;
    }
    if (numeroTelemovelController.text.trim().length < 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Número de telemóvel inválido'),
      );
      return;
    }
    if (!isValidNIF(nif)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('NIF inválido'),
      );
      return;
    }

    try {
      if (await SecurityUtils.isNifRegistered(nif)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF já existe na base de dados'),
        );
        return;
      }

      await SecurityUtils.createAuthUserPreservingSession(
        email: email,
        password: password,
      );

      String fotoUrl = '';
      if (_profileImage != null || _webImageBytes != null) {
        final storageRef = FirebaseStorage.instance.ref().child(
            'fotos_perfil_hospital/$email/${DateTime.now().millisecondsSinceEpoch}.png');
        UploadTask uploadTask;
        if (kIsWeb && _webImageBytes != null) {
          if (!SecurityUtils.isWithinSizeLimit(_webImageBytes!.length, maxMegabytes: 5)) {
            throw Exception('Imagem excede 5 MB.');
          }
          uploadTask = storageRef.putData(
            _webImageBytes!,
            SettableMetadata(contentType: 'image/png'),
          );
        } else if (_profileImage != null) {
          final int fileLen = await _profileImage!.length();
          if (!SecurityUtils.isWithinSizeLimit(fileLen, maxMegabytes: 5)) {
            throw Exception('Imagem excede 5 MB.');
          }
          uploadTask = storageRef.putFile(
            _profileImage!,
            SettableMetadata(
              contentType: SecurityUtils.inferContentType(
                _profileImage!.path,
                defaultType: 'image/jpeg',
              ),
            ),
          );
        } else {
          return;
        }

        final snapshot = await uploadTask.whenComplete(() {});
        fotoUrl = await snapshot.ref.getDownloadURL();
      }

      await FirebaseFirestore.instance.collection('Hospital').doc(email).set({
        'Email': email,
        'Nome': nomeController.text.trim(),
        'Numero Telemovel': '$selectedCountryCode${numeroTelemovelController.text.trim()}',
        'Nif': nif,
        'Localidade': localidadeController.text.trim(),
        'Tipo de Estabelecimento': selectedEstablishmentType,
        'Foto Perfil': fotoUrl,
        'Medicos Associados': [],
        'IsActive': "1",
      });
      await SecurityUtils.registerNif(nif: nif, ownerEmail: email);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Hospital criado com sucesso!', color: Colors.green),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Erro ao criar hospital: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível criar o estabelecimento de saúde.'),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final double formWidth = MediaQuery.of(context).size.width > 600 ? 600 : MediaQuery.of(context).size.width * 0.76;

    return Scaffold(
      appBar: AppBar(
        title: Text('Criar Estabelecimento de Saúde'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: _selectProfileImage,
              child: Center(
                child: CircleAvatar(
                  radius: 70,
                  backgroundColor: Colors.white,
                  backgroundImage: _getImageProvider(),
                  child: _profileImage == null && _webImageBytes == null
                      ? Icon(Icons.add_a_photo, size: 70, color: Colors.blue)
                      : null,
                ),
              ),
            ),
            SizedBox(height: 20),
            MeuTextEmail(
              controller: emailController,
              pedido: 'Email',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: passwordController,
              pedido: 'Senha',
              Textesconde: true,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: nomeController,
              pedido: 'Nome do Estabelecimento de Saúde',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextFieldTelemovel(
              controller: numeroTelemovelController,
              focusNode: FocusNode(),
              onCountryCodeChanged: (code) {
                setState(() {
                  selectedCountryCode = code.dialCode!;
                });
              },
              selectedCountryCode: selectedCountryCode,
            ),
            SizedBox(height: 10),
            MeuTextFieldNumerico(
              controller: nifController,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: localidadeController,
              pedido: 'Localidade',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            Container(
              width: formWidth,
              child: DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Tipo de Estabelecimento',
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color.fromARGB(255, 8, 0, 255)),
                  ),
                ),
                items: establishmentTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedEstablishmentType = value!;
                  });
                },
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveHospital,
              style: ElevatedButton.styleFrom(
                minimumSize: Size(formWidth, 50), backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text('Criar Estabelecimento de Saúde', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider? _getImageProvider() {
    if (_profileImage != null) {
      return FileImage(_profileImage!);
    } else if (_webImageBytes != null) {
      return MemoryImage(_webImageBytes!);
    }
    return null;
  }

  SnackBar customSnackBar(String message, {Color color = Colors.red}) {
    return SnackBar(
      content: Text(message),
      backgroundColor: color,
    );
  }
}
