import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scrollable_calendar_package/calendar.dart';

/// 1주·2주 전환 시 onMonthChanged가 보이는 주와 다른 달을 보내면 안 된다.
void main() {
  Future<(GlobalKey<ScrollableCalendarState>, List<DateTime>)> pump(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final key = GlobalKey<ScrollableCalendarState>();
    final months = <DateTime>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 700,
            child: ScrollableCalendar(
              key: key,
              config: CalendarConfig(
                initialDate: DateTime(2026, 12, 21),
                calendarHeightFactor: 1,
              ),
              onMonthChanged: months.add,
              builder: (context, selected, calendar) => calendar,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (key, months);
  }

  Future<void> switchTo(
    WidgetTester tester,
    GlobalKey<ScrollableCalendarState> key,
    CalendarViewMode mode,
  ) async {
    key.currentState!.setCalendarViewMode(mode);
    await tester.pumpAndSettle();
  }

  for (final path in [
    [CalendarViewMode.twoWeeks, CalendarViewMode.oneWeek],
    [CalendarViewMode.oneWeek, CalendarViewMode.twoWeeks],
    [CalendarViewMode.oneWeek],
    [CalendarViewMode.twoWeeks],
    [CalendarViewMode.twoWeeks, CalendarViewMode.oneWeek, CalendarViewMode.twoWeeks],
    [CalendarViewMode.twoWeeks, CalendarViewMode.oneWeek, CalendarViewMode.month],
  ]) {
    testWidgets('month -> ${path.map((m) => m.name).join(' -> ')} keeps Dec 2026',
        (tester) async {
      final (key, months) = await pump(tester);
      for (final mode in path) {
        await switchTo(tester, key, mode);
      }
      final wrong = months
          .where((m) => !(m.year == 2026 && m.month == 12))
          .toList();
      expect(wrong, isEmpty, reason: 'onMonthChanged calls: $months');
    });
  }
}
