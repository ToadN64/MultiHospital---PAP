import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class RecibosPage extends StatefulWidget {
  const RecibosPage({Key? key}) : super(key: key);

  @override
  _RecibosPageState createState() => _RecibosPageState();
}

class _RecibosPageState extends State<RecibosPage> {
  String? userType;
  bool _loadingRole = true;
  final TextEditingController _pacienteEmailController = TextEditingController();
  final TextEditingController _dataConsultaController = TextEditingController();
  final TextEditingController _estabelecimentoController = TextEditingController();
  final TextEditingController _horaController = TextEditingController();
  final TextEditingController _precoController = TextEditingController();
  PlatformFile? _pdfFile;

  @override
  void initState() {
    super.initState();
    _getUserType();
  }

  @override
  void dispose() {
    _pacienteEmailController.dispose();
    _dataConsultaController.dispose();
    _estabelecimentoController.dispose();
    _horaController.dispose();
    _precoController.dispose();
    super.dispose();
  }

  Future<void> _getUserType() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      if (mounted) setState(() => _loadingRole = false);
      return;
    }

    try {
      for (final String role in ['Paciente', 'Medico', 'Hospital']) {
        final DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection(role)
            .doc(user.email)
            .get();
        if (doc.exists) {
          if (mounted) {
            setState(() {
              userType = role;
              _loadingRole = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Erro ao obter perfil em Recibos: $e');
    }

    if (mounted) setState(() => _loadingRole = false);
  }

  void _showReciboDialog({DocumentSnapshot? document}) {
    if (document != null) {
      final Map<String, dynamic> data = document.data() as Map<String, dynamic>;
      _pacienteEmailController.text = (data['pacienteEmail'] ?? '').toString();
      _dataConsultaController.text =
          (data['dataConsulta'] as Timestamp).toDate().toIso8601String();
      _estabelecimentoController.text =
          (data['estabelecimento'] ?? '').toString();
      _horaController.text = (data['hora'] ?? '').toString();
      _precoController.text = (data['preco'] ?? '').toString();
    } else {
      _pacienteEmailController.clear();
      _dataConsultaController.clear();
      _estabelecimentoController.clear();
      _horaController.clear();
      _precoController.clear();
      _pdfFile = null;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(document == null ? 'Adicionar Recibo' : 'Editar Recibo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _pacienteEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Email do Paciente'),
                ),
                TextField(
                  controller: _dataConsultaController,
                  readOnly: true,
                  decoration:
                      const InputDecoration(labelText: 'Data da Consulta'),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setDialogState(() {
                        _dataConsultaController.text =
                            pickedDate.toIso8601String();
                      });
                    }
                  },
                ),
                TextField(
                  controller: _estabelecimentoController,
                  decoration: const InputDecoration(
                      labelText: 'Estabelecimento de Saúde'),
                ),
                TextField(
                  controller: _horaController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Hora'),
                  onTap: () async {
                    final TimeOfDay? pickedTime = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.now(),
                    );
                    if (pickedTime != null && dialogContext.mounted) {
                      setDialogState(() {
                        _horaController.text = pickedTime.format(dialogContext);
                      });
                    }
                  },
                ),
                TextField(
                  controller: _precoController,
                  decoration: const InputDecoration(labelText: 'Preço (€)'),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                if (document == null)
                  ElevatedButton(
                    onPressed: () async {
                      await _pickPDF();
                      setDialogState(() {});
                    },
                    child: Text(
                      _pdfFile == null
                          ? 'Selecionar PDF (máx. 10 MB)'
                          : 'PDF Selecionado',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (document == null) {
                  _addRecibo();
                } else {
                  _updateRecibo(document);
                }
              },
              child: Text(document == null ? 'Adicionar' : 'Atualizar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addRecibo() async {
    final String? creatorEmail = FirebaseAuth.instance.currentUser?.email;
    final String pacienteEmail =
        _pacienteEmailController.text.trim().toLowerCase();
    final double? preco =
        double.tryParse(_precoController.text.trim().replaceAll(',', '.'));

    if (!validatorBloc.isValidEmail(pacienteEmail) ||
        _dataConsultaController.text.trim().isEmpty ||
        _estabelecimentoController.text.trim().isEmpty ||
        _horaController.text.trim().isEmpty ||
        preco == null ||
        preco < 0 ||
        _pdfFile == null ||
        creatorEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifique todos os campos, email do paciente, preço e PDF.'),
        ),
      );
      return;
    }

    try {
      final String pdfUrl = await _uploadPDF(_pdfFile!, pacienteEmail);
      await FirebaseFirestore.instance.collection('Recibos').add({
        'pacienteEmail': pacienteEmail,
        'criadoPorEmail': creatorEmail,
        'dataConsulta':
            Timestamp.fromDate(DateTime.parse(_dataConsultaController.text)),
        'estabelecimento': _estabelecimentoController.text.trim(),
        'hora': _horaController.text.trim(),
        'preco': preco,
        'pdfUrl': pdfUrl,
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Erro ao adicionar recibo: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível guardar o recibo.')),
        );
      }
    }
  }

  Future<void> _updateRecibo(DocumentSnapshot document) async {
    final String pacienteEmail =
        _pacienteEmailController.text.trim().toLowerCase();
    final double? preco =
        double.tryParse(_precoController.text.trim().replaceAll(',', '.'));

    if (!validatorBloc.isValidEmail(pacienteEmail) ||
        _dataConsultaController.text.trim().isEmpty ||
        _estabelecimentoController.text.trim().isEmpty ||
        _horaController.text.trim().isEmpty ||
        preco == null ||
        preco < 0) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('Recibos')
        .doc(document.id)
        .update({
      'pacienteEmail': pacienteEmail,
      'dataConsulta':
          Timestamp.fromDate(DateTime.parse(_dataConsultaController.text)),
      'estabelecimento': _estabelecimentoController.text.trim(),
      'hora': _horaController.text.trim(),
      'preco': preco,
    });
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickPDF() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      withData: kIsWeb,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.isNotEmpty) {
      final PlatformFile picked = result.files.single;
      if (!SecurityUtils.isWithinSizeLimit(picked.size, maxMegabytes: 10)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('O ficheiro PDF não pode exceder 10 MB.')),
          );
        }
        return;
      }
      setState(() => _pdfFile = picked);
    }
  }

  Future<String> _uploadPDF(PlatformFile file, String pacienteEmail) async {
    final Reference storageRef = FirebaseStorage.instance
        .ref()
        .child('recibos/$pacienteEmail/${DateTime.now().millisecondsSinceEpoch}.pdf');
    final SettableMetadata metadata =
        SettableMetadata(contentType: 'application/pdf');
    final UploadTask uploadTask = (kIsWeb || file.bytes != null)
        ? storageRef.putData(file.bytes!, metadata)
        : storageRef.putFile(File(file.path!), metadata);
    final TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  Stream<QuerySnapshot>? _buildScopedStream() {
    final String? email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || userType == null) return null;

    if (userType == 'Paciente') {
      return FirebaseFirestore.instance
          .collection('Recibos')
          .where('pacienteEmail', isEqualTo: email)
          .snapshots();
    } else if (userType == 'Hospital') {
      return FirebaseFirestore.instance
          .collection('Recibos')
          .where('criadoPorEmail', isEqualTo: email)
          .snapshots();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot>? stream = _buildScopedStream();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recibos'),
      ),
      body: _loadingRole
          ? const Center(child: CircularProgressIndicator())
          : stream == null
              ? const Center(
                  child: Text('Sem recibos disponíveis para este perfil.'),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                          child: Text('Erro ao carregar recibos.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final recibos = snapshot.data!.docs;
                    if (recibos.isEmpty) {
                      return const Center(
                          child: Text('Nenhum recibo registado.'));
                    }

                    return ListView.builder(
                      itemCount: recibos.length,
                      itemBuilder: (context, index) {
                        final recibo = recibos[index];
                        final Map<String, dynamic> data =
                            recibo.data() as Map<String, dynamic>;
                        return ListTile(
                          title: Text(
                            '${(data['dataConsulta'] as Timestamp).toDate()} - ${data['estabelecimento']}',
                          ),
                          subtitle: Text(
                              'Hora: ${data['hora']}\nPreço: ${data['preco']} €'),
                          trailing: const Icon(Icons.download),
                          onTap: () {
                            SecurityUtils.launchSafeHttpsUrl(
                              context,
                              data['pdfUrl']?.toString(),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: userType == 'Hospital'
          ? FloatingActionButton(
              onPressed: () => _showReciboDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
