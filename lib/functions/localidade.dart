import 'package:geocoding/geocoding.dart';

Future<bool> _validateLocalidade(String localidade) async {
  try {
    List<Location> locations = await locationFromAddress(localidade);
    return locations.isNotEmpty;
  } catch (e) {
    return false;
  }
}
