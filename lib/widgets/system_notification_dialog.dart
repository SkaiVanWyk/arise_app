import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fade_in_scale.dart';

class SystemNotificationDialog extends StatelessWidget {
  final Widget content;
  const SystemNotificationDialog({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final blueGlow = [
      Shadow(blurRadius: 10, color: blue.withOpacity(0.4)),
    ];

    return FadeInScale(
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: CustomPaint(
            painter: SystemDialogPainter(),
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              padding: const EdgeInsets.all(2),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: blue.withOpacity(0.05),
                        border: Border.all(color: blue.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.info_outline, color: blue, size: 24),
                          const SizedBox(width: 12),
                          Text(
                            'NOTIFICATION',
                            style: GoogleFonts.orbitron(
                              color: blue,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              shadows: blueGlow,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    content,
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SystemDialogPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00B0FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final shadowPaint = Paint()
      ..color = const Color(0xFF00B0FF).withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final bgPaint = Paint()
      ..color = Colors.black.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    const double cornerSize = 25.0;

    final path = Path()
      ..moveTo(cornerSize, 0)
      ..lineTo(size.width - cornerSize, 0)
      ..lineTo(size.width, cornerSize)
      ..lineTo(size.width, size.height - cornerSize)
      ..lineTo(size.width - cornerSize, size.height)
      ..lineTo(cornerSize, size.height)
      ..lineTo(0, size.height - cornerSize)
      ..lineTo(0, cornerSize)
      ..close();

    canvas.drawPath(path, bgPaint);
    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, paint);

    final detailPaint = Paint()
      ..color = const Color(0xFF00B0FF)
      ..style = PaintingStyle.fill;

    void drawCornerTab(double x, double y, double rotateX, double rotateY) {
      final tabPath = Path()
        ..moveTo(x, y)
        ..lineTo(x + (rotateX * cornerSize), y)
        ..lineTo(x + (rotateX * cornerSize), y + (rotateY * 4))
        ..lineTo(x + (rotateX * 4), y + (rotateY * cornerSize))
        ..lineTo(x, y + (rotateY * cornerSize))
        ..close();
      canvas.drawPath(tabPath, detailPaint);
    }

    drawCornerTab(0, 0, 1, 1);
    drawCornerTab(size.width, 0, -1, 1);
    drawCornerTab(size.width, size.height, -1, -1);
    drawCornerTab(0, size.height, 1, -1);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
