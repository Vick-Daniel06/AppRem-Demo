import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:apprem_v1/Data/security/integrity_signer.dart';

void main() {
  late IntegritySigner signer;

  setUp(() {
    final testKey = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    signer = IntegritySigner.withKey(testKey);
  });

  group('IntegritySigner - Remission HMAC', () {
    test('firma y verifica correctamente incluso si SQLite trunca milisegundos', () async {
      final originalDate = DateTime.utc(2027, 1, 1, 15, 30, 45, 789);
      final sqliteTruncatedDate = DateTime.utc(2027, 1, 1, 15, 30, 45);

      final sig = await signer.signRemission(
        id: 'rem-001',
        folio: '0001',
        creationDate: originalDate,
        companyNameSnapshot: 'Distribuidora Norte',
        clientNameSnapshot: 'Abarrotes Lupita',
        totalAmount: 1250.5,
      );

      final isValid = await signer.verifyRemission(
        storedSignature: sig,
        id: 'rem-001',
        folio: '0001',
        creationDate: sqliteTruncatedDate,
        companyNameSnapshot: 'Distribuidora Norte',
        clientNameSnapshot: 'Abarrotes Lupita',
        totalAmount: 1250.50,
      );

      expect(isValid, isTrue);
    });

    test('detecta manipulación si se altera el monto total', () async {
      final date = DateTime.utc(2027, 1, 1, 15, 30, 45);
      final sig = await signer.signRemission(
        id: 'rem-001',
        folio: '0001',
        creationDate: date,
        companyNameSnapshot: 'Distribuidora Norte',
        clientNameSnapshot: 'Abarrotes Lupita',
        totalAmount: 1250.50,
      );

      final isValid = await signer.verifyRemission(
        storedSignature: sig,
        id: 'rem-001',
        folio: '0001',
        creationDate: date,
        companyNameSnapshot: 'Distribuidora Norte',
        clientNameSnapshot: 'Abarrotes Lupita',
        totalAmount: 125.50, // Alterado
      );

      expect(isValid, isFalse);
    });
  });

  group('IntegritySigner - DetailLine HMAC', () {
    test('detecta manipulación si se altera cantidad o subtotal de una línea', () async {
      final sig = await signer.signDetailLine(
        id: 'line-001',
        remissionId: 'rem-001',
        productId: 'prod-001',
        productNameSnapshot: 'Caja de Tomate',
        amount: 2.5,
        unitPriceAtThatTime: 300.0,
        subTotal: 750.0,
      );

      final validOriginal = await signer.verifyDetailLine(
        storedSignature: sig,
        id: 'line-001',
        remissionId: 'rem-001',
        productId: 'prod-001',
        productNameSnapshot: 'Caja de Tomate',
        amount: 2.5,
        unitPriceAtThatTime: 300.0,
        subTotal: 750.0,
      );
      expect(validOriginal, isTrue);

      final tampered = await signer.verifyDetailLine(
        storedSignature: sig,
        id: 'line-001',
        remissionId: 'rem-001',
        productId: 'prod-001',
        productNameSnapshot: 'Caja de Tomate',
        amount: 1.0,
        unitPriceAtThatTime: 300.0,
        subTotal: 300.0,
      );
      expect(tampered, isFalse);
    });
  });
}