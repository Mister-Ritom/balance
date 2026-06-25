import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../ui/theme/app_theme.dart';
import 'scan_processing_screen.dart';

class ScanViewfinderScreen extends ConsumerStatefulWidget {
  const ScanViewfinderScreen({super.key});

  @override
  ConsumerState<ScanViewfinderScreen> createState() => _ScanViewfinderScreenState();
}

class _ScanViewfinderScreenState extends ConsumerState<ScanViewfinderScreen> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        // Use the first rear camera
        final backCamera = _cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => _cameras!.first,
        );
        _controller = CameraController(
          backCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _controller!.initialize();
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _captureFromCamera() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      // Fallback if camera is not initialized
      await _pickImage(context, ImageSource.camera);
      return;
    }
    try {
      final file = await _controller!.takePicture();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ScanProcessingScreen(image: file),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error taking picture: $e');
    }
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      imageQuality: 70, // Optimized for AI processing
    );
    if (file != null && context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ScanProcessingScreen(image: file),
        ),
      );
    }
  }

  Widget _buildCameraBackground() {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const _MockCameraBackground();
    }
    
    // Scale the preview to cover the whole screen
    final size = MediaQuery.of(context).size;
    var scale = size.aspectRatio * _controller!.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;
    
    return Positioned.fill(
      child: ClipRect(
        child: Transform.scale(
          scale: scale,
          child: Center(
            child: CameraPreview(_controller!),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildCameraBackground(),
          if (Navigator.canPop(context))
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Symbols.close, color: Colors.white, size: 36),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 24),
                const Spacer(),
                const _ViewfinderCutout(),
                const SizedBox(height: 32),
                Text(
                  'Align receipt and tap to scan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 18,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 12),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(48),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _GlassCircleButton(icon: Symbols.flash_off, onTap: () {}),
                      _PrimaryCaptureButton(
                        onTap: _captureFromCamera,
                      ),
                      _GlassCircleButton(
                        icon: Symbols.photo_library,
                        onTap: () => _pickImage(context, ImageSource.gallery),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MockCameraBackground extends StatelessWidget {
  const _MockCameraBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Opacity(
        opacity: 0.80,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2D2D2D), Color(0xFF0F0F0F)],
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewfinderCutout extends StatelessWidget {
  const _ViewfinderCutout();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth * 0.85;
        final h = w * (4 / 3);
        return Center(
          child: CustomPaint(
            painter: _DimOutsidePainter(cutoutSize: Size(w, h), radius: 16),
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: const [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        border: Border.fromBorderSide(
                          BorderSide(color: Color(0x66FFFFFF), width: 2),
                        ),
                      ),
                    ),
                  ),
                  _CornerAccents(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CornerAccents extends StatelessWidget {
  const _CornerAccents();

  @override
  Widget build(BuildContext context) {
    Widget corner({
      required Alignment a,
      required bool top,
      required bool left,
    }) {
      return Align(
        alignment: a,
        child: Transform.translate(
          offset: Offset(left ? -4 : 4, top ? -4 : 4),
          child: SizedBox(
            width: 32,
            height: 32,
            child: CustomPaint(
              painter: _CornerPainter(top: top, left: left),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        corner(a: Alignment.topLeft, top: true, left: true),
        corner(a: Alignment.topRight, top: true, left: false),
        corner(a: Alignment.bottomLeft, top: false, left: true),
        corner(a: Alignment.bottomRight, top: false, left: false),
      ],
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({required this.top, required this.left});
  final bool top;
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final x0 = left ? 0.0 : size.width;
    final y0 = top ? 0.0 : size.height;
    final x1 = left ? size.width : 0.0;
    final y1 = top ? size.height : 0.0;

    path.moveTo(x0, y0);
    path.lineTo(x1, y0);
    path.moveTo(x0, y0);
    path.lineTo(x0, y1);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) {
    return oldDelegate.top != top || oldDelegate.left != left;
  }
}

class _DimOutsidePainter extends CustomPainter {
  const _DimOutsidePainter({required this.cutoutSize, required this.radius});
  final Size cutoutSize;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x66000000);
    final full = Path()..addRect(Offset.zero & size);

    final cutoutRect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: cutoutSize.width,
      height: cutoutSize.height,
    );
    final cutout = Path()
      ..addRRect(RRect.fromRectAndRadius(cutoutRect, Radius.circular(radius)));
    final combined = Path.combine(PathOperation.difference, full, cutout);

    canvas.drawPath(combined, paint);
  }

  @override
  bool shouldRepaint(covariant _DimOutsidePainter oldDelegate) {
    return oldDelegate.cutoutSize != cutoutSize || oldDelegate.radius != radius;
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.rFull),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 48,
            height: 48,
            color: Colors.white.withValues(alpha: 0.10),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

class _PrimaryCaptureButton extends StatelessWidget {
  const _PrimaryCaptureButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: const Color(0xFF005FAF),
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66005FAF),
              blurRadius: 18,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.20),
                width: 4,
              ),
              borderRadius: BorderRadius.circular(AppTheme.rFull),
            ),
            child: const Icon(
              Symbols.add,
              fill: 1,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }
}
