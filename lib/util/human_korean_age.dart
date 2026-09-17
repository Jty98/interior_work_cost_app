/// 주민등록번호 앞자리로 만 나이(만나이)를 계산한다.
///
/// - `900101-1******`처럼 세기 코드(7번째 숫자)가 있으면 그 값을 쓴다.
/// - 목록 API 마스킹(`900101-*******`)은 앞 6자리만 있는 경우가 많아,
///   그 경우 현재 연도 기준으로 1900/2000년대를 고른다.
int? koreanManNaiFromHnumber(String hnumber, {DateTime? asOf}) {
  final digits = hnumber.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length < 6) return null;

  final yy = int.tryParse(digits.substring(0, 2));
  final mm = int.tryParse(digits.substring(2, 4));
  final dd = int.tryParse(digits.substring(4, 6));
  if (yy == null || mm == null || dd == null) return null;
  if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;

  final now = asOf ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  int? year;
  if (digits.length >= 7) {
    final centuryCode = int.tryParse(digits.substring(6, 7));
    final century = switch (centuryCode) {
      1 || 2 || 5 || 6 => 1900,
      3 || 4 || 7 || 8 => 2000,
      9 || 0 => 1800,
      _ => null,
    };
    if (century != null) year = century + yy;
  }
  year ??= _inferBirthYearFromYy(yy, now.year);

  final birth = DateTime(year, mm, dd);
  if (birth.year != year || birth.month != mm || birth.day != dd) {
    return null;
  }

  var age = today.year - birth.year;
  if (today.month < birth.month ||
      (today.month == birth.month && today.day < birth.day)) {
    age -= 1;
  }
  if (age < 0 || age > 120) return null;
  return age;
}

/// 세기 코드가 없을 때: `2000+YY`가 미래면 1900년대로 본다.
int _inferBirthYearFromYy(int yy, int nowYear) {
  var year = 2000 + yy;
  if (year > nowYear) year -= 100;
  return year;
}

/// 목록·카드용 만나이 라벨. 계산 불가면 `-`.
String humanKoreanAgeLabel(String hnumber, {DateTime? asOf}) {
  final age = koreanManNaiFromHnumber(hnumber, asOf: asOf);
  if (age == null) return '-';
  return '$age세';
}
