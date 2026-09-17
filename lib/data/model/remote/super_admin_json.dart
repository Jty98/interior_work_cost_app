/// 서버 `Map` / 숫자 필드 정규화 (Pydantic JSON)
int? saInt(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

double? saDouble(Object? v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

bool? saBool(Object? v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.trim().toLowerCase();
    if (s.isEmpty || s == 'null') return null;
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
  }
  return null;
}

/// 지급 완료 등 0/1 플래그. 자재 행 레거시 `-1`과 null은 해당 없음.
bool? saCompleteFlag(Object? v) {
  if (v == null) return null;
  if (v is num && v == -1) return null;
  if (v is String && v.trim() == '-1') return null;
  return saBool(v);
}

/// 서버 date 컬럼. 빈 문자열·`"0"`·null → null, ISO는 `YYYY-MM-DD`만.
String? saDateYmd(Object? v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty || s == '0') return null;
  final iso = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(s);
  if (iso != null) return iso.group(1);
  return s;
}

String saDateYmdOrEmpty(Object? v) => saDateYmd(v) ?? '';

/// `/humans` 표시용 주민번호. 마스킹을 우선하고, 원문은 외주 인력만 온다.
String humanNumberFromApiMap(Map<String, dynamic> m) {
  final masked = saString(m['hnumber_masked'] ?? m['hnumberMasked'])?.trim();
  if (masked != null && masked.isNotEmpty) return masked;
  final raw = saString(m['hnumber'])?.trim() ?? '';
  if (raw.isEmpty || raw == '0') return '';
  return raw;
}

String? saString(Object? v) => v?.toString();

Map<String, dynamic> saMap(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return <String, dynamic>{};
}

List<dynamic> saList(Object? v) {
  if (v is! List) return const [];
  return v;
}

T? saValue<T>(Map<String, dynamic> m, String a, [String? b]) {
  if (m.containsKey(a) && m[a] != null) return m[a] as T?;
  if (b != null && m.containsKey(b) && m[b] != null) return m[b] as T?;
  return null;
}
