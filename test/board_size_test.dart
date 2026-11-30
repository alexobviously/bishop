import 'package:bishop/bishop.dart';
import 'package:test/test.dart';

void main() {
  group('BoardSize', () {
    group('hashCode and equality', () {
      test('non-zero hashCode for tall boards (v >= 56)', () {
        final size60 = BoardSize.fromString('8x60');
        final size56 = BoardSize.fromString('8x56');
        final h1 = 1;
        final v64 = 64;
        final size64 = BoardSize(h1, v64);

        expect(size60.hashCode, isNot(0));
        expect(size56.hashCode, isNot(0));
        expect(size64.hashCode, isNot(0));
      });

      test('swapped dimensions are unequal and have distinct hashCodes', () {
        final wide = BoardSize.fromString('10x8');
        final tall = BoardSize.fromString('8x10');

        expect(tall, isNot(equals(wide)));
        expect(tall.hashCode, isNot(equals(wide.hashCode)));
      });

      test('equality and hashCode consistency across constructors', () {
        final h = 8;
        final v = 8;
        final nonConstStandard = BoardSize(h, v);
        final parsedStandard = BoardSize.fromString('8x8');

        expect(nonConstStandard, equals(BoardSize.standard));
        expect(parsedStandard, equals(BoardSize.standard));
        expect(nonConstStandard.hashCode, equals(BoardSize.standard.hashCode));
        expect(parsedStandard.hashCode, equals(BoardSize.standard.hashCode));
        expect(
          identical(nonConstStandard, BoardSize.standard),
          isFalse,
        );

        final parsedXiangqi = BoardSize.fromString('9x10');
        expect(parsedXiangqi, equals(BoardSize.xiangqi));
        expect(parsedXiangqi.hashCode, equals(BoardSize.xiangqi.hashCode));
        expect(
          BoardSize.standard,
          isNot(equals(BoardSize.fromString('8x9'))),
        );
      });

      test('Set and Map lookup work with non-const instances', () {
        final h8 = 8;
        final v60 = 60;
        final v10 = 10;
        final nonConst60 = BoardSize(h8, v60);
        final nonConst10 = BoardSize(h8, v10);

        final sizeSet = <BoardSize>{
          BoardSize.fromString('8x60'),
          BoardSize.fromString('8x10'),
        };

        expect(sizeSet.contains(nonConst60), isTrue);
        expect(sizeSet.contains(nonConst10), isTrue);
        expect(sizeSet.contains(BoardSize.fromString('10x8')), isFalse);
        expect(sizeSet.contains(BoardSize.fromString('60x8')), isFalse);

        final sizeMap = <BoardSize, String>{
          BoardSize.fromString('8x60'): 'tall-60',
          BoardSize.fromString('8x10'): 'tall-10',
        };

        expect(sizeMap[nonConst60], equals('tall-60'));
        expect(sizeMap[nonConst10], equals('tall-10'));
        expect(sizeMap[BoardSize.fromString('10x8')], isNull);
      });
    });

    group('isValidSquareName', () {
      test('accepts valid squares on standard 8x8 board', () {
        const size = BoardSize.standard;
        for (final name in ['a1', 'h1', 'a8', 'h8', 'A1', 'H8', 'd4']) {
          expect(size.isValidSquareName(name), isTrue, reason: name);
        }
      });

      test('rejects off-board coordinates on standard 8x8 board', () {
        const size = BoardSize.standard;
        for (final name in ['z99', 'Z99', 'i1', 'a0', 'a9', 'a10']) {
          expect(size.isValidSquareName(name), isFalse, reason: name);
        }
      });

      test('rejects malformed square name syntax on standard 8x8 board', () {
        const size = BoardSize.standard;
        const malformed = [
          '',
          'a',
          '1',
          'a1x',
          '1a1',
          'aa1',
          'a1b2',
          'a-1',
          ' a1',
          'a1 ',
          'a 1',
          'a1\n',
          '\na1',
          'é1',
          'a01',
          'a99999999999999999999999',
        ];
        for (final name in malformed) {
          expect(
            size.isValidSquareName(name),
            isFalse,
            reason: 'Expected false for "$name"',
          );
        }
      });

      test('validates bounds accurately for non-8x8 board sizes', () {
        const size10x10 = BoardSize(10, 10);
        expect(size10x10.isValidSquareName('j10'), isTrue);
        expect(size10x10.isValidSquareName('J10'), isTrue);
        expect(size10x10.isValidSquareName('k10'), isFalse);
        expect(size10x10.isValidSquareName('j11'), isFalse);
        expect(size10x10.isValidSquareName('a0'), isFalse);

        const size10x8 = BoardSize(10, 8);
        expect(size10x8.isValidSquareName('j8'), isTrue);
        expect(size10x8.isValidSquareName('j9'), isFalse);
        expect(size10x8.isValidSquareName('k1'), isFalse);

        expect(BoardSize.xiangqi.isValidSquareName('c10'), isTrue);
        expect(BoardSize.xiangqi.isValidSquareName('i10'), isTrue);
        expect(BoardSize.xiangqi.isValidSquareName('j10'), isFalse);
        expect(BoardSize.xiangqi.isValidSquareName('i11'), isFalse);

        expect(BoardSize.mini.isValidSquareName('f6'), isTrue);
        expect(BoardSize.mini.isValidSquareName('g1'), isFalse);
        expect(BoardSize.mini.isValidSquareName('a7'), isFalse);

        const size1x1 = BoardSize(1, 1);
        expect(size1x1.isValidSquareName('a1'), isTrue);
        expect(size1x1.isValidSquareName('b1'), isFalse);
        expect(size1x1.isValidSquareName('a2'), isFalse);
        expect(size1x1.isValidSquareName('a0'), isFalse);

        const size26x60 = BoardSize(26, 60);
        expect(size26x60.isValidSquareName('z60'), isTrue);
        expect(size26x60.isValidSquareName('z61'), isFalse);

        const size30x8 = BoardSize(30, 8);
        expect(size30x8.isValidSquareName('z8'), isTrue);
        expect(size30x8.isValidSquareName('a9'), isFalse);
      });

      test('round-trips with squareNumber, onBoard, and squareName on 8x8', () {
        const size = BoardSize.standard;
        for (int file = 0; file < size.h; file++) {
          for (int rank = 1; rank <= size.v; rank++) {
            final name = '${String.fromCharCode(Bishop.asciiA + file)}$rank';
            expect(size.isValidSquareName(name), isTrue, reason: name);
            expect(
              size.isValidSquareName(name.toUpperCase()),
              isTrue,
              reason: name.toUpperCase(),
            );
            final sq = size.squareNumber(name);
            expect(size.onBoard(sq), isTrue, reason: name);
            expect(size.squareName(sq), equals(name));
          }
        }
      });
    });
  });
}
