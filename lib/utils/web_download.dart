import 'dart:typed_data';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:convert';

Future<void> downloadPdfWeb(Uint8List bytes, String fileName) async {
  final base64 = base64Encode(bytes);
  final anchor = html.AnchorElement(
    href: 'data:application/pdf;base64,$base64',
  )
    ..setAttribute('download', fileName)
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  html.document.body?.children.remove(anchor);
}
