import 'dart:typed_data';

/// Stub implementation utilisée en dehors du Web.
/// Retourne toujours `null` car l'analyse jsQR n'est disponible que sur Web.
String? scanQrCodeWithJs(Uint8List rgbaData, int width, int height) {
  return null;
}

