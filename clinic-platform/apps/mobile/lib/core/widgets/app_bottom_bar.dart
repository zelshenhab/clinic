import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

class AppBottomBarItem {
  const AppBottomBarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
  final IconData icon, selectedIcon;
  final String label;
}

// Floating tab bar: a pill slides behind the selected tab and its icon fills in.
// Every movement is instant when the device asks for reduced motion.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
  });
  final List<AppBottomBarItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final glass = context.useGlass;
    final p = context.palette;
    final radius = glass ? 34.0 : 26.0;
    final bar = LayoutBuilder(
      builder: (context, size) {
        final width = size.maxWidth / items.length;
        final inset = glass ? 5.0 : 8.0;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              left: selected * width + inset,
              top: inset,
              bottom: inset,
              width: width - inset * 2,
              child: DecoratedBox(
                key: const ValueKey('bottom-bar-indicator'),
                decoration: BoxDecoration(
                  // On glass the selection is a brighter "lens".
                  color: glass
                      ? (p.isDark
                            ? Colors.white.withValues(alpha: .14)
                            : Colors.black.withValues(alpha: .06))
                      : p.primarySoft,
                  borderRadius: BorderRadius.circular(radius - inset),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, item) in items.indexed)
                  Expanded(
                    child: _BarItem(
                      item: item,
                      selected: i == selected,
                      still: still,
                      compact: glass,
                      onTap: () {
                        if (i == selected) return;
                        HapticFeedback.selectionClick();
                        onSelect(i);
                      },
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: glass
            ? const EdgeInsets.fromLTRB(20, 0, 20, 0)
            : const EdgeInsets.fromLTRB(16, 4, 16, 6),
        child: glass
            ? SizedBox(
                height: 64,
                child: LiquidGlass(radius: radius, blur: 20, child: bar),
              )
            : Container(
                height: 68,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: p.border.withValues(alpha: .7)),
                  boxShadow: [
                    BoxShadow(
                      color: p.shadow,
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: bar,
              ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.item,
    required this.selected,
    required this.still,
    required this.onTap,
    this.compact = false,
  });
  final AppBottomBarItem item;
  final bool selected, still, compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.palette.primary
        : context.palette.secondary;
    final quick = still ? Duration.zero : const Duration(milliseconds: 220);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? (compact ? 1.06 : 1.1) : 1,
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: AnimatedSwitcher(
                duration: quick,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: .7, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  key: ValueKey(selected),
                  color: color,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: quick,
              style: TextStyle(
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: compact
                    ? (selected ? FontWeight.w700 : FontWeight.w600)
                    : (selected ? FontWeight.w800 : FontWeight.w600),
                color: color,
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
