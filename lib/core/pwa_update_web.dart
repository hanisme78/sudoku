import 'dart:js_interop';

@JS('sudokuCheckUpdate')
external JSPromise<JSString> _check();
@JS('sudokuApplyUpdate')
external JSPromise<JSBoolean> _apply();

Future<String> checkPwaUpdate() async {
  try { return (await _check().toDart).toDart; }
  catch (_) { return 'failed'; }
}
Future<bool> applyPwaUpdate() async {
  try { return (await _apply().toDart).toDart; }
  catch (_) { return false; }
}
