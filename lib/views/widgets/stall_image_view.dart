import 'package:material_ui/material_ui.dart';

import '../../models/stall_model.dart';

class StallImageView extends StatelessWidget {
  const StallImageView({
    required this.stall,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    super.key,
  });

  final StallModel stall;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final imageAssetPath =
        stall.imageAssetPath ?? _sampleImageFor(stall.section);
    final imageUrl = stall.imageUrl;
    Widget image;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      image = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          imageAssetPath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallback(),
        ),
      );
    } else {
      image = Image.asset(
        imageAssetPath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(borderRadius: borderRadius, child: image),
    );
  }

  String _sampleImageFor(MarketSection section) {
    return switch (section) {
      MarketSection.vegetables => 'assets/images/stalls/vegetables.png',
      MarketSection.meat => 'assets/images/stalls/meat.png',
      MarketSection.seafood => 'assets/images/stalls/seafood.png',
      MarketSection.fruits => 'assets/images/stalls/fruits.png',
    };
  }

  Widget _fallback() {
    final (start, end, icon) = switch (stall.section) {
      MarketSection.vegetables => (
        const Color(0xFF2E7D32),
        const Color(0xFFAED581),
        Icons.eco_outlined,
      ),
      MarketSection.meat => (
        const Color(0xFF8D3B35),
        const Color(0xFFE7A18B),
        Icons.set_meal_outlined,
      ),
      MarketSection.seafood => (
        const Color(0xFF1565C0),
        const Color(0xFF80DEEA),
        Icons.phishing_outlined,
      ),
      MarketSection.fruits => (
        const Color(0xFFEF6C00),
        const Color(0xFFFFCC80),
        Icons.local_florist_outlined,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.13),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Center(
            child: Icon(
              icon,
              size: 74,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 10,
            child: Text(
              'Fresh ${stall.section.label}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                shadows: [
                  Shadow(
                    color: Color(0x55000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
