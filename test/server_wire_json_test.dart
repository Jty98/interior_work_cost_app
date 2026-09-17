import 'package:flutter_test/flutter_test.dart';
import 'package:w0001/data/model/remote/super_admin_dtos.dart';
import 'package:w0001/data/model/remote/super_admin_json.dart';
import 'package:w0001/data/model/total_cost_model.dart';
import 'package:w0001/util/funtions.dart';

void main() {
  group('saBool', () {
    test('true/false와 0/1을 모두 받는다', () {
      expect(saBool(true), isTrue);
      expect(saBool(false), isFalse);
      expect(saBool(1), isTrue);
      expect(saBool(0), isFalse);
      expect(saBool('true'), isTrue);
      expect(saBool('0'), isFalse);
      expect(saBool(null), isNull);
    });
  });

  group('saDateYmd', () {
    test('빈 값과 0은 null, ISO는 YYYY-MM-DD', () {
      expect(saDateYmd(null), isNull);
      expect(saDateYmd(''), isNull);
      expect(saDateYmd('0'), isNull);
      expect(saDateYmd('2026-09-14'), '2026-09-14');
      expect(saDateYmd('2026-09-14T00:00:00'), '2026-09-14');
    });
  });

  test('jsonDateOrNull은 빈 날짜를 null로 보낸다', () {
    expect(jsonDateOrNull(''), isNull);
    expect(jsonDateOrNull('0'), isNull);
    expect(jsonDateOrNull('2026-09-14T12:00:00'), '2026-09-14');
  });

  test('formatDuration은 빈 pend를 파싱하지 않는다', () {
    expect(formatDuration('2026-09-01', ''), '2026.09.01 ~');
    expect(formatDuration('', ''), '');
  });

  test('HumanRead는 hnumber_masked를 쓰고 hdelete는 bool', () {
    final h = HumanRead.fromJson({
      'hid': 1,
      'hname': '홍길동',
      'hnumber': null,
      'hnumber_masked': '930101-*******',
      'hdelete': true,
    });
    expect(h.hnumber, '930101-*******');
    expect(h.hdelete, isTrue);
  });

  test('WorkCostRead.wcomplete와 PlaceWorkDayRead.paid는 bool', () {
    final w = WorkCostRead.fromJson({
      'wid': 1,
      'whid': 2,
      'wdate': '2026-09-14T00:00:00',
      'wprice': 1000,
      'wpid': 3,
      'wcomplete': true,
    });
    expect(w.wcomplete, isTrue);
    expect(w.wdate, '2026-09-14');

    final p = PlaceWorkDayRead.fromJson({
      'pwdid': 1,
      'pid': 2,
      'hid': 3,
      'workdate': '2026-09-14',
      'dailywage': 0,
      'paid': false,
    });
    expect(p.paid, isFalse);
  });

  test('캘린더 일자 비용 자재 행 wcomplete는 null', () {
    final material = TotalCostModel.fromMap({
      'category': 'm',
      'name': '합판',
      'date': '2026-09-14',
      'price': 1000,
      'id': 1,
      'wcomplete': null,
    });
    expect(material.wcomplete, isNull);

    final work = TotalCostModel.fromMap({
      'category': 'w',
      'name': '홍길동',
      'date': '2026-09-14',
      'price': 2000,
      'id': 2,
      'wcomplete': true,
    });
    expect(work.wcomplete, isTrue);
  });
}
