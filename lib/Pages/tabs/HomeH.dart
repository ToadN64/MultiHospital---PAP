import 'package:dr_amigo/Models/UserModelH.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../components/widgets.dart';

class HomeH extends StatefulWidget {
  final String email;

  const HomeH({
    Key? key,
    required this.email,
  }) : super(key: key);

  @override
  _HomeHState createState() => _HomeHState();
}

class _HomeHState extends State<HomeH> {
  HospitalModel? hospitalModel;
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];
  String searchQuery = '';
  List<DocumentSnapshot> doctors = [];
  List<String> associatedDoctors = [];
  List<DocumentSnapshot> appointments = [];
  final TextEditingController _searchController = TextEditingController();
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initialize();
    _setupFirebaseMessaging();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _setupFirebaseMessaging() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      setState(() {
        _notifications.add({
          'title': message.notification?.title ?? 'Sem título',
          'body': message.notification?.body ?? 'Sem mensagem',
          'timestamp': DateTime.now(),
          'data': message.data,
        });
        _notifications.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
      });
    });
  }

  Future<void> _initialize() async {
    await _fetchHospitalDetails();
    await _fetchNotifications();
    await _fetchDoctors();
     _fetchAssociatedDoctors();
    await _fetchAppointments();
    _listenToAppointments();
    _listenToNotifications();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _fetchHospitalDetails() async {
    try {
      HospitalModel hospital =
          await HospitalModel.getHospitalModel(widget.email);
      setState(() {
        hospitalModel = hospital;
      });
    } catch (e) {
      print("Error fetching hospital details: $e");
    }
  }

  Future<void> _fetchNotifications() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('to', isEqualTo: widget.email)
          .get();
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
        _notifications.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
      });
    } catch (e) {
      print("Error fetching notifications: $e");
      setState(() {
        _notifications = [];
      });
    }
  }

  void _listenToAppointments() {
    FirebaseFirestore.instance
        .collection('Consulta')
        .where('estabelecimento', isEqualTo: widget.email)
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

  void _listenToNotifications() {
    FirebaseFirestore.instance
        .collection('notifications')
        .where('to', isEqualTo: widget.email)
        .snapshots()
        .listen((snapshot) {
      setState(() {
        _notifications = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'title': data['title'] ?? 'Sem título',
            'body': data['body'] ?? 'Sem mensagem',
            'timestamp': data['timestamp'] != null
                ? (data['timestamp'] as Timestamp).toDate()
                : DateTime.now(),
            'data': data['data'] ?? {},
          };
        }).toList();
        _notifications.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
      });
    });
  }

  Future<void> _fetchDoctors() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('Medico').get();
      setState(() {
        doctors = snapshot.docs;
      });
    } catch (e) {
      print("Error fetching doctors: $e");
    }
  }

void _fetchAssociatedDoctors() {
  FirebaseFirestore.instance
      .collection('Hospital')
      .doc(widget.email)
      .snapshots()
      .listen((snapshot) {
    if (snapshot.exists) {
      setState(() {
        associatedDoctors =
            List<String>.from(snapshot.data()?['Medicos Associados'] ?? []);
      });
    }
  }).onError((error) {
    print("Error fetching associated doctors: $error");
  });
}

  Future<void> _fetchAppointments() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Consulta')
          .where('estabelecimento', isEqualTo: widget.email)
          .where('data', isGreaterThan: Timestamp.now())
          .get();
      setState(() {
        appointments = snapshot.docs;
      });
    } catch (e) {
      print("Error fetching appointments: $e");
    }
  }

  Future<void> _sendAssociationRequest(String doctorEmail) async {
    try {
      if (hospitalModel == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Detalhes do hospital não carregados.')),
        );
        return;
      }

      QuerySnapshot existingNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('to', isEqualTo: doctorEmail)
          .where('data.hospitalEmail', isEqualTo: widget.email)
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

      DocumentReference notificationRef =
          await FirebaseFirestore.instance.collection('notifications').add({
        'to': doctorEmail,
        'title': 'Pedido de Associação',
        'body':
            'Você recebeu um pedido de associação de ${hospitalModel?.nome}.',
        'timestamp': FieldValue.serverTimestamp(),
        'data': {
          'type': 'association',
          'hospitalEmail': widget.email,
          'medicoEmail': doctorEmail,
          'notificationId': '',
        },
      });

      await notificationRef.update({
        'data.notificationId': notificationRef.id,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Pedido de associação enviado para $doctorEmail')),
      );
    } catch (e) {
      debugPrint("Error sending association request: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível enviar o pedido de associação.')),
      );
    }
  }

  Future<void> _dissociateDoctor(String doctorEmail) async {
    try {
      await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(widget.email)
          .update({
        'Medicos Associados': FieldValue.arrayRemove([doctorEmail])
      });

      setState(() {
        associatedDoctors.remove(doctorEmail);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Médico $doctorEmail desassociado com sucesso')),
      );
    } catch (e) {
      debugPrint("Error dissociating doctor: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível desassociar o médico.')),
      );
    }
  }

  Widget _buildDoctorList() {
    final filteredDoctors = doctors.where((doc) {
      final fullName = '${doc['NomeProfissional']}'.toLowerCase();
      return fullName.contains(searchQuery.toLowerCase());
    }).toList();

    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemCount: filteredDoctors.length,
      itemBuilder: (context, index) {
        final doctor = filteredDoctors[index];
        final fullName = doctor['NomeProfissional'];
        final isAssociated = associatedDoctors.contains(doctor.id);

        return ListTile(
          title: Text(fullName),
          trailing: isAssociated
              ? ElevatedButton(
                  onPressed: () => _dissociateDoctor(doctor.id),
                  child: Text('Desassociar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, // Set the button color to red
                  ),
                )
              : ElevatedButton(
                  onPressed: () => _sendAssociationRequest(doctor.id),
                  child: Text('Associar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Colors.green, // Set the button color to green
                  ),
                ),
        );
      },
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
            "Associar a um Médico",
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
              labelText: 'Pesquisar Médico',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 10),
          _buildDoctorList(),
        ],
      ),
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
      DocumentSnapshot medicoDoc = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(data['medicoEmail'])
          .get();
      if (!medicoDoc.exists) {
        throw Exception("Médico não encontrado");
      }

      await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(data['hospitalEmail'])
          .update({
        'Medicos Associados': FieldValue.arrayUnion([data['medicoEmail']]),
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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Associação aceita com sucesso.')),
      );

       _fetchAssociatedDoctors();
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

  Widget _buildNextAppointmentsSection() {
    final upcomingAppointments = appointments.where((appointment) {
      DateTime appointmentDate = (appointment['data'] as Timestamp).toDate();
      return appointmentDate.isAfter(DateTime.now()) &&
          appointment['estabelecimento'] == widget.email;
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
                  _getNameFromEmail(appointment['medicoEmail'], 'Medico')
                ]),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return ListTile(
                      title: Text('Loading...'),
                    );
                  }
                  final patientName = snapshot.data![0];
                  final doctorName = snapshot.data![1];
                  return ListTile(
                    title: Text(appointment['consulta']),
                    subtitle: Text(
                      'Paciente: $patientName\n'
                      'Médico: $doctorName\n'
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

  Future<String> _getNameFromEmail(String email, String collection) async {
    DocumentSnapshot snapshot = await FirebaseFirestore.instance
        .collection(collection)
        .doc(email)
        .get();
    if (snapshot.exists) {
      if (collection == 'Paciente') {
        return '${snapshot['Primeiro Nome']} ${snapshot['Ultimo Nome']}';
      } else if (collection == 'Medico') {
        return snapshot['NomeProfissional'];
      }
    }
    return email; // Return the email if no name is found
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
              setState(() {
                this.selectedDay = selectedDay;
                this.focusedDay = focusedDay;
              });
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
      return isSameDay(appointmentDate, selectedDay) &&
          appointment['estabelecimento'] == widget.email;
    }).toList();

    if (selectedDayAppointments.isEmpty) {
      return Text("Nenhuma consulta marcada para este dia.");
    }

    return Column(
      children: selectedDayAppointments.map((appointment) {
        return FutureBuilder<List<String>>(
          future: Future.wait([
            _getNameFromEmail(appointment['pacienteEmail'], 'Paciente'),
            _getNameFromEmail(appointment['medicoEmail'], 'Medico')
          ]),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return ListTile(
                title: Text('Loading...'),
              );
            }
            final patientName = snapshot.data![0];
            final doctorName = snapshot.data![1];
            return ListTile(
              title: Text(appointment['consulta']),
              subtitle: Text(
                'Paciente: $patientName\n'
                'Médico: $doctorName\n'
                'Hora: ${(appointment['data'] as Timestamp).toDate().hour.toString().padLeft(2, '0')}:${(appointment['data'] as Timestamp).toDate().minute.toString().padLeft(2, '0')}',
              ),
            );
          },
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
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
                        child: Container(
                          padding: const EdgeInsets.all(8.0),
                          margin: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(
                            'Bem-vindo, ${hospitalModel?.nome ?? 'Hospital'}',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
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
                  SizedBox(height: 20),
                  _buildCalendar(),
                ],
              ),
            ),
    );
  }
}
