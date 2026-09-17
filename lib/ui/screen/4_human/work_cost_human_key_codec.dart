import 'dart:convert';

/// `name:홍길동#number:010…` 형태 인력 키 — URL `#` 프래그먼트 충돌을 피하기 위해 base64url 사용.
String encodeWorkCostHumanRouteKey(String uniqueHuman) =>
    base64Url.encode(utf8.encode(uniqueHuman));

String decodeWorkCostHumanRouteKey(String encoded) {
  try {
    return utf8.decode(base64Url.decode(encoded));
  } catch (_) {
    return '';
  }
}

/// 인력 고유 키에서 이름·주민번호(마스킹 가능) 파싱. 실패 시 null.
({String hname, String hnumber})? parseWorkCostHumanKey(String uniqueHuman) {
  if (uniqueHuman.isEmpty) return null;
  final parts = uniqueHuman.split('#');
  String? hname;
  String? hnumber;
  for (final part in parts) {
    final i = part.indexOf(':');
    if (i <= 0) continue;
    final k = part.substring(0, i);
    final v = part.substring(i + 1);
    if (k == 'name') hname = v;
    if (k == 'number') hnumber = v;
  }
  if (hname == null) return null;
  return (hname: hname, hnumber: hnumber ?? '');
}
