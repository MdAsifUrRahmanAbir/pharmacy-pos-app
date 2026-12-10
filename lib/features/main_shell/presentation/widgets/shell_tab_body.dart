import 'package:flutter/material.dart';

import '../../../../core/constants/app_durations.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../invoices/presentation/screens/invoices_screen.dart';
import '../../../more/presentation/screens/more_screen.dart';
import '../../../products/presentation/screens/products_screen.dart';
import '../../../sell/presentation/screens/sell_screen.dart';
import '../controllers/main_shell_controller.dart';

/// Keeps every tab alive (scroll position, search text, cart) and
/// cross-fades between them with a slight lift. Tabs are built lazily on
/// first visit.
class ShellTabBody extends StatefulWidget {
  final ShellTab selected;

  const ShellTabBody({super.key, required this.selected});

  @override
  State<ShellTabBody> createState() => _ShellTabBodyState();
}

class _ShellTabBodyState extends State<ShellTabBody> {
  final Set<ShellTab> _visited = {};

  static Widget _build(ShellTab tab) => switch (tab) {
        ShellTab.home => const DashboardScreen(),
        ShellTab.products => const ProductsScreen(),
        ShellTab.sell => const SellScreen(),
        ShellTab.invoices => const InvoicesScreen(),
        ShellTab.more => const MoreScreen(),
      };

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.selected);
    return Stack(
      children: [
        for (final tab in ShellTab.values)
          if (_visited.contains(tab))
            // Keyed so inserting a newly visited tab doesn't rebuild the
            // ones after it (which would wipe their state).
            Positioned.fill(
              key: ValueKey(tab),
              child: IgnorePointer(
                ignoring: tab != widget.selected,
                // The fade/slide must sit *outside* TickerMode: a muted
                // ticker freezes the outgoing tab at full opacity, leaving
                // it painted over the tab underneath it in the stack.
                child: AnimatedOpacity(
                  opacity: tab == widget.selected ? 1 : 0,
                  duration: AppDurations.medium,
                  curve: Curves.easeOut,
                  child: AnimatedSlide(
                    offset: tab == widget.selected ? Offset.zero : const Offset(0, 0.015),
                    duration: AppDurations.medium,
                    curve: Curves.easeOut,
                    child: TickerMode(
                      enabled: tab == widget.selected,
                      child: _build(tab),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
