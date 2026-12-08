import 'dart:math' as math;
import 'package:intl/intl.dart';

String timeAgo(DateTime? t) {
  if (t == null) return 'Just now';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} hr ago';
  return DateFormat('d MMM yyyy').format(t);
}

String fmtDateTime(DateTime? t) =>
    t == null ? '-' : DateFormat('d MMM yyyy, HH:mm').format(t);
String fmtShort(DateTime? t) =>
    t == null ? '' : DateFormat('d MMM, HH:mm').format(t);
String fmtLong(DateTime? t) =>
    t == null ? '-' : DateFormat('d MMMM yyyy').format(t);

/// Haversine distance in kilometres.
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Open Location Code (Plus Code), 11 digits, with the 4-char area prefix
/// removed, e.g. "F68X+4HP".
String shortPlusCode(double lat, double lng) {
  const alphabet = '23456789CFGHJMPQRVWX';
  var latV = lat.clamp(-90.0, 89.999999) + 90;
  var lngV = lng;
  while (lngV < -180) { lngV += 360; }
  while (lngV >= 180) { lngV -= 360; }
  lngV += 180;
  final sb = StringBuffer();
  var res = 20.0;
  for (var i = 0; i < 5; i++) {
    final a = (latV / res).floor().clamp(0, 19);
    final b = (lngV / res).floor().clamp(0, 19);
    sb.write(alphabet[a]);
    sb.write(alphabet[b]);
    latV -= a * res;
    lngV -= b * res;
    res /= 20;
    if (i == 3) sb.write('+');
  }
  final row = (latV / (0.000125 / 5)).floor().clamp(0, 4);
  final col = (lngV / (0.000125 / 4)).floor().clamp(0, 3);
  sb.write(alphabet[row * 4 + col]);
  return sb.toString().substring(4);
}
