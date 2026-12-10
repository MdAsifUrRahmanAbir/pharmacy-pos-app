import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom-nav tabs, in order.
enum ShellTab { home, products, sell, invoices, more }

/// Which tab is active. UI-only state; any screen can switch tabs
/// (e.g. dashboard "New sale" chip → Sell tab).
class MainShellController extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.home;

  void select(ShellTab tab) => state = tab;
}

final mainShellControllerProvider = NotifierProvider<MainShellController, ShellTab>(MainShellController.new);
