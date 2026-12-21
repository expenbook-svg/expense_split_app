import 'package:material_ui/material_ui.dart';
import '../theme/veloce_theme.dart';

/// Sleek pulsing shimmer placeholder for loading receipt/avatar images and cards.
class VeloceShimmerLoader extends StatefulWidget {
  const VeloceShimmerLoader({
    super.key,
    this.height = 170,
    this.width = double.infinity,
    this.borderRadius = 16,
    this.label,
    this.icon = Icons.image_outlined,
  });

  final double height;
  final double width;
  final double borderRadius;
  final String? label;
  final IconData icon;

  @override
  State<VeloceShimmerLoader> createState() => _VeloceShimmerLoaderState();
}

class _VeloceShimmerLoaderState extends State<VeloceShimmerLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final bg = Color.lerp(
          palette.surfaceLow,
          palette.surfaceHigh,
          t,
        )!;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: VeloceColors.electricMint.withValues(alpha: 0.12 + 0.16 * t),
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      palette.primaryText,
                    ),
                  ),
                ),
                if (widget.label != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    widget.label!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
