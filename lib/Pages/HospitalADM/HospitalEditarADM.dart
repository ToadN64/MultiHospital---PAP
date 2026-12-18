import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';

class HospitalEditarADM extends StatefulWidget {
  final String email;

  const HospitalEditarADM({required this.email});

  @override
  _HospitalEditarADMState createState() => _HospitalEditarADMState();
}

class _HospitalEditarADMState extends State<HospitalEditarADM> {
  final emailController = TextEditingController();
  final nomeController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final localidadeController = TextEditingController();
  final nifController = TextEditingController();
  File? _profileImage;
  Uint8List? _webImageBytes;
  String selectedCountryCode = '+351';
  String selectedEstablishmentType = '';
  List<String> establishmentTypes = ['Hospital', 'Clínica', 'Centro de Saúde'];
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _loadHospitalData();
  }

  Future<void> _loadHospitalData() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(widget.email)
          .get();
      if (doc.exists) {
        setState(() {
          emailController.text = doc['Email'] ?? '';
          nomeController.text = doc['Nome'] ?? '';
          String numeroCompleto = doc['Numero Telemovel'] ?? '';
          selectedCountryCode = extractCountryCode(numeroCompleto);
          numeroTelemovelController.text = numeroCompleto.replaceFirst(selectedCountryCode, '');
          nifController.text = doc['Nif'] ?? '';
          localidadeController.text = doc['Localidade'] ?? '';
          selectedEstablishmentType = doc['Tipo de Estabelecimento'] ?? '';
          _profileImageUrl = doc['Foto Perfil'];
        });
      }
    } catch (e) {
      print('Erro ao carregar dados do Estabelecimento de Saúde: $e');
    }
  }

  String extractCountryCode(String numeroCompleto) {
    final code = numeroCompleto.substring(0, 4);
    if (code.startsWith('+')) {
      return code;
    }
    return '+351';
  }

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
      print('Error selecting profile image: $e');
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

  Future<bool> checkNifExists(String nif) async {
    final collections = ['Paciente', 'Medico', 'Hospital'];
    for (final collection in collections) {
      final querySnapshot = await FirebaseFirestore.instance
          .collection(collection)
          .where('Nif', isEqualTo: nif)
          .get();
      if (querySnapshot.docs.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  Future<void> _saveHospital() async {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('Hospital')
        .doc(widget.email)
        .get();
    bool nifExists = await checkNifExists(nifController.text.trim());
    if (doc.exists) {
      if (nifController.text.trim() != doc['Nif']) {
        if (nifExists) {
          ScaffoldMessenger.of(context).showSnackBar(
            customSnackBar('NIF já existe na base de dados'),
          );
          return;
        }
      }
    }
    if (emailController.text.isEmpty ||
        nomeController.text.isEmpty ||
        numeroTelemovelController.text.isEmpty ||
        localidadeController.text.isEmpty ||
        nifController.text.isEmpty ||
        selectedEstablishmentType.isEmpty ||
        (_profileImage == null &&
            _webImageBytes == null &&
            _profileImageUrl == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar(
            'Por favor, preencha todos os campos e selecione uma imagem de perfil.'),
      );
      return;
    }
    try {
      if (!isValidNIF(nifController.text.trim())) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF inválido'),
        );
        return;
      }

      String fotoUrl = '';
      if (_profileImage != null || _webImageBytes != null) {
        final String targetEmail = widget.email.trim().toLowerCase();
        final storageRef = FirebaseStorage.instance.ref().child(
            'fotos_perfil_hospital/$targetEmail/${DateTime.now().millisecondsSinceEpoch}.png');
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
          final int len = await _profileImage!.length();
          if (!SecurityUtils.isWithinSizeLimit(len, maxMegabytes: 5)) {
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
      } else {
        fotoUrl = _profileImageUrl!;
      }

      await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(widget.email)
          .update({
        'Email': emailController.text.trim().toLowerCase(),
        'Nome': nomeController.text.trim(),
        'Numero Telemovel':
            '$selectedCountryCode${numeroTelemovelController.text.trim()}',
        'Nif': nifController.text.trim(),
        'Localidade': localidadeController.text.trim(),
        'Tipo de Estabelecimento': selectedEstablishmentType,
        'Foto Perfil': fotoUrl,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Estabelecimento de Saúde atualizado com sucesso!',
            color: Colors.green),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Erro ao atualizar hospital: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível atualizar o Estabelecimento de Saúde.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double formWidth = MediaQuery.of(context).size.width > 600
        ? 600
        : MediaQuery.of(context).size.width * 0.76;

    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Estabelecimento de Saúde'),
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
                  child: _profileImage == null &&
                          _webImageBytes == null &&
                          _profileImageUrl == null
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
              selectedCountryCode:
                  selectedCountryCode, // Garante que o código do país selecionado seja usado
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
                value: selectedEstablishmentType.isNotEmpty
                    ? selectedEstablishmentType
                    : null,
                decoration: InputDecoration(
                  labelText: 'Tipo de Estabelecimento',
                  border: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Color.fromARGB(255, 8, 0, 255)),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Color.fromARGB(255, 8, 0, 255)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Color.fromARGB(255, 8, 0, 255)),
                    borderRadius: BorderRadius.circular(10),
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
                minimumSize: Size(formWidth, 50),
                backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text('Salvar Alterações', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider<Object>? _getImageProvider() {
    try {
      if (_profileImage != null) {
        return FileImage(_profileImage!);
      } else if (_webImageBytes != null) {
        return MemoryImage(_webImageBytes!);
      } else if (_profileImageUrl != null) {
        return NetworkImage(_profileImageUrl!);
      } else {
        return null;
      }
    } catch (e) {
      print('Erro ao carregar a imagem: $e');
      return null;
    }
  }
}

SnackBar customSnackBar(String message, {Color color = Colors.red}) {
  return SnackBar(
    content: Container(
      padding: EdgeInsets.all(16),
      height: 90,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Text(message, style: TextStyle(color: Colors.white)),
    ),
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0.0,
  );
}
