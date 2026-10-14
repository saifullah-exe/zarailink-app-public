// Dev check only: same preprocessing as lib/banana_disease_classifier.dart,
// writes the float32 input as raw bytes so Python can run it through the TFLite.
import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

void main(List<String> args) {
  final size = int.parse(args[0]);
  final outDir = args[1];
  var n = 0;
  for (final path in args.skip(2)) {
    n++;
    var image = img.decodeImage(File(path).readAsBytesSync());
    if (image == null) { stderr.writeln('skip $path'); continue; }
    image = img.bakeOrientation(image);
    final shrinking = image.width > size || image.height > size;
    final resized = img.copyResize(image, width: size, height: size,
        interpolation: shrinking ? img.Interpolation.average : img.Interpolation.linear);
    final input = Float32List(size * size * 3);
    var i = 0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = resized.getPixel(x, y);
        input[i++] = p.r.toDouble();
        input[i++] = p.g.toDouble();
        input[i++] = p.b.toDouble();
      }
    }
    final name = 'img$n';
    File('$outDir/$name.f32').writeAsBytesSync(input.buffer.asUint8List());
  }
}
