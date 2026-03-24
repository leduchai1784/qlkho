import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'package:qlkho/domain/entities/transaction_type.dart';

@GenerateMocks([StockCalculator])
import 'transaction_logic_test.mocks.dart';

void main() {
  group('Transaction logic (pure + mockito)', () {
    group('computeNextStock - import', () {
      test('import: currentStock + quantity', () {
        expect(
          computeNextStock(TransactionType.import, 10, 5),
          15,
        );
      });

      test('import từ 0', () {
        expect(
          computeNextStock(TransactionType.import, 0, 100),
          100,
        );
      });
    });

    group('computeNextStock - export', () {
      test('export: currentStock - quantity', () {
        expect(
          computeNextStock(TransactionType.export, 10, 3),
          7,
        );
      });

      test('export toàn bộ', () {
        expect(
          computeNextStock(TransactionType.export, 5, 5),
          0,
        );
      });
    });

    group('computeNextStock - insufficient stock', () {
      test('throw khi export vượt stock', () {
        expect(
          () => computeNextStock(TransactionType.export, 5, 10),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Stock không đủ'),
          )),
        );
      });

      test('throw khi export = stock + 1', () {
        expect(
          () => computeNextStock(TransactionType.export, 3, 4),
          throwsA(isA<StateError>()),
        );
      });
    });

    group('StockCalculator với mockito', () {
      late MockStockCalculator mockCalculator;

      setUp(() {
        mockCalculator = MockStockCalculator();
      });

      test('verify applyDelta được gọi khi import', () {
        when(mockCalculator.applyDelta(
          TransactionType.import,
          10,
          5,
        )).thenReturn(15);

        final result =
            mockCalculator.applyDelta(TransactionType.import, 10, 5);

        expect(result, 15);
        verify(mockCalculator.applyDelta(
          TransactionType.import,
          10,
          5,
        )).called(1);
      });

      test('verify applyDelta throw khi insufficient stock', () {
        when(mockCalculator.applyDelta(
          TransactionType.export,
          5,
          10,
        )).thenThrow(StateError('Stock không đủ để xuất kho.'));

        expect(
          () => mockCalculator.applyDelta(TransactionType.export, 5, 10),
          throwsA(isA<StateError>()),
        );

        verify(mockCalculator.applyDelta(
          TransactionType.export,
          5,
          10,
        )).called(1);
      });
    });
  });
}

/// Logic thuần để tính nextStock từ type + currentStock + quantity.
int computeNextStock(TransactionType type, int currentStock, int quantity) {
  if (type == TransactionType.import) {
    return currentStock + quantity;
  }
  if (currentStock < quantity) {
    throw StateError('Stock không đủ để xuất kho.');
  }
  return currentStock - quantity;
}

/// Adapter dùng cho test với mockito.
abstract class StockCalculator {
  int applyDelta(TransactionType type, int currentStock, int quantity);
}
