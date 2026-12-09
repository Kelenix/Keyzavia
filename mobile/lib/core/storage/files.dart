import 'dart:io';

/// Writes [bytes] to a temporary file first, then renames it: a reader (the keyboard, the next
/// start of the app) never sees half a file.
Future<void> writeAtomically(File target, List<int> bytes) async {
  await target.parent.create(recursive: true);
  final temporary = File('${target.path}.tmp');
  await temporary.writeAsBytes(bytes, flush: true);
  await temporary.rename(target.path);
}
