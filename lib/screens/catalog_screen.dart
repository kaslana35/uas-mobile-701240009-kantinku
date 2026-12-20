import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:kantinku/widgets/menu_card.dart';
import 'package:kantinku/widgets/status_banner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  static const List<String> categories = [
    'Semua',
    'Makanan',
    'Minuman',
    'Snack',
  ];

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();
    final stallProvider = context.watch<StallProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Menu'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan menu',
            icon: const Icon(Icons.sync),
            onPressed: menuProvider.isLoading
                ? null
                : () => menuProvider.refresh(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            StatusBanner(
              isOffline: menuProvider.isOffline,
              isSyncing: menuProvider.isLoading,
              errorMessage: menuProvider.errorMessage,
              onSync: () => menuProvider.refresh(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                onChanged: menuProvider.setSearch,
                decoration: const InputDecoration(
                  hintText: 'Cari menu...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: stallProvider.stalls.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final value =
                      isAll ? 'Semua' : stallProvider.stalls[index - 1].id;
                  final label = isAll
                      ? 'Semua Lapak'
                      : stallProvider.stalls[index - 1].name;
                  return FilterChip(
                    label: Text(label),
                    selected: menuProvider.selectedStallId == value,
                    onSelected: (_) => menuProvider.setStall(value),
                  );
                },
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return FilterChip(
                    label: Text(category),
                    selected: menuProvider.selectedCategory == category,
                    onSelected: (_) => menuProvider.setCategory(category),
                  );
                },
              ),
            ),
            Expanded(child: _buildBody(context, menuProvider, stallProvider)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MenuProvider provider,
    StallProvider stallProvider,
  ) {
    final menus = provider.menus;

    if (menus.isEmpty && provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.status == MenuStatus.error && menus.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat menu',
        subtitle: provider.errorMessage,
        onAction: () => provider.retry(),
      );
    }
    if (menus.isEmpty) {
      return EmptyState(
        icon: Icons.restaurant_menu_rounded,
        title: provider.allMenus.isEmpty
            ? 'Belum ada menu'
            : 'Menu tidak ditemukan',
        subtitle: provider.allMenus.isEmpty
            ? 'Sinkronkan dengan REST API atau coba lagi nanti.'
            : 'Coba kata kunci, kategori, atau lapak lain.',
        onAction: () => provider.retry(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.refresh(),
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: menus.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.78,
        ),
        itemBuilder: (context, index) {
          final menu = menus[index];
          final stallName = stallProvider.stalls
              .where((stall) => stall.id == menu.stallId)
              .map((stall) => stall.name)
              .firstOrNull ?? '';
          return MenuCard(
            menu: menu,
            stallName: stallName,
            onTap: () =>
                Navigator.of(context).pushNamed('/menu', arguments: menu),
          );
        },
      ),
    );
  }
}
