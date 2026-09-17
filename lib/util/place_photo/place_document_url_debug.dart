import 'package:w0001/data/model/place_photo_entry.dart';
import 'package:w0001/data/model/place_photo_group_model.dart';
import 'package:w0001/util/place_photo/place_document_classify.dart';

/// 현장관리 문서(이미지·PDF·엑셀) URL 로그. 릴리즈 포함 모든 빌드에서 출력.
void placeDocUrlDebugLog(String message) {
  // ignore: avoid_print
  print('[PlaceDocUrl] $message');
}

void placeDocUrlDebugGroups({
  required int pid,
  required String photoType,
  required List<PlacePhotoGroupModel> groups,
  required String source,
}) {
  var photoCount = 0;
  for (final g in groups) {
    photoCount += g.photos.length;
  }
  placeDocUrlDebugLog(
    'list source=$source pid=$pid type=$photoType '
    'groups=${groups.length} photos=$photoCount',
  );
  for (final g in groups) {
    placeDocUrlDebugLog(
      '  group pgid=${g.pgid} date=${g.photoDate} title=${g.title} '
      'count=${g.photos.length}',
    );
    for (final e in g.photos) {
      _logEntryLines(e, indent: '    ');
    }
  }
}

void placeDocUrlDebugView({
  required String action,
  required PlacePhotoEntry entry,
  String? photoType,
  int? pgid,
}) {
  final kind = classifyPlaceDocumentForViewer(entry);
  final extra = <String>[
    if (photoType != null && photoType.isNotEmpty) 'type=$photoType',
    if (pgid != null) 'pgid=$pgid',
    'kind=${kind.name}',
    if (entry.mediaKind != null && entry.mediaKind!.trim().isNotEmpty)
      'mediakind=${entry.mediaKind}',
  ];
  placeDocUrlDebugLog('$action ${extra.join(' ')}');
  _logEntryLines(entry, indent: '  ');
}

void placeDocUrlDebugImage({
  required String action,
  required String url,
  Object? error,
}) {
  placeDocUrlDebugLog(
    'image $action http=${_isHttp(url)} ${_describeUrl(url)}',
  );
  placeDocUrlDebugLog('  url=$url');
  if (error != null) {
    placeDocUrlDebugLog('  error=$error');
  }
}

void placeDocUrlDebugOriginalFetchStart({
  required int phid,
  required Uri requestUri,
}) {
  placeDocUrlDebugLog('original-file GET phid=$phid');
  placeDocUrlDebugLog('  request=$requestUri');
}

void placeDocUrlDebugOriginalFetchOk({
  required int phid,
  required Uri requestUri,
  Uri? realUri,
  int? statusCode,
  String? contentType,
  int? byteLength,
  List<Uri> redirectLocations = const [],
}) {
  placeDocUrlDebugLog(
    'original-file OK phid=$phid status=${statusCode ?? '-'} '
    'content-type=${contentType ?? '-'} bytes=${byteLength ?? '-'}',
  );
  placeDocUrlDebugLog('  request=$requestUri');
  if (realUri != null && realUri.toString() != requestUri.toString()) {
    placeDocUrlDebugLog('  real=$realUri');
  }
  for (var i = 0; i < redirectLocations.length; i++) {
    placeDocUrlDebugLog('  redirect[$i]=${redirectLocations[i]}');
  }
}

void placeDocUrlDebugOriginalFetchFail({
  required int phid,
  Uri? requestUri,
  int? statusCode,
  Object? error,
}) {
  placeDocUrlDebugLog(
    'original-file FAIL phid=$phid status=${statusCode ?? '-'}',
  );
  if (requestUri != null) {
    placeDocUrlDebugLog('  request=$requestUri');
  }
  if (error != null) {
    placeDocUrlDebugLog('  error=$error');
  }
}

void _logEntryLines(PlacePhotoEntry e, {required String indent}) {
  final name = (e.originalName ?? '').trim();
  placeDocUrlDebugLog(
    '${indent}phid=${e.phid}'
    '${name.isEmpty ? '' : ' name=$name'}'
    ' display=${_describeUrl(e.displayUrl)}'
    ' original=${_describeUrl(e.originalUrl)}',
  );
  placeDocUrlDebugLog('${indent}display_url=${e.displayUrl}');
  placeDocUrlDebugLog(
    '${indent}original_url=${e.originalUrl ?? '(null)'}',
  );
}

String _describeUrl(String? url) {
  final raw = url?.trim() ?? '';
  if (raw.isEmpty) return '(empty)';
  try {
    final uri = Uri.parse(raw);
    if (!uri.hasScheme) return raw;
    final signed = uri.queryParameters.keys.any((k) {
      final lower = k.toLowerCase();
      return lower.contains('x-amz') ||
          lower == 'signature' ||
          lower == 'token';
    });
    final host = uri.host.isEmpty ? '-' : uri.host;
    return '${uri.scheme}://$host${uri.path}'
        '${uri.hasQuery ? '?…' : ''}'
        '${signed ? ' [signed]' : ''}';
  } catch (_) {
    return raw;
  }
}

bool _isHttp(String url) =>
    url.startsWith('http://') || url.startsWith('https://');
