import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/UserModelM.dart';
import '../../components/widgets.dart';

class HomeM extends StatefulWidget {
  final String email;

  const HomeM({
    Key? key,
    required this.email,
  }) : super(key: key);

  @override
  _HomeMState createState() => _HomeMState();
}

class _HomeMState extends State<HomeM> {
  UserModel? userModel;
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];
  String searchQuery = '';
  List<DocumentSnapshot> patients = [];
  List<DocumentSnapshot> consultations = [];
  List<DocumentSnapshot> establishments = [];
  List<DocumentSnapshot> appointments = [];
  List<String> associatedPatients = [];
  String? selectedConsultation;
  String? selectedPatient;
  String? selectedEstablishment;
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  final TextEditingController _searchController = TextEditingController();
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();
  String? editingAppointmentId;
  String? personalEmail;

  @override
  void initState() {
    super.initState();
    _initialize();
    _setupFirebaseMessaging();
    _listenToNotifications();
    _listenToAppointments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _setupFirebaseMessaging() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (mounted) {
        setState(() {
          _notifications.add({
            'title': message.notification?.title ?? 'Sem título',
            'body': message.notification?.body ?? 'Sem mensagem',
            'timestamp': DateTime.now(),
            'data': message.data,
          });
          _notifications
              .sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
        });
      }
    });
  }

  void _listenToNotifications() {
    FirebaseFirestore.instance
        .collection('notifications')
        .where('to', isEqualTo: widget.email)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _notifications = snapshot.docs
              .map((doc) => {
                    'title': doc['title'] as String? ?? 'Sem título',
                    'body': doc['body'] as String? ?? 'Sem mensagem',
                    'timestamp': (doc['timestamp'] as Timestamp).toDate(),
                    'data': doc['data'] as Map<String, dynamic>? ?? {},
                    'notificationId': doc.id,
                  })
              .toList();
          _notifications
              .sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
        });
      }
    });
  }

  Future<void> _initialize() async {
    await _fetchUserDetails();
    await _fetchNotifications();
    await _fetchPatients();
    await _fetchEstablishments();
    await _fetchAssociatedPatients();
    await _fetchConsultationsByCargo();
    await _fetchAppointments();
    _listenToAppointments();
    _listenToAssociatedPatients();
    _listenToEstablishments();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _listenToAppointments() {
    FirebaseFirestore.instance
        .collection('Consulta')
        .where('medicoEmail', isEqualTo: widget.email)
        .where('data', isGreaterThan: Timestamp.now())
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          appointments = snapshot.docs;
        });
      }
    });
  }

  Future<void> _fetchAppointments() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Consulta')
          .where('medicoEmail', isEqualTo: widget.email)
          .where('data', isGreaterThan: Timestamp.now())
          .get();
      if (mounted) {
        setState(() {
          appointments = snapshot.docs;
        });
      }
    } catch (e) {
      print("Error fetching appointments: $e");
    }
  }

  Future<void> _fetchUserDetails() async {
    try {
      UserModel user = await UserModel.getUserModel(widget.email);
      if (mounted) {
        setState(() {
          userModel = user;
          personalEmail = user.emailPessoal;
        });
      }
    } catch (e) {
      print("Error fetching user details: $e");
    }
  }

  void _clearFieldsAfterCreation() {
    setState(() {
      selectedConsultation = null;
      selectedPatient = null;
      selectedEstablishment = null;
      selectedDate = null;
      selectedTime = null;
      _searchController.clear();
    });
  }

  Future<void> _fetchNotifications() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('to', isEqualTo: widget.email)
          .get();
      if (mounted) {
        setState(() {
          _notifications = snapshot.docs
              .map((doc) => {
                    'title': doc['title'] as String? ?? 'Sem título',
                    'body': doc['body'] as String? ?? 'Sem mensagem',
                    'timestamp': (doc['timestamp'] as Timestamp).toDate(),
                    'data': doc['data'] as Map<String, dynamic>? ?? {},
                    'notificationId': doc.id,
                  })
              .toList();
          _notifications
              .sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
        });
      }
    } catch (e) {
      print("Error fetching notifications: $e");
      if (mounted) {
        setState(() {
          _notifications = [];
        });
      }
    }
  }

  Future<void> _fetchPatients() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('Paciente').get();
      if (mounted) {
        setState(() {
          patients =
              snapshot.docs.where((doc) => doc.id != personalEmail).toList();
        });
      }
    } catch (e) {
      print("Error fetching patients: $e");
    }
  }

  Future<void> _fetchConsultationsByCargo() async {
    try {
      DocumentSnapshot medicoSnapshot = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(widget.email)
          .get();
      if (medicoSnapshot.exists) {
        List<dynamic> cargos = medicoSnapshot['Cargos'];

        List<String> allConsultasIds = [];

        for (String cargoId in cargos) {
          DocumentSnapshot cargoDoc = await FirebaseFirestore.instance
              .collection('Cargo')
              .doc(cargoId)
              .get();
          if (cargoDoc.exists) {
            List<dynamic> consultasIds = cargoDoc['Consultas'];
            allConsultasIds.addAll(consultasIds.cast<String>());
          }
        }

        if (allConsultasIds.isNotEmpty) {
          QuerySnapshot consultasSnapshot = await FirebaseFirestore.instance
              .collection('Consultas_Cargos')
              .where(FieldPath.documentId, whereIn: allConsultasIds)
              .get();
          if (mounted) {
            setState(() {
              consultations = consultasSnapshot.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return !data.containsKey('IsActive') || data['IsActive'] == 1;
              }).toList();
            });
          }
        }
      }
    } catch (e) {
      print("Error fetching consultations by cargo: $e");
    }
  }
  void _listenToEstablishments() {
  FirebaseFirestore.instance
      .collection('Hospital')
      .where('Medicos Associados', arrayContains: widget.email)
      .snapshots()
      .listen((snapshot) {
        if (mounted) {
          setState(() {
            establishments = snapshot.docs;
          });
        }
      });
}

  Future<void> _fetchEstablishments() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Hospital')
          .where('Medicos Associados', arrayContains: widget.email)
          .get();
      if (mounted) {
        setState(() {
          establishments = snapshot.docs;
        });
      }
    } catch (e) {
      print("Error fetching establishments: $e");
    }
  }
  void _listenToAssociatedPatients() {
  FirebaseFirestore.instance
      .collection('Medico')
      .doc(widget.email)
      .snapshots()
      .listen((snapshot) {
    if (snapshot.exists && mounted) {
      setState(() {
        associatedPatients =
            List<String>.from(snapshot.data()!['pacientesassociados'] ?? []);
      });
    }
  });
}
  

  Future<void> _fetchAssociatedPatients() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(widget.email)
          .get();
      if (snapshot.exists) {
        if (mounted) {
          setState(() {
            associatedPatients =
                List<String>.from(snapshot['pacientesassociados'] ?? []);
          });
        }
      }
    } catch (e) {
      print("Error fetching associated patients: $e");
    }
  }

  Future<String> _fetchMedicoNomeProfissional() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(widget.email)
          .get();
      if (snapshot.exists && snapshot['NomeProfissional'] != null) {
        return snapshot['NomeProfissional'];
      }
    } catch (e) {
      print("Error fetching medico nome profissional: $e");
    }
    return 'Medico';
  }

  Future<void> _sendAssociationRequest(String patientEmail) async {
    try {
      QuerySnapshot existingNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('to', isEqualTo: patientEmail)
          .where('data.medicoEmail', isEqualTo: widget.email)
          .where('data.type', isEqualTo: 'association')
          .get();

      bool recentlySent = existingNotifications.docs.any((doc) {
        DateTime timestamp = (doc['timestamp'] as Timestamp).toDate();
        return DateTime.now().difference(timestamp).inHours < 24;
      });

      if (recentlySent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Um pedido de associação já foi enviado nas últimas 24 horas.')),
        );
        return;
      }

      String medicoName = await _fetchMedicoNomeProfissional();

      DocumentReference notificationRef =
          await FirebaseFirestore.instance.collection('notifications').add({
        'to': patientEmail,
        'title': 'Pedido de Associação',
        'body': 'Você recebeu um pedido de associação de $medicoName.',
        'timestamp': FieldValue.serverTimestamp(),
        'data': {
          'type': 'association',
          'medicoEmail': widget.email,
          'notificationId': '',
        },
      });

      await notificationRef.update({
        'data.notificationId': notificationRef.id,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Pedido de associação enviado para $patientEmail')),
      );
    } catch (e) {
      debugPrint("Error sending association request: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível enviar o pedido de associação.')),
      );
    }
  }

  Future<void> _dissociatePatient(String patientEmail) async {
    try {
      await FirebaseFirestore.instance
          .collection('Medico')
          .doc(widget.email)
          .update({
        'pacientesassociados': FieldValue.arrayRemove([patientEmail])
      });

      if (mounted) {
        setState(() {
          associatedPatients.remove(patientEmail);
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Paciente $patientEmail desassociado com sucesso')),
      );
    } catch (e) {
      debugPrint("Error dissociating patient: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível desassociar o paciente.')),
      );
    }
  }

  Future<void> _createAppointment() async {
    if (selectedConsultation != null &&
        selectedPatient != null &&
        selectedEstablishment != null &&
        selectedDate != null &&
        selectedTime != null) {
      if (selectedDate!.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Não é possível criar uma consulta em uma data passada')),
        );
        return;
      }

      try {
        String medicoName = await _fetchMedicoNomeProfissional();

        DateTime appointmentDateTime = DateTime(
          selectedDate!.year,
          selectedDate!.month,
          selectedDate!.day,
          selectedTime!.hour,
          selectedTime!.minute,
        );

        DocumentSnapshot hospitalSnapshot = await FirebaseFirestore.instance
            .collection('Hospital')
            .doc(selectedEstablishment)
            .get();
        String hospitalName = hospitalSnapshot['Nome'];
        String hospitalToken = hospitalSnapshot['token'];

        DocumentSnapshot patientSnapshot = await FirebaseFirestore.instance
            .collection('Paciente')
            .doc(selectedPatient)
            .get();
        String patientName =
            '${patientSnapshot['Primeiro Nome']} ${patientSnapshot['Ultimo Nome']}';
        String patientToken = patientSnapshot['token'];


        DocumentReference consultaRef =
            await FirebaseFirestore.instance.collection('Consulta').add({
          'consulta': selectedConsultation,
          'pacienteEmail': selectedPatient,
          'estabelecimento': selectedEstablishment,
          'data': appointmentDateTime,
          'medicoEmail': widget.email,
        });

        await FirebaseFirestore.instance.collection('notifications').add({
          'to': selectedPatient,
          'title': 'Nova Consulta Agendada',
          'body':
              'Você tem uma nova consulta agendada em $hospitalName com $medicoName no dia ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} às ${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'type': 'appointment',
            'consultaId': consultaRef.id,
            'medicoEmail': widget.email,
          },
        });

        await FirebaseFirestore.instance.collection('notifications').add({
          'to': selectedEstablishment,
          'title': 'Nova Consulta Agendada',
          'body':
              'O médico $medicoName agendou uma nova consulta em seu estabelecimento no dia ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} às ${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'type': 'appointment',
            'consultaId': consultaRef.id,
            'medicoEmail': widget.email,
          },
        });
        // final HttpsCallable sendNotification = FirebaseFunctions.instance.httpsCallable('sendNotification');
        //       await sendNotification.call(<String, dynamic>{
        //         'title': 'Nova Consulta Agendada',
        //         'body':
        //             'Você tem uma nova consulta agendada em $hospitalName com $medicoName no dia ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} às ${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}.',
        //         'tokens': [patientToken, hospitalToken],
        //       });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Consulta criada com sucesso')),
        );

          setState(() {
            selectedConsultation = null;
            selectedPatient = null;
            selectedEstablishment = null;
            selectedDate = null;
            selectedTime = null;
          });
        

        await _fetchAppointments();
      } catch (e) {
        debugPrint("Error creating appointment: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível criar a consulta.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Por favor, preencha todos os campos')),
      );
    }
  }

  Future<void> _updateAppointment(String appointmentId) async {
    if (selectedConsultation != null &&
        selectedPatient != null &&
        selectedEstablishment != null &&
        selectedDate != null &&
        selectedTime != null) {
      if (selectedDate!.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Não é possível atualizar uma consulta para uma data passada')),
        );
        return;
      }

      try {
        String medicoName = await _fetchMedicoNomeProfissional();

        DateTime appointmentDateTime = DateTime(
          selectedDate!.year,
          selectedDate!.month,
          selectedDate!.day,
          selectedTime!.hour,
          selectedTime!.minute,
        );

        DocumentSnapshot hospitalSnapshot = await FirebaseFirestore.instance
            .collection('Hospital')
            .doc(selectedEstablishment)
            .get();
        String hospitalName = hospitalSnapshot['Nome'];

        DocumentSnapshot patientSnapshot = await FirebaseFirestore.instance
            .collection('Paciente')
            .doc(selectedPatient)
            .get();
        String patientName =
            '${patientSnapshot['Primeiro Nome']} ${patientSnapshot['Ultimo Nome']}';

        await FirebaseFirestore.instance
            .collection('Consulta')
            .doc(appointmentId)
            .update({
          'consulta': selectedConsultation,
          'pacienteEmail': selectedPatient,
          'estabelecimento': selectedEstablishment,
          'data': appointmentDateTime,
          'medicoEmail': widget.email,
        });

        await FirebaseFirestore.instance.collection('notifications').add({
          'to': selectedPatient,
          'title': 'Consulta Atualizada',
          'body':
              'Sua consulta em $hospitalName com $medicoName foi atualizada para o dia ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} às ${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'type': 'appointment_update',
            'consultaId': appointmentId,
            'medicoEmail': widget.email,
          },
        });

        await FirebaseFirestore.instance.collection('notifications').add({
          'to': selectedEstablishment,
          'title': 'Consulta Atualizada',
          'body':
              'A consulta agendada por $medicoName foi atualizada para o dia ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} às ${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}.',
          'timestamp': FieldValue.serverTimestamp(),
          'data': {
            'type': 'appointment_update',
            'consultaId': appointmentId,
            'medicoEmail': widget.email,
          },
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Consulta atualizada com sucesso')),
        );


          setState(() {
            selectedConsultation = null;
            selectedPatient = null;
            selectedEstablishment = null;
            selectedDate = null;
            selectedTime = null;
            editingAppointmentId = null;
          });
        

        await _fetchAppointments();
      } catch (e) {
        debugPrint("Error updating appointment: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar a consulta.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Por favor, preencha todos os campos')),
      );
    }
  }

  void _fillAppointmentDetails(DocumentSnapshot appointment) {
    if (mounted) {
      setState(() {
        selectedConsultation = appointment['consulta'];
        selectedPatient = appointment['pacienteEmail'];
        selectedEstablishment = appointment['estabelecimento'];
        selectedDate = (appointment['data'] as Timestamp).toDate();
        selectedTime =
            TimeOfDay.fromDateTime((appointment['data'] as Timestamp).toDate());
        editingAppointmentId = appointment.id;
      });
    }
  }

  Future<String> _getNameFromEmail(String email, String collection) async {
    DocumentSnapshot snapshot = await FirebaseFirestore.instance
        .collection(collection)
        .doc(email)
        .get();
    if (snapshot.exists) {
      if (collection == 'Paciente') {
        return '${snapshot['Primeiro Nome']} ${snapshot['Ultimo Nome']}';
      } else if (collection == 'Hospital') {
        return snapshot['Nome'];
      }
    }
    return email;
  }

  Widget _buildPatientList() {
    final filteredPatients = patients.where((doc) {
      final fullName =
          '${doc['Primeiro Nome']} ${doc['Ultimo Nome']}'.toLowerCase();
      return fullName.contains(searchQuery.toLowerCase());
    }).toList();

    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: filteredPatients.length,
      itemBuilder: (context, index) {
        final patient = filteredPatients[index];
        final fullName =
            '${patient['Primeiro Nome']} ${patient['Ultimo Nome']}';
        final isAssociated = associatedPatients.contains(patient.id);

        return ListTile(
          title: Text(fullName),
          trailing: isAssociated
              ? ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => _dissociatePatient(patient.id),
                  child: Text('Desassociar'),
                )
              : ElevatedButton(
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: () => _sendAssociationRequest(patient.id),
                  child: Text('Associar'),
                ),
        );
      },
    );
  }

  Widget _buildNextAppointmentsSection() {
    final upcomingAppointments = appointments.where((appointment) {
      DateTime appointmentDate = (appointment['data'] as Timestamp).toDate();
      return appointmentDate.isAfter(DateTime.now());
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10.0,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Próximas Consultas",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: upcomingAppointments.length,
            itemBuilder: (context, index) {
              final appointment = upcomingAppointments[index];
              return FutureBuilder<List<String>>(
                future: Future.wait([
                  _getNameFromEmail(appointment['pacienteEmail'], 'Paciente'),
                  _getNameFromEmail(appointment['estabelecimento'], 'Hospital')
                ]),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return ListTile(
                      title: Text('Loading...'),
                    );
                  }
                  final patientName = snapshot.data![0];
                  final hospitalName = snapshot.data![1];
                  return ListTile(
                    title: Text(appointment['consulta']),
                    subtitle: Text(
                      'Paciente: $patientName\n'
                      'Estabelecimento: $hospitalName\n'
                      'Data: ${(appointment['data'] as Timestamp).toDate().day}/${(appointment['data'] as Timestamp).toDate().month}/${(appointment['data'] as Timestamp).toDate().year} '
                      'Hora: ${(appointment['data'] as Timestamp).toDate().hour.toString().padLeft(2, '0')}:${(appointment['data'] as Timestamp).toDate().minute.toString().padLeft(2, '0')}',
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentSection() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10.0,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            editingAppointmentId == null ? "Criar Consulta" : "Editar Consulta",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          DropdownButton<String>(
            value: selectedConsultation,
            hint: Text('Consulta'),
            items: consultations.map((doc) {
              return DropdownMenuItem<String>(
                value: doc.id,
                child: Text(doc['ConsultaNome']),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedConsultation = value;
              });
            },
          ),
          SizedBox(height: 10),
          DropdownButton<String>(
            value: selectedPatient,
            hint: Text('Paciente'),
            items: patients
                .where((doc) => associatedPatients.contains(doc.id))
                .map((doc) {
              return DropdownMenuItem<String>(
                value: doc.id,
                child: Text('${doc['Primeiro Nome']} ${doc['Ultimo Nome']}'),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedPatient = value;
              });
            },
          ),
          SizedBox(height: 10),
          DropdownButton<String>(
            value: selectedEstablishment,
            hint: Text('Estabelecimento de Saúde'),
            items: establishments.map((doc) {
              return DropdownMenuItem<String>(
                value: doc.id,
                child: Text(doc['Nome']),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedEstablishment = value;
              });
            },
          ),
          SizedBox(height: 10),
          ListTile(
            title: Text(selectedDate == null
                ? 'Selecione a Data'
                : 'Data: ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'),
            trailing: Icon(Icons.calendar_today),
            onTap: () async {
              DateTime? date = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime(2100),
              );
              if (date != null) {
                setState(() {
                  selectedDate = date;
                });
              }
            },
          ),
          ListTile(
            title: Text(selectedTime == null
                ? 'Selecione o Horário'
                : 'Horário: ${selectedTime!.hour}:${selectedTime!.minute}'),
            trailing: Icon(Icons.access_time),
            onTap: () async {
              TimeOfDay? time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.now(),
              );
              if (time != null) {
                setState(() {
                  selectedTime = time;
                });
              }
            },
          ),
          SizedBox(height: 10),
          Center(
            child: ElevatedButton(
              onPressed: editingAppointmentId == null
                  ? _createAppointment
                  : () => _updateAppointment(editingAppointmentId!),
              child: Text(editingAppointmentId == null
                  ? 'Criar Consulta'
                  : 'Atualizar Consulta'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssociationSection() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10.0,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Associar a um Paciente",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              labelText: 'Pesquisar Paciente',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 10),
          _buildPatientList(),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10.0,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          TableCalendar(
            locale: 'pt_PT',
            focusedDay: focusedDay,
            firstDay: DateTime(2020),
            lastDay: DateTime(2100),
            selectedDayPredicate: (day) {
              return isSameDay(selectedDay, day);
            },
            onDaySelected: (selectedDay, focusedDay) {
              if (mounted) {
                setState(() {
                  this.selectedDay = selectedDay;
                  this.focusedDay = focusedDay;
                });
              }
            },
            eventLoader: (day) {
              return appointments.where((appointment) {
                DateTime appointmentDate =
                    (appointment['data'] as Timestamp).toDate();
                return isSameDay(appointmentDate, day);
              }).toList();
            },
            calendarStyle: CalendarStyle(
              markersMaxCount: 1,
              todayDecoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: const Color.fromARGB(255, 0, 90, 163),
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.fromARGB(255, 255, 0, 0),
              ),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
            ),
          ),
          SizedBox(height: 10),
          _buildSelectedDayAppointments(),
        ],
      ),
    );
  }

  Widget _buildSelectedDayAppointments() {
    final selectedDayAppointments = appointments.where((appointment) {
      DateTime appointmentDate = (appointment['data'] as Timestamp).toDate();
      return isSameDay(appointmentDate, selectedDay);
    }).toList();

    if (selectedDayAppointments.isEmpty) {
      return Text("Nenhuma consulta marcada para este dia.");
    }

    return Column(
      children: selectedDayAppointments.map((appointment) {
        return FutureBuilder<List<String>>(
          future: Future.wait([
            _getNameFromEmail(appointment['pacienteEmail'], 'Paciente'),
            _getNameFromEmail(appointment['estabelecimento'], 'Hospital')
          ]),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return ListTile(
                title: Text('Loading...'),
              );
            }
            final patientName = snapshot.data![0];
            final hospitalName = snapshot.data![1];
            return ListTile(
              title: Text(appointment['consulta']),
              subtitle: Text(
                'Paciente: $patientName\n'
                'Estabelecimento: $hospitalName\n'
                'Hora: ${(appointment['data'] as Timestamp).toDate().hour.toString().padLeft(2, '0')}:${(appointment['data'] as Timestamp).toDate().minute.toString().padLeft(2, '0')}',
              ),
              trailing: IconButton(
                icon: Icon(Icons.edit),
                onPressed: () => _fillAppointmentDetails(appointment),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  void _showNotifications() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Notificações"),
              IconButton(
                icon: Icon(Icons.close),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
          content: _notifications.isEmpty
              ? Text("Nenhuma notificação")
              : SizedBox(
                  height: 400,
                  width: 300,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      String displayTime;
                      DateTime now = DateTime.now();
                      DateTime timestamp = notification['timestamp'];
                      if (now.difference(timestamp).inDays == 0) {
                        displayTime =
                            '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
                      } else {
                        displayTime =
                            '${timestamp.day}/${timestamp.month}/${timestamp.year}';
                      }

                      bool isAssociation = notification['data'] != null &&
                          notification['data']['type'] == 'association';

                      return ListTile(
                        title: Text(notification['title'],
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(notification['body']),
                            if (isAssociation)
                              Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                      _handleAccept(notification['data']);
                                    },
                                    child: Text('Aceitar'),
                                  ),
                                  SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () {
                                      _handleReject(notification['data']);
                                    },
                                    child: Text('Recusar'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        trailing: Text(displayTime),
                      );
                    },
                  ),
                ),
          actions: <Widget>[
            TextButton(
              child: Text("OK"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleAccept(Map<String, dynamic> data) async {
    try {
      await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(data['hospitalEmail'])
          .update({
        'Medicos Associados': FieldValue.arrayUnion([widget.email]),
      });

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(data['notificationId'])
          .delete();

      await FirebaseFirestore.instance.collection('notifications').add({
        'to': data['hospitalEmail'],
        'title': 'Associação Aceita',
        'body': 'O médico ${data['medicoEmail']} aceitou a associação.',
        'timestamp': FieldValue.serverTimestamp(),
        'data': {
          'type': 'confirmation',
          'hospitalEmail': data['hospitalEmail'],
          'medicoEmail': data['medicoEmail'],
        },
      });

      await FirebaseFirestore.instance
          .collection('Medico')
          .doc(widget.email)
          .update({
        'Estabelecimentos de Saúde':
            FieldValue.arrayUnion([data['hospitalEmail']]),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Associação aceita com sucesso.')),
      );

      await _fetchAssociatedPatients();
    } catch (e) {
      debugPrint("Error accepting association: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível aceitar a associação.')),
      );
    }
  }

  Future<void> _handleReject(Map<String, dynamic> data) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(data['notificationId'])
          .delete();

      await FirebaseFirestore.instance.collection('notifications').add({
        'to': data['hospitalEmail'],
        'title': 'Associação Recusada',
        'body': 'O médico ${data['medicoEmail']} recusou a associação.',
        'timestamp': FieldValue.serverTimestamp(),
        'data': {
          'type': 'confirmation',
          'hospitalEmail': data['hospitalEmail'],
          'medicoEmail': data['medicoEmail'],
        },
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Associação recusada.')),
      );
    } catch (e) {
      debugPrint("Error rejecting association: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível recusar a associação.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(0, 227, 242, 253),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: FutureBuilder<String>(
                          future: _fetchMedicoNomeProfissional(),
                          builder: (context, snapshot) {
                            return Text(
                              'Bem-vindo, ${snapshot.data ?? 'Doutor'}',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold),
                            );
                          },
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.notifications),
                        onPressed: _showNotifications,
                      ),
                    ],
                  ),
                  _buildNextAppointmentsSection(),
                  _buildAssociationSection(),
                  _buildAppointmentSection(),
                  SizedBox(height: 20),
                  _buildCalendar(),
                ],
              ),
            ),
    );
  }
}
