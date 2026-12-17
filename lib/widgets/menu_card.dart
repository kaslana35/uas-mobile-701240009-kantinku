import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:material_ui/material_ui.dart';

/// Kartu menu di grid katalog.
class MenuCard extends StatelessWidget {
  final MenuItem menu;
  final String stallName;
  final VoidCallback onTap;

  const MenuCard({
    super.key,
    required this.menu,
    this.stallName = '',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(aspectRatio: 1.45, child: _buildImage()),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.cocoa,
                    ),
                  ),
                  if (stallName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      stallName,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.mutedCocoa,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    PriceCalculator.formatRupiah(menu.price),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.terracotta,
                    ),
                  ),
                  if (!menu.isAvailable) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7E1DA),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Habis',
                        style: TextStyle(fontSize: 11, color: AppTheme.cocoa),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    final url = menu.imageUrl;
    if (url == null || url.isEmpty) return _placeholder();
    return Image.asset(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppTheme.terracotta,
      child: const Center(
        child: Icon(Icons.restaurant_rounded, color: Colors.white, size: 44),
      ),
    );
  }
}
