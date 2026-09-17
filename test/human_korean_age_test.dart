import 'package:flutter_test/flutter_test.dart';
import 'package:w0001/util/human_korean_age.dart';

void main() {
  final asOf = DateTime(2026, 9, 8);

  test('1900년대 출생 만나이', () {
    expect(koreanManNaiFromHnumber('900101-1******', asOf: asOf), 36);
    expect(koreanManNaiFromHnumber('9001012', asOf: asOf), 36);
  });

  test('생일이 아직 안 지난 해는 한 살 적게', () {
    expect(koreanManNaiFromHnumber('901209-1******', asOf: asOf), 35);
  });

  test('2000년대 출생 세기 코드', () {
    expect(koreanManNaiFromHnumber('000101-3******', asOf: asOf), 26);
  });

  test('마스킹·하이픈 없는 값도 앞 7자리면 계산', () {
    expect(humanKoreanAgeLabel('000101-4******', asOf: asOf), '26세');
  });

  test('목록 마스킹(앞 6자리만)도 만나이를 계산한다', () {
    expect(koreanManNaiFromHnumber('930101-*******', asOf: asOf), 33);
    expect(koreanManNaiFromHnumber('000101-*******', asOf: asOf), 26);
    expect(humanKoreanAgeLabel('900101-*******', asOf: asOf), '36세');
  });

  test('숫자 6자리 미만이면 null', () {
    expect(koreanManNaiFromHnumber('90010', asOf: asOf), isNull);
    expect(koreanManNaiFromHnumber('******-*******', asOf: asOf), isNull);
    expect(humanKoreanAgeLabel('', asOf: asOf), '-');
  });
}
