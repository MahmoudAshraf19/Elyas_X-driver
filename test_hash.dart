import 'dart:io';
import 'package:crypto/crypto.dart';

void main() {
  // Read the driverkey file
  final file = File('driverkey');
  if (!file.existsSync()) {
    print('driverkey file not found');
    return;
  }
  
  final bytes = file.readAsBytesSync();
  print('File size: ${bytes.length} bytes');
  
  // Generate SHA1 hash
  final sha1Digest = sha1.convert(bytes);
  print('SHA1: ${sha1Digest.toString()}');
  
  // Generate SHA256 hash
  final sha256Digest = sha256.convert(bytes);
  print('SHA256: ${sha256Digest.toString()}');
}
