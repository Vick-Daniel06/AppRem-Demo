import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class IntegritySigner {
  static const String _storageKeyName = 'apprem_local_hmac_v2';
  static const int _keyLengthBytes = 32;

  final FlutterSecureStorage? _secureStorage;
  Uint8List? _cachedKey;
  Future<Uint8List>? _pendingInit;

  IntegritySigner({FlutterSecureStorage? secureStorage})
  :_secureStorage = secureStorage ?? const FlutterSecureStorage();

  //Constructor to Unit Test
  @visibleForTesting
  IntegritySigner.withKey(Uint8List keyBytes)
  : assert(keyBytes.length >= 16, 'La llave HMAC debe de tener al menos 16 bytes'),
    _secureStorage = null,
    _cachedKey = Uint8List.fromList(keyBytes);

    //generate or preload key when app start
    Future<void> initialize() async{
      await _getOrCreateKey();
    }
    //Signature
    Future<String> signRemission({
    required String id,
    required String folio,
    required DateTime creationDate,
    required String companyNameSnapshot,
    required String clientNameSnapshot,
    required double totalAmount, 
    }) async{
      final key = await _getOrCreateKey();
      final payload = _buildRemissionPayload(
      id: id,
      folio: folio,
      creationDate: creationDate,
      companyNameSnapshot: companyNameSnapshot,
      clientNameSnapshot: clientNameSnapshot,
      totalAmount: totalAmount,
    );
    return _computeHmac(key, payload);
  }
    Future<String> signDetailLine({
    required String id,
    required String remissionId,
    required String productId,
    required String productNameSnapshot,
    required double amount,
    required double unitPriceAtThatTime,
    required double subTotal,
  }) async {
    final key = await _getOrCreateKey();
    final payload = _buildDetailLinePayload(
      id: id,
      remissionId: remissionId,
      productId: productId,
      productNameSnapshot: productNameSnapshot,
      amount: amount,
      unitPriceAtThatTime: unitPriceAtThatTime,
      subTotal: subTotal,
    );
    return _computeHmac(key, payload);
  }
  //Verify
  Future<bool> verifyRemission({
    required String storedSignature,
    required String id,
    required String folio,
    required DateTime creationDate,
    required String companyNameSnapshot,
    required String clientNameSnapshot,
    required double totalAmount,
  }) async {
    final cleanStored = storedSignature.trim();
    if (cleanStored.isEmpty) return false;

    final expected = await signRemission(
      id: id,
      folio: folio,
      creationDate: creationDate,
      companyNameSnapshot: companyNameSnapshot,
      clientNameSnapshot: clientNameSnapshot,
      totalAmount: totalAmount,
    );

    return _constantTimeEquals(cleanStored, expected);
  }

  Future<bool> verifyDetailLine({
    required String storedSignature,
    required String id,
    required String remissionId,
    required String productId,
    required String productNameSnapshot,
    required double amount,
    required double unitPriceAtThatTime,
    required double subTotal,
  }) async {
    final cleanStored = storedSignature.trim();
    if (cleanStored.isEmpty) return false;

    final expected = await signDetailLine(
      id: id,
      remissionId: remissionId,
      productId: productId,
      productNameSnapshot: productNameSnapshot,
      amount: amount,
      unitPriceAtThatTime: unitPriceAtThatTime,
      subTotal: subTotal,
    );

    return _constantTimeEquals(cleanStored, expected);
  }
  //HELPERS
  Future<Uint8List> _getOrCreateKey() {
    final cached = _cachedKey;
    if (cached != null) return Future.value(cached);

    return _pendingInit ??= _loadOrGenerateKey().whenComplete(() {
      _pendingInit = null;
    });
  }
  Future<Uint8List> _loadOrGenerateKey() async {
    final storage = _secureStorage;
    if (storage == null) {
      throw StateError('IntegritySigner no tiene llave ni SecureStorage configurado.');
    }

    final existingBase64 = await storage.read(key: _storageKeyName);
    if (existingBase64 != null && existingBase64.isNotEmpty) {
      try {
        final decoded = base64Url.decode(existingBase64);
        if (decoded.length == _keyLengthBytes) {
          _cachedKey = decoded;
          return decoded;
        }
      } catch (_) {
        // if the value is corrupt, regenerate 
      }
    }

    final random = Random.secure();
    final newKey = Uint8List.fromList(
      List<int>.generate(_keyLengthBytes, (_) => random.nextInt(256)),
    );

    await storage.write(
      key: _storageKeyName,
      value: base64UrlEncode(newKey),
    );

    _cachedKey = newKey;
    return newKey;
  }
  String _buildRemissionPayload({
    required String id,
    required String folio,
    required DateTime creationDate,
    required String companyNameSnapshot,
    required String clientNameSnapshot,
    required double totalAmount,
  }) {
    final epochSeconds = creationDate.toUtc().millisecondsSinceEpoch ~/ 1000;
    return 'v1|rem|$id|${folio.trim()}|$epochSeconds|'
        '${companyNameSnapshot.trim()}|${clientNameSnapshot.trim()}|'
        '${totalAmount.toStringAsFixed(2)}';
  }
  String _buildDetailLinePayload({
    required String id,
    required String remissionId,
    required String productId,
    required String productNameSnapshot,
    required double amount,
    required double unitPriceAtThatTime,
    required double subTotal,
  }) {
    return 'v1|line|$id|$remissionId|$productId|'
        '${productNameSnapshot.trim()}|${amount.toStringAsFixed(4)}|'
        '${unitPriceAtThatTime.toStringAsFixed(2)}|${subTotal.toStringAsFixed(2)}';
  }
  String _computeHmac(Uint8List key, String payload) {
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(utf8.encode(payload));
    return base64UrlEncode(digest.bytes);
  }

  bool _constantTimeEquals(String a, String b) {
    final bytesA = utf8.encode(a);
    final bytesB = utf8.encode(b);
    if (bytesA.length != bytesB.length) return false;

    var diff = 0;
    for (var i = 0; i < bytesA.length; i++) {
      diff |= bytesA[i] ^ bytesB[i];
    }
    return diff == 0;
  }
}