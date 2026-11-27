import 'dart:js_interop';

@JS('window.addEventListener')
external void _addListener(JSString type, JSFunction listener);
@JS('window.removeEventListener')
external void _removeListener(JSString type, JSFunction listener);

@JS()
extension type _UnloadEvent(JSObject _) implements JSObject {
  external void preventDefault();
  external set returnValue(String value);
}

/// Ask the browser to warn before reload/tab closure while a KRS draft is at risk.
/// Browsers control the dialog and may suppress it on process termination.
class KrsUnloadGuard {
  bool _enabled = false;
  final JSFunction _listener = ((_UnloadEvent event) {
    event.preventDefault();
    event.returnValue = 'Perubahan KRS belum disimpan';
  }).toJS;

  set enabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (value) {
      _addListener('beforeunload'.toJS, _listener);
    } else {
      _removeListener('beforeunload'.toJS, _listener);
    }
  }

  void dispose() => enabled = false;
}
