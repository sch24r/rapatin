import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Item bottom nav. [activeIcon]: varian stroke lebih tebal untuk tab aktif.
class NavItem {
  const NavItem(this.icon, this.label, {this.activeIcon});
  final IconData icon;
  final String label;
  final IconData? activeIcon;
}

/// Bottom nav: permukaan putih mengambang dengan bayangan lembut (tanpa garis
/// atas), indikator pill primary-soft, ikon aktif ber-stroke lebih tebal.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primarySoft,
          indicatorShape: const StadiumBorder(),
          height: 70,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => AppText.label.copyWith(
              color: s.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textMuted,
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w500,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(
              size: 22,
              color: s.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textMuted,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onChanged,
          destinations: [
            for (final i in items)
              NavigationDestination(
                icon: Icon(i.icon),
                selectedIcon: Icon(i.activeIcon ?? i.icon),
                label: i.label,
              ),
          ],
        ),
      ),
    );
  }
}
