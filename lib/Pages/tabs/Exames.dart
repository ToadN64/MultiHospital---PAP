import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class ExamesPage extends StatefulWidget {
  const ExamesPage({Key? key}) : super(key: key);

  @override
  _ExamesPageState createState() => _ExamesPageState();
}

class _ExamesPageState extends State<ExamesPage> {
  String? userType;
  bool _loadingRole = true;
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();
  String? selectedPatient;
  List<String> associatedPatients = [];
  Map<String, String> patientEmails = {};
  PlatformFile? selectedPlatformFile;

  @override
  void initState() {
    super.initState();
    _getUserType();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _getUserType() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      if (mounted) setState(() => _loadingRole = false);
      return;
    }

    try {
      final DocumentSnapshot medicoDoc = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(user.email)
          .get();
      if (medicoDoc.exists) {
        final Map<String, dynamic> data =
            medicoDoc.data() as Map<String, dynamic>;
        final List<dynamic> rawAssoc =
            data['pacientesassociados'] ?? data['pacientesAssociados'] ?? [];
        if (mounted) {
          setState(() {
            userType = 'Medico';
            associatedPatients = List<String>.from(rawAssoc);
            _loadingRole = false;
          });
        }
        await _fetchPatients();
        return;
      }

      final DocumentSnapshot pacienteDoc = await FirebaseFirestore.instance
          .collection('Paciente')
          .doc(user.email)
          .get();
      if (pacienteDoc.exists) {
        if (mounted) {
          setState(() {
            userType = 'Paciente';
            _loadingRole = false;
          });
        }
        return;
      }

      final DocumentSnapshot hospitalDoc = await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(user.email)
          .get();
      if (hospitalDoc.exists && mounted) {
        setState(() {
          userType = 'Hospital';
          _loadingRole = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('Erro ao obter perfil em Exames: $e');
    }

    if (mounted) {
      setState(() => _loadingRole = false);
    }
  }

  Future<void> _fetchPatients() async {
    if (userType != 'Medico') return;
    for (final String patientEmail in associatedPatients) {
      try {
        final DocumentSnapshot patientDoc = await FirebaseFirestore.instance
            .collection('Paciente')
            .doc(patientEmail)
            .get();
        if (patientDoc.exists && mounted) {
          final Map<String, dynamic> data =
              patientDoc.data() as Map<String, dynamic>;
          final String firstName =
              (data['Primeiro Nome'] ?? data['primeiroNome'] ?? '').toString();
          final String lastName =
              (data['Ultimo Nome'] ?? data['ultimoNome'] ?? '').toString();
          setState(() {
            patientEmails[patientEmail] =
                '$firstName $lastName'.trim().isEmpty
                    ? patientEmail
                    : '$firstName $lastName'.trim();
          });
        }
      } catch (e) {
        debugPrint('Erro ao carregar paciente associado: $e');
      }
    }
  }

  void _showExameDialog({DocumentSnapshot? document}) {
    if (document != null) {
      final Map<String, dynamic> data =
          document.data() as Map<String, dynamic>;
      _nomeController.text = (data['Nome'] ?? '').toString();
      _dataController.text =
          (data['data'] as Timestamp?)?.toDate().toIso8601String() ?? '';
      selectedPatient =
          (data['pacienteEmail'] ?? data['pacienteId'])?.toString();
    } else {
      _nomeController.clear();
      _dataController.clear();
      selectedPatient = null;
      selectedPlatformFile = null;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(document == null ? 'Adicionar Exame' : 'Editar Exame'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nomeController,
                  decoration: const InputDecoration(labelText: 'Nome do Exame'),
                ),
                TextField(
                  controller: _dataController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Data'),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setDialogState(() {
                        _dataController.text = pickedDate.toIso8601String();
                      });
                    }
                  },
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: patientEmails.containsKey(selectedPatient)
                      ? selectedPatient
                      : null,
                  hint: const Text('Selecione o Paciente'),
                  items: patientEmails.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedPatient = value;
                    });
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    await _pickFile();
                    setDialogState(() {});
                  },
                  child: Text(
                    selectedPlatformFile == null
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
                  _addExame();
                } else {
                  _updateExame(document);
                }
              },
              child: Text(document == null ? 'Adicionar' : 'Atualizar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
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
      setState(() {
        selectedPlatformFile = picked;
      });
    }
  }

  Future<String?> _uploadFile(PlatformFile platformFile, String pacienteEmail) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.pdf';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('exames')
          .child(pacienteEmail)
          .child(fileName);
      final SettableMetadata metadata =
          SettableMetadata(contentType: 'application/pdf');

      UploadTask uploadTask;
      if (kIsWeb || platformFile.bytes != null) {
        uploadTask = ref.putData(platformFile.bytes!, metadata);
      } else {
        uploadTask = ref.putFile(File(platformFile.path!), metadata);
      }
      final TaskSnapshot taskSnapshot = await uploadTask;
      return await taskSnapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Erro no upload de exame: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível carregar o ficheiro PDF.')),
        );
      }
      return null;
    }
  }

  Future<void> _addExame() async {
    final String? doctorEmail = FirebaseAuth.instance.currentUser?.email;
    if (_nomeController.text.trim().isEmpty ||
        _dataController.text.trim().isEmpty ||
        selectedPatient == null ||
        selectedPlatformFile == null ||
        doctorEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha todos os campos e selecione o PDF.')),
      );
      return;
    }

    final String? pdfUrl =
        await _uploadFile(selectedPlatformFile!, selectedPatient!);
    if (pdfUrl != null) {
      await FirebaseFirestore.instance.collection('Exames').add({
        'Nome': _nomeController.text.trim(),
        'data': Timestamp.fromDate(DateTime.parse(_dataController.text.trim())),
        'pacienteEmail': selectedPatient,
        'pacienteId': selectedPatient,
        'pdfUrl': pdfUrl,
        'criadoPorEmail': doctorEmail,
        'userId': doctorEmail,
      });
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _updateExame(DocumentSnapshot document) async {
    if (_nomeController.text.trim().isEmpty ||
        _dataController.text.trim().isEmpty ||
        selectedPatient == null) {
      return;
    }

    final Map<String, dynamic> updatedData = {
      'Nome': _nomeController.text.trim(),
      'data': Timestamp.fromDate(DateTime.parse(_dataController.text.trim())),
      'pacienteEmail': selectedPatient,
      'pacienteId': selectedPatient,
    };
    if (selectedPlatformFile != null) {
      final String? pdfUrl =
          await _uploadFile(selectedPlatformFile!, selectedPatient!);
      if (pdfUrl != null) {
        updatedData['pdfUrl'] = pdfUrl;
      }
    }
    await FirebaseFirestore.instance
        .collection('Exames')
        .doc(document.id)
        .update(updatedData);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteExame(DocumentSnapshot document) async {
    await FirebaseFirestore.instance
        .collection('Exames')
        .doc(document.id)
        .delete();
  }

  Future<void> _downloadOrOpenFile(String url, String rawTitle) async {
    if (kIsWeb) {
      await SecurityUtils.launchSafeHttpsUrl(context, url);
      return;
    }
    try {
      final String safeName = SecurityUtils.sanitizeFileName(
        'Exame_$rawTitle.pdf',
        fallback: 'Exame.pdf',
      );
      final Directory directory = await getApplicationDocumentsDirectory();
      final File file = File('${directory.path}${Platform.pathSeparator}$safeName');

      if (file.parent.path != directory.path) {
        throw Exception('Caminho de ficheiro inválido.');
      }

      final Reference ref = FirebaseStorage.instance.refFromURL(url);
      await ref.writeToFile(file);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exame guardado como $safeName')),
        );
      }
    } catch (e) {
      debugPrint('Erro no download do exame: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível transferir o exame.')),
        );
      }
    }
  }

  Stream<QuerySnapshot>? _buildScopedStream() {
    final String? email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || userType == null) return null;

    if (userType == 'Medico') {
      return FirebaseFirestore.instance
          .collection('Exames')
          .where('userId', isEqualTo: email)
          .snapshots();
    } else if (userType == 'Paciente') {
      return FirebaseFirestore.instance
          .collection('Exames')
          .where('pacienteId', isEqualTo: email)
          .snapshots();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot>? stream = _buildScopedStream();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exames'),
      ),
      body: _loadingRole
          ? const Center(child: CircularProgressIndicator())
          : stream == null
              ? const Center(child: Text('Sem exames disponíveis para este perfil.'))
              : StreamBuilder<QuerySnapshot>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Erro ao carregar exames.'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final exames = snapshot.data!.docs;
                    if (exames.isEmpty) {
                      return const Center(child: Text('Nenhum exame registado.'));
                    }

                    return ListView.builder(
                      itemCount: exames.length,
                      itemBuilder: (context, index) {
                        final exame = exames[index];
                        final Map<String, dynamic> data =
                            exame.data() as Map<String, dynamic>;
                        final String pdfUrl = (data['pdfUrl'] ?? '').toString();
                        final String nome = (data['Nome'] ?? 'Exame').toString();
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 20),
                          child: ListTile(
                            title: Text(nome),
                            subtitle: Text(
                              'Data: ${(data['data'] as Timestamp?)?.toDate() ?? 'Sem data'}',
                            ),
                            trailing: userType == 'Medico'
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _showExameDialog(document: exame),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _deleteExame(exame),
                                      ),
                                    ],
                                  )
                                : const Icon(Icons.download),
                            onTap: () {
                              if (pdfUrl.isNotEmpty) {
                                _downloadOrOpenFile(pdfUrl, nome);
                              }
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: userType == 'Medico'
          ? FloatingActionButton(
              onPressed: () => _showExameDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
