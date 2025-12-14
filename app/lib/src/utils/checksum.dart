import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

String computeChecksum(Uint8List data) {
  final hash = sha256.convert(data);
  return hash.toString();
}
