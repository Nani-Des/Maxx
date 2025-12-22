// Web-only implementation
// This file intentionally uses `dart:html` which is only available on web.
// The analyzer in some SDK versions flags `dart:html` as deprecated and
// warns about using web-only libraries. Since this file is conditionally
// imported only on web builds, it's safe to use `dart:html` here.
//
// If you prefer to avoid this, we can replace this implementation with
// a JS interop approach using `dart:js_interop` or a package such as
// `web_save_link` or `universal_html`.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Trigger a file download in the browser. Returns the filename used.
Future<String> saveBytesToTempFile(List<int> bytes, String filename) async {
  final blob = html.Blob([bytes]);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.document.createElement('a') as html.AnchorElement;
  anchor.href = url;
  anchor.download = filename;
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return filename;
}
