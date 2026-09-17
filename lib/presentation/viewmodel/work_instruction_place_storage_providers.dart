import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w0001/data/datasources/local/work_instruction_place_storage.dart';

final placeOverallWorkInstructionHasContentProvider =
    FutureProvider.family<bool, int>((ref, pid) async {
  final blocks = await WorkInstructionPlaceStorage.loadOverall(pid);
  return blocks.isNotEmpty;
});

final placeProcessWorkInstructionRolesProvider =
    FutureProvider.family<Set<String>, int>((ref, pid) async {
  return WorkInstructionPlaceStorage.processRolesWithContent(pid);
});
