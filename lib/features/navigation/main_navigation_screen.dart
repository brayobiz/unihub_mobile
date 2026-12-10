import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unihub_mobile/features/shared/notification_repository.dart';
import 'package:unihub_mobile/features/navigation/navigation_providers.dart';
import '../../services/notification_service.dart';

import '../dashboard/dashboard_screen.dart';
import '../housing/presentation/screens/housing_screen.dart';
import '../marketplace/marketplace_screen.dart';
import '../chat/presentation/screens/conversations_list_screen.dart';
import '../chat/shared/providers.dart';
import '../auth/shared/providers.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import '../announcements/presentation/widgets/announcement_modal_orchestrator.dart';
import '../../widgets/app_drawer.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  // Navigation Smoothness Audit: Optimized page initialization to eliminate double-frame delays and spinner flickering during tab switches.
  late final Set<int> _initializedPages;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(mainNavigationIndexProvider);
    final safeInitialIndex = (initialIndex >= 4 || initialIndex < 0) ? 0 : initialIndex;
    _initializedPages = {safeInitialIndex};
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).requestPermission();
    });
  }

  Widget _getPage(int index) {
    if (!_initializedPages.contains(index)) {
      return const SizedBox.shrink();
    }

    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const MarketplaceScreen();
      case 2:
        return const HousingScreen();
      case 3:
        return const ConversationsListScreen();
      default:
        return const DashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawIndex = ref.watch(mainNavigationIndexProvider);
    final currentIndex = (rawIndex >= 4 || rawIndex < 0) ? 0 : rawIndex;
    _initializedPages.add(currentIndex);

    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (currentIndex != 0) {
          ref.read(mainNavigationIndexProvider.notifier).state = 0;
        }
      },
      child: Stack(
        children: [
          Scaffold(
            drawer: const AppDrawer(),
            body: Stack(
              children: [
                IndexedStack(
                  index: currentIndex,
                  children: List.generate(4, (index) => _getPage(index)),
                ),
                const AnnouncementModalOrchestrator(),
              ],
            ),
            bottomNavigationBar: Semantics(
              label: 'Main Navigation Bar',
              container: true,
              child: NavigationBar(
                selectedIndex: currentIndex,
                onDestinationSelected: (index) {
                  ref.read(mainNavigationIndexProvider.notifier).state = index;
                },
                destinations: const [
                  NavigationDestination(
                    icon: _NavBadgeIcon(
                      icon: Icons.home_outlined,
                      module: null,
                      semanticLabel: 'Home',
                    ),
                    selectedIcon: _NavBadgeIcon(
                      icon: Icons.home_rounded,
                      module: null,
                      semanticLabel: 'Home',
                    ),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: _NavBadgeIcon(
                      icon: Icons.storefront_outlined,
                      module: 'marketplace',
                      semanticLabel: 'Marketplace',
                    ),
                    selectedIcon: _NavBadgeIcon(
                      icon: Icons.storefront_rounded,
                      module: 'marketplace',
                      semanticLabel: 'Marketplace',
                    ),
                    label: 'Market',
                  ),
                  NavigationDestination(
                    icon: _NavBadgeIcon(
                      icon: Icons.home_work_outlined,
                      module: 'housing',
                      semanticLabel: 'Housing',
                    ),
                    selectedIcon: _NavBadgeIcon(
                      icon: Icons.home_work_rounded,
                      module: 'housing',
                      semanticLabel: 'Housing',
                    ),
                    label: 'Housing',
                  ),
                  NavigationDestination(
                    icon: _NavBadgeIcon(
                      icon: Icons.chat_bubble_outline_rounded,
                      isChat: true,
                      semanticLabel: 'Messages',
                    ),
                    selectedIcon: _NavBadgeIcon(
                      icon: Icons.chat_bubble_rounded,
                      isChat: true,
                      semanticLabel: 'Messages',
                    ),
                    label: 'Chat',
                  ),
                ],
              ),
            ),
          ),
          Consumer(
            builder: (context, ref, child) {
              final authControllerState = ref.watch(authControllerProvider);
              if (authControllerState.isLoading) {
                return Container(
                  color: Colors.black45,
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }
}

/// Isolated Badge widget to prevent full NavigationBar rebuilds on notification updates.
class _NavBadgeIcon extends ConsumerWidget {
  final IconData icon;
  final String? module;
  final bool isChat;
  final String semanticLabel;

  const _NavBadgeIcon({
    required this.icon,
    this.module,
    this.isChat = false,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int count;
    if (isChat) {
      final currentUserId = ref.watch(authStateProvider).valueOrNull?.uid ?? '';
      count = ref.watch(totalUnreadChatCountProvider(currentUserId)).valueOrNull ?? 0;
    } else {
      count = ref.watch(unreadNotificationsCountProvider(module)).valueOrNull ?? 0;
    }

    final iconWidget = Icon(icon, semanticLabel: semanticLabel);

    if (count <= 0) return iconWidget;

    return Badge(
      label: Text(count > 9 ? '9+' : '$count'),
      child: iconWidget,
    );
  }
}
