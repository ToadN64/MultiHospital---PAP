import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/UserModel.dart';
import '../../components/widgets.dart';

class UserHome extends StatefulWidget {
  final String email;

  const UserHome({
    Key? key,
    required this.email,
  }) : super(key: key);

  @override
  _UserHomeState createState() => _UserHomeState();
}

class _UserHomeState extends State<UserHome> {
  bool isPhone = false;
  UserModel? userModel;
  GoogleMapController? _mapController;
  Position? _currentPosition;
  String _placeType = 'hospital';
  Set<Marker> _markers = {};
  bool _isLoading = true;
  bool _locationPermissionGranted = false;
  String? _selectedPlaceId;
  Timer? _deselectTimer;
  bool _isMapInteractable = false;

  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  List<Map<String, dynamic>> _notifications = [];
  List<DocumentSnapshot> appointments = [];
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  static const String _envMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const String _placesProxyBaseUrl = String.fromEnvironment(
    'PLACES_PROXY_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );

  String get _resolvedMapsApiKey {
    if (_envMapsApiKey.isNotEmpty) return _envMapsApiKey;
    if (dotenv.isInitialized) {
      return dotenv.maybeGet('GOOGLE_MAPS_API_KEY') ?? '';
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _initialize();
    _setupFirebaseMessaging();
    _initializeNotifications();
    _fetchNotifications();
    _listenToNotifications();
    _fetchAppointments();
    _listenToAppointments();
  }

  Future<void> _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  void _listenToAppointments() {
    FirebaseFirestore.instance
        .collection('Consulta')
        .where('pacienteEmail', isEqualTo: widget.email)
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

  Future<void> _setupFirebaseMessaging() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'default_channel_id',
              'Default Notifications',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
        setState(() {
          _notifications.add({
            'title': notification.title ?? 'Sem título',
            'body': notification.body ?? 'Sem mensagem',
            'timestamp': DateTime.now(),
            'data': message.data
          });
        });
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _showNotifications();
    });
  }

  Future<void> _initialize() async {
    if (!kIsWeb) {
      await _requestPermissions();
    }
    await _checkDeviceType();
    await _fetchUserDetails();
    await _getCurrentLocation();
  }

  Future<void> _requestPermissions() async {
    if (!kIsWeb) {
      var status = await Permission.location.request();

      if (status.isGranted) {
        setState(() {
          _locationPermissionGranted = true;
        });
      } else {
        setState(() {
          _locationPermissionGranted = false;
        });
      }
    }
  }

  Future<void> _checkDeviceType() async {
    if (!kIsWeb) {
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      var androidInfo = await deviceInfo.androidInfo;
      setState(() {
        isPhone = androidInfo.isPhysicalDevice!;
      });
    } else {
      setState(() {
        isPhone = false;
      });
    }
  }

  Future<void> _fetchUserDetails() async {
    try {
      UserModel user = await UserModel.getUserModel(widget.email);
      setState(() {
        userModel = user;
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching user details: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    if (_locationPermissionGranted || kIsWeb) {
      try {
        _currentPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          ),
        );
        _addUserLocationMarker();
        await _fetchNearbyPlaces();
      } catch (e) {
        print("Error getting current location: $e");
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
      });
      _showLocationPermissionDeniedDialog();
    }
  }

  void _addUserLocationMarker() {
    if (_currentPosition != null) {
      final marker = Marker(
        markerId: MarkerId('user_location'),
        position:
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: InfoWindow(title: 'Você está aqui'),
      );
      setState(() {
        _markers.add(marker);
      });
    }
  }

  Future<void> _fetchNearbyPlaces() async {
    if (_currentPosition == null) return;

    final String keyword = _placeType;
    Uri requestUri;

    if (kIsWeb) {
      requestUri = Uri.parse('$_placesProxyBaseUrl/api/places/nearby').replace(
        queryParameters: {
          'lat': _currentPosition!.latitude.toString(),
          'lng': _currentPosition!.longitude.toString(),
          'keyword': keyword,
        },
      );
    } else {
      final String apiKey = _resolvedMapsApiKey;
      if (apiKey.isEmpty) {
        debugPrint('GOOGLE_MAPS_API_KEY não configurada via --dart-define.');
        return;
      }
      requestUri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/nearbysearch/json',
        {
          'location':
              '${_currentPosition!.latitude},${_currentPosition!.longitude}',
          'radius': '5000',
          'keyword': keyword,
          'key': apiKey,
        },
      );
    }

    try {
      final response = await http.get(requestUri);
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['status'] == 'OK') {
          final places = result['results'] as List;
          List<Marker> markers = [];

          for (var place in places) {
            markers.add(Marker(
              markerId: MarkerId(place['place_id']),
              position: LatLng(
                place['geometry']['location']['lat'],
                place['geometry']['location']['lng'],
              ),
              infoWindow: InfoWindow(
                title: place['name'],
                snippet: place['vicinity'],
                onTap: () {
                  _selectPlace(place['place_id']);
                },
              ),
              onTap: () {
                _selectPlace(place['place_id']);
              },
            ));
          }

          setState(() {
            _markers.removeWhere(
                (marker) => marker.markerId.value != 'user_location');
            _markers.addAll(markers);
          });
        } else {
          print('Error fetching places: ${result['status']}');
        }
      } else {
        print('Error fetching places: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching places: $e');
    }
  }

  void _selectPlace(String placeId) {
    setState(() {
      _selectedPlaceId = placeId;
    });
    _resetDeselectTimer();
  }

  void _resetDeselectTimer() {
    _deselectTimer?.cancel();
    _deselectTimer = Timer(Duration(seconds: 5), () {
      setState(() {
        _selectedPlaceId = null;
      });
    });
  }

  Future<String?> _fetchPlaceDetails(String placeId) async {
    Uri requestUri;
    if (kIsWeb) {
      requestUri = Uri.parse('$_placesProxyBaseUrl/api/places/details').replace(
        queryParameters: {'placeId': placeId},
      );
    } else {
      final String apiKey = _resolvedMapsApiKey;
      if (apiKey.isEmpty) return null;
      requestUri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/details/json',
        {
          'place_id': placeId,
          'fields': 'formatted_phone_number',
          'key': apiKey,
        },
      );
    }

    try {
      final response = await http.get(requestUri);
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['status'] == 'OK') {
          return result['result']['formatted_phone_number'];
        } else {
          print('Error fetching place details: ${result['status']}');
        }
      } else {
        print('Error fetching place details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching place details: $e');
    }
    return null;
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    await launchUrl(launchUri);
  }

  Future<void> _callNearestPlace() async {
    if (_selectedPlaceId != null) {
      String? phoneNumber = await _fetchPlaceDetails(_selectedPlaceId!);
      if (phoneNumber != null) {
        _makePhoneCall(phoneNumber);
        return;
      }
    }
    _makePhoneCall('808242424');
  }

  void _onPlaceTypeChanged(String? value) {
    setState(() {
      _placeType = value!;
      _fetchNearbyPlaces();
      _selectedPlaceId = null;
      _deselectTimer?.cancel();
    });
  }

  void _showLocationPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Permissão de Localização Negada"),
          content: Text(
              "Por favor, conceda permissão de localização nas configurações para usar este recurso."),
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

  Future<void> _fetchNotifications() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('to', isEqualTo: widget.email)
          .get();
      setState(() {
        _notifications = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          return {
            'title': data?.containsKey('title') == true
                ? data!['title'] as String? ?? 'Sem título'
                : 'Sem título',
            'body': data?.containsKey('body') == true
                ? data!['body'] as String? ?? 'Sem mensagem'
                : 'Sem mensagem',
            'timestamp': data?.containsKey('timestamp') == true
                ? (data!['timestamp'] as Timestamp).toDate()
                : DateTime.now(),
            'data': data?.containsKey('data') == true ? data!['data'] : {},
          };
        }).toList();
        _notifications.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
      });
    } catch (e) {
      print("Error fetching notifications: $e");
      setState(() {
        _notifications = [];
      });
    }
  }

  Future<void> _fetchAppointments() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Consulta')
          .where('pacienteEmail', isEqualTo: widget.email)
          .where('data', isGreaterThan: Timestamp.now())
          .get();
      setState(() {
        appointments = snapshot.docs;
      });
    } catch (e) {
      print("Error fetching appointments: $e");
    }
  }

  Future<void> _handleAccept(Map<String, dynamic> data) async {
    try {
      String medicoEmail = data['medicoEmail'];
      String pacienteEmail = widget.email;

      await FirebaseFirestore.instance
          .collection('Medico')
          .doc(medicoEmail)
          .update({
        'pacientesassociados': FieldValue.arrayUnion([pacienteEmail])
      });

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(data['notificationId'])
          .delete();

      _showResultPopup(true, "Associação aceita com sucesso!");
    } catch (e) {
      print("Error accepting association: $e");
      _showResultPopup(false, "Falha ao aceitar associação. Tente novamente.");
    }
  }

  Future<void> _handleReject(Map<String, dynamic> data) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(data['notificationId'])
          .delete();

      _showResultPopup(true, "Associação rejeitada com sucesso!");
    } catch (e) {
      print("Error rejecting association: $e");
      _showResultPopup(false, "Falha ao rejeitar associação. Tente novamente.");
    }
  }

  void _showResultPopup(bool success, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(success ? "Sucesso" : "Erro"),
          content: Text(message),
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
              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('Medico')
                    .doc(appointment['medicoEmail'])
                    .get(),
                builder: (context, medicoSnapshot) {
                  if (!medicoSnapshot.hasData) {
                    return CircularProgressIndicator();
                  }
                  final medicoData =
                      medicoSnapshot.data!.data() as Map<String, dynamic>?;
                  final medicoName = medicoData != null
                      ? medicoData['NomeProfissional']
                      : 'Desconhecido';
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('Hospital')
                        .doc(appointment['estabelecimento'])
                        .get(),
                    builder: (context, hospitalSnapshot) {
                      if (!hospitalSnapshot.hasData) {
                        return CircularProgressIndicator();
                      }
                      final hospitalData = hospitalSnapshot.data!.data()
                          as Map<String, dynamic>?;
                      final hospitalName = hospitalData != null
                          ? hospitalData['Nome']
                          : 'Desconhecido';
                      return ListTile(
                        title: Text(appointment['consulta']),
                        subtitle: Text(
                            'Médico: $medicoName\nEstabelecimento: $hospitalName\nData: ${(appointment['data'] as Timestamp).toDate().day}/${(appointment['data'] as Timestamp).toDate().month}/${(appointment['data'] as Timestamp).toDate().year} Hora: ${(appointment['data'] as Timestamp).toDate().hour}:${(appointment['data'] as Timestamp).toDate().minute.toString().padLeft(2, '0')}'),
                      );
                    },
                  );
                },
              );
            },
          ),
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
      return isSameDay(appointmentDate, selectedDay);
    }).toList();

    if (selectedDayAppointments.isEmpty) {
      return Text("Nenhuma consulta marcada para este dia.");
    }

    return Column(
      children: selectedDayAppointments.map((appointment) {
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('Medico')
              .doc(appointment['medicoEmail'])
              .get(),
          builder: (context, medicoSnapshot) {
            if (!medicoSnapshot.hasData) {
              return CircularProgressIndicator();
            }
            final medicoData =
                medicoSnapshot.data!.data() as Map<String, dynamic>?;
            final medicoName = medicoData != null
                ? medicoData['NomeProfissional']
                : 'Desconhecido';
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('Hospital')
                  .doc(appointment['estabelecimento'])
                  .get(),
              builder: (context, hospitalSnapshot) {
                if (!hospitalSnapshot.hasData) {
                  return CircularProgressIndicator();
                }
                final hospitalData =
                    hospitalSnapshot.data!.data() as Map<String, dynamic>?;
                final hospitalName = hospitalData != null
                    ? hospitalData['Nome']
                    : 'Desconhecido';
                return ListTile(
                  title: Text(appointment['consulta']),
                  subtitle: Text(
                      'Médico: $medicoName\nEstabelecimento: $hospitalName\nHora: ${(appointment['data'] as Timestamp).toDate().hour}:${(appointment['data'] as Timestamp).toDate().minute.toString().padLeft(2, '0')}'),
                );
              },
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
                                Wrap(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {
                                        _handleAccept(notification['data']);
                                        Navigator.of(context).pop();
                                      },
                                      child: Text('Aceitar'),
                                    ),
                                    SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () {
                                        _handleReject(notification['data']);
                                        Navigator.of(context).pop();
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
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _callNearestPlace,
        backgroundColor: Colors.red,
        child: Icon(Icons.call),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(Icons.notifications),
                    onPressed: _showNotifications,
                  ),
                ],
              ),
              Text(
                userModel != null
                    ? "Olá ${userModel!.Username}"
                    : "Carregando...",
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              _buildNextAppointmentsSection(),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Filtros",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 10),
                      DropdownButton<String>(
                        value: _placeType,
                        items: [
                          DropdownMenuItem(
                            value: 'hospital',
                            child: Text('Hospitais'),
                          ),
                          DropdownMenuItem(
                            value: 'clinics',
                            child: Text('Clínicas'),
                          ),
                          DropdownMenuItem(
                            value: 'health_center',
                            child: Text('Centros de Saúde'),
                          ),
                          DropdownMenuItem(
                            value: 'pharmacy',
                            child: Text('Farmácias'),
                          ),
                        ],
                        onChanged: _onPlaceTypeChanged,
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 20),
              Container(
                height: MediaQuery.of(context).size.height / 2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: _isLoading
                    ? Center(child: CircularProgressIndicator())
                    : _currentPosition != null
                        ? GoogleMap(
                            onMapCreated: (controller) =>
                                _mapController = controller,
                            initialCameraPosition: CameraPosition(
                              target: LatLng(
                                _currentPosition!.latitude,
                                _currentPosition!.longitude,
                              ),
                              zoom: 15,
                            ),
                            markers: _markers,
                            myLocationEnabled: true,
                            zoomControlsEnabled: true,
                            myLocationButtonEnabled: true,
                            mapType: MapType.normal,
                            onTap: (LatLng location) {},
                          )
                        : Center(child: Text('Localização não encontrada')),
              ),
              SizedBox(height: 20),
              _buildCalendar(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _deselectTimer?.cancel();
    super.dispose();
  }
}
