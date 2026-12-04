part of 'marker_theme.dart';

class CrossPainter({
  required final Color colour,
  final double scale = 0.75,
  final double strokeWidth = 2.0,
  final StrokeCap strokeCap = .round,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = colour
      ..strokeWidth = strokeWidth
      ..strokeCap = strokeCap
      ..style = .stroke;

    double padX = size.width * (1 - scale);
    double padY = size.height * (1 - scale);

    Path one = Path()
      ..moveTo(padX, padY)
      ..lineTo(size.width - padX, size.height - padY);
    Path two = Path()
      ..moveTo(padX, size.height - padY)
      ..lineTo(size.width - padX, padY);

    canvas.drawPath(one, paint);
    canvas.drawPath(two, paint);
  }

  @override
  bool shouldRepaint(covariant CrossPainter oldDelegate) =>
      colour != oldDelegate.colour ||
      scale != oldDelegate.scale ||
      strokeWidth != oldDelegate.strokeWidth ||
      strokeCap != oldDelegate.strokeCap;
}
