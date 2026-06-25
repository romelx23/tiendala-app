import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class AuthSecurityService {
  static String generateSalt([int length = 16]) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)])
        .join();
  }

  static String hashPin({required String pin, required String salt}) {
    final bytes = utf8.encode('$pin:$salt');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPin({
    required String pin,
    required String salt,
    required String expectedHash,
  }) {
    final computed = hashPin(pin: pin, salt: salt);
    return computed == expectedHash;
  }
}
