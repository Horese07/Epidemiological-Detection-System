import 'dart:js' as js;
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;

/// Implémentation Web utilisant jsQR via interop JavaScript.
String? scanQrCodeWithJs(Uint8List rgbaData, int width, int height) {
  try {
    if (js.context['jsQR'] == null) {
      print('⚠️ jsQR library not loaded. Please check index.html');
      return null;
    }

    final canvas =
        html.document.createElement('canvas') as html.CanvasElement;
    canvas.width = width;
    canvas.height = height;
    final ctx = canvas.getContext('2d') as html.CanvasRenderingContext2D;

    final imageData = ctx.createImageData(width, height);
    final data = imageData.data;

    for (int i = 0; i < rgbaData.length && i < data.length; i++) {
      data[i] = rgbaData[i];
    }

    ctx.putImageData(imageData, 0, 0);
    final canvasData = ctx.getImageData(0, 0, width, height);

    dynamic result;
    try {
      final wrapperFunc = js.context.callMethod('eval', [
        '''
        (function(data, width, height) {
          try {
            if (typeof jsQR === 'undefined') {
              console.error('jsQR is not defined');
              return null;
            }
            var result = jsQR(data, width, height);
            return result ? {data: result.data} : null;
          } catch(e) {
            console.error('jsQR error:', e);
            return null;
          }
        })
        '''
      ]);

      result = wrapperFunc.apply([canvasData.data, width, height]);
    } catch (e) {
      print('❌ Erreur lors de l\'appel à jsQR: $e');
      result = null;
    }

    canvas.remove();

    if (result != null && result['data'] != null) {
      final qrData = result['data'].toString();
      final previewLength = qrData.length > 50 ? 50 : qrData.length;
      print(
          '✅ QR code détecté avec jsQR: ${qrData.substring(0, previewLength)}...');
      return qrData;
    }
  } catch (e) {
    print('❌ Erreur scanQrCodeWithJs: $e');
  }
  return null;
}

