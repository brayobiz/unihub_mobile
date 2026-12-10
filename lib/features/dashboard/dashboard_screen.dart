import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/category_utils.dart';
import '../auth/shared/providers.dart';
import '../marketplace/domain/models/listing.dart';
import '../marketplace/shared/providers.dart';
import '../housing/shared/providers.dart';
import '../housing/domain/models/roommate_profile.dart';
import '../housing/domain/models/housing_listing.dart';
import '../notes/domain/models/note.dart';
import '../shared/feed_repository.dart';
import '../housing/presentation/widgets/housing_card.dart';
import '../notes/shared/providers.dart';
import '../../widgets/app_drawer.dart';
import '../../models/feed_type.dart';
import '../../widgets/notification_badge.dart';
import '../../widgets/universal_search_bar.dart';
import '../../core/widgets/optimized_image.dart';
import 'controllers/smart_feed_controller.dart';
import '../../services/notification_service.dart';
import '../../services/history_service.dart';
import '../announcements/presentation/widgets/announcement_display.dart';
import '../campus_filter/presentation/widgets/campus_filter_selector.dart';
import '../ads/ads_module.dart';
import '../../core/widgets/error_view.dart';
import '../../core/utils/navigation_utils.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).requestPermission();
      ref.read(historyServiceProvider).updateLastVisit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        color: theme.colorScheme.primary,
        backgroundColor: theme.colorScheme.surface,
        strokeWidth: 2.5,
        displacement: 40,
        onRefresh: () async {
          ref.invalidate(smartFeedProvider);
          ref.invalidate(housingListingsProvider);
          ref.invalidate(notesListingsProvider);
          ref.invalidate(newItemsSummaryProvider);
          ref.invalidate(trendingFeedProvider);
          ref.invalidate(topHousingProvider);

          // Smooth animation delay for a fluid pull-to-refresh
          await Future.delayed(const Duration(milliseconds: 800));
        },
        child: const CustomScrollView(
          physics: BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            _DashboardAppBar(),
            
            // 1. Immediate Context & Discovery Tools
            const SliverToBoxAdapter(
              child: RelevantAnnouncementsWidget(),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 12),
                child: UniversalSearchBar(onTap: null),
              ),
            ),

            // 2. High-Priority Contextual Sections
            const SliverToBoxAdapter(child: _WhatsNewSection()),
            const SliverToBoxAdapter(child: _ContinueReadingSection()),
            
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 20),
                child: BannerAdWidget(),
              ),
            ),

            // 4. Content Discovery (The "Market" & "Housing")
            const SliverToBoxAdapter(child: _TrendingSection()),
            const SliverToBoxAdapter(child: _HousingPreviewSection()),

            // 4. User Archives (Saved)
            const SliverToBoxAdapter(child: _SavedItemsSection()),
            
            // 7. Global Campus Discovery Grid
            const _UlifyDiscoverFeed(),
            
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _DashboardAppBar extends ConsumerWidget {
  const _DashboardAppBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    final userData = ref.watch(appUserProvider.select((u) {
      final user = u.valueOrNull;
      if (user == null) return null;
      return (
        fullName: user.fullName,
        photoUrl: user.photoUrl,
        isEmailVerified: user.isEmailVerified,
      );
    }));

    String getGreeting() {
      final hour = DateTime.now().hour;
      if (hour < 12) return 'Good Morning';
      if (hour < 17) return 'Good Afternoon';
      return 'Good Evening';
    }

    IconData getGreetingIcon() {
      final hour = DateTime.now().hour;
      if (hour < 6) return Icons.nights_stay_rounded;
      if (hour < 12) return Icons.wb_sunny_rounded;
      if (hour < 17) return Icons.wb_cloudy_rounded;
      if (hour < 20) return Icons.wb_twilight_rounded;
      return Icons.nightlight_round;
    }

    Color getGreetingIconColor() {
      final hour = DateTime.now().hour;
      if (hour < 6) return Colors.indigoAccent.shade100;
      if (hour < 12) return Colors.amber;
      if (hour < 17) return Colors.lightBlueAccent.shade100;
      if (hour < 20) return Colors.orangeAccent;
      return Colors.yellow.shade200;
    }

    final String greetingText = '${getGreeting()}, ${userData?.fullName.split(' ').first ?? 'Student'}!';

    return SliverAppBar(
      pinned: true,
      toolbarHeight: 58,
      backgroundColor: theme.colorScheme.surface,
      elevation: 0,
      scrolledUnderElevation: 1,
      surfaceTintColor: theme.colorScheme.surfaceTint,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Builder(
        builder: (context) => Row(
          children: [
            InkWell(
              onTap: () => Scaffold.of(context).openDrawer(),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Icon(Icons.menu_rounded, color: theme.colorScheme.onSurface, size: 26),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          greetingText,
                          style: GoogleFonts.plusJakartaSans(
                            color: theme.colorScheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        getGreetingIcon(),
                        color: getGreetingIconColor(),
                        size: 15,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const CampusFilterSelector(isCompact: true),
                ],
              ),
            ),
            if (userData != null && !userData.isEmailVerified) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => context.push('/verify-email'),
                child: Tooltip(
                  message: 'Verify Email',
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.mark_email_unread_rounded, color: Colors.amber.shade900, size: 14),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        Semantics(
          label: 'Notifications',
          button: true,
          child: NotificationBadge(iconColor: theme.colorScheme.onSurface),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => context.push('/profile'),
          child: Semantics(
            label: 'View Profile',
            button: true,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                backgroundImage: userData?.photoUrl != null ? CachedNetworkImageProvider(userData!.photoUrl!) : null,
                child: userData?.photoUrl == null 
                    ? Text(
                        userData?.fullName.isNotEmpty == true ? userData!.fullName[0].toUpperCase() : 'U',
                        style: TextStyle(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}



class _WhatsNewSection extends ConsumerWidget {
  const _WhatsNewSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(newItemsSummaryProvider);

    return summaryAsync.when(
      data: (summary) {
        if (summary.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.highlightAmberBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.highlightAmberBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                  child: const Icon(Icons.star_rounded, color: Colors.white, size: 14),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New since your last visit',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.orange.shade900,
                        ),
                      ),
                      Text(
                        summary.entries.map((e) => '${e.value} ${e.key}').join(', '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange.shade800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.orange.shade700),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _TrendingSection extends ConsumerWidget {
  const _TrendingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final trendingAsync = ref.watch(trendingFeedProvider);

    return trendingAsync.maybeWhen(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return _buildTrendingContent(context, theme, items);
      },
      orElse: () {
        // If we have data from a previous state (refreshing), keep showing it
        if (trendingAsync.hasValue && trendingAsync.value!.isNotEmpty) {
          return _buildTrendingContent(context, theme, trendingAsync.value!);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildTrendingContent(BuildContext context, ThemeData theme, List<SmartFeedItem> items) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Text(
                  'Trending Now',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_fire_department_rounded, size: 11, color: Colors.red.shade700),
                      const SizedBox(width: 4),
                      Text(
                        'HOT',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 190,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.take(5).length,
              itemBuilder: (context, index) {
                final item = items[index];
                final imageUrl = _getImageUrl(item);

                return GestureDetector(
                  onTap: () => _handleItemTap(context, item),
                  child: Container(
                    width: 155,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          child: Stack(
                            children: [
                              OptimizedImage(
                                imageUrl: imageUrl ?? CategoryUtils.getPlaceholder(item.model.type),
                                height: 95,
                                width: 155,
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    CategoryUtils.getIcon(item.model.type),
                                    size: 11,
                                    color: CategoryUtils.getColor(item.model.type),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.model.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                                  Text(
                                    item.model.subtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 10,
                                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String? _getImageUrl(SmartFeedItem item) {
    final data = item.originalData;
    if (data == null) return null;
    try {
      if (item.model.type == FeedType.marketplace) {
        return (data.imageUrls as List?)?.firstOrNull;
      } else if (item.model.type == FeedType.housing) {
        return (data.images as List?)?.firstOrNull;
      } else if (item.model.type == FeedType.community) {
        return (data.images as List?)?.firstOrNull;
      }
    } catch (_) {}
    return null;
  }
}

class _UlifyDiscoverFeed extends ConsumerWidget {
  const _UlifyDiscoverFeed();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final feedAsync = ref.watch(smartFeedProvider);

    return feedAsync.when(
      data: (items) {
        if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

        // Focus discovery on primary core features: Marketplace, Housing, Notes
        final coreItems = items.where((i) => 
          i.model.type == FeedType.marketplace || 
          i.model.type == FeedType.housing || 
          i.model.type == FeedType.notes
        ).toList();

        final displayItems = coreItems.isNotEmpty ? coreItems : items;

        return SliverMainAxisGroup(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Discover Goods & Services',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.explore_rounded, color: theme.colorScheme.primary, size: 20),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Explore marketplace items, campus housing, and study notes',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = displayItems[index];
                    return _DiscoverGridCard(
                      item: item,
                      onTap: () => _handleItemTap(context, item),
                    );
                  },
                  childCount: displayItems.length,
                ),
              ),
            ),
          ],
        );
      },
      loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
      error: (err, __) => SliverToBoxAdapter(
        child: ErrorView(
          error: err,
          onRetry: () => ref.invalidate(smartFeedProvider),
          isFullPage: false,
        ),
      ),
    );
  }
}

class _DiscoverGridCard extends StatelessWidget {
  final SmartFeedItem item;
  final VoidCallback onTap;

  const _DiscoverGridCard({
    required this.item,
    required this.onTap,
  });

  String? _getImageUrl() {
    final data = item.originalData;
    if (data == null) return null;
    try {
      if (item.model.type == FeedType.marketplace) {
        return (data.imageUrls as List?)?.firstOrNull;
      } else if (item.model.type == FeedType.housing) {
        return (data.images as List?)?.firstOrNull;
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = _getImageUrl();
    final color = CategoryUtils.getColor(item.model.type);
    final icon = CategoryUtils.getIcon(item.model.type);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Image / Visual Preview Container
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  children: [
                    if (imageUrl != null && imageUrl.isNotEmpty)
                      OptimizedImage(
                        imageUrl: imageUrl,
                        height: double.infinity,
                        width: double.infinity,
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.15),
                              color.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Icon(icon, color: color, size: 36),
                        ),
                      ),
                    
                    // Category Badge (Top Left)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, color: Colors.white, size: 10),
                            const SizedBox(width: 4),
                            Text(
                              item.model.type.name.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Bottom Info Container
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.model.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.model.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class _HousingPreviewSection extends ConsumerWidget {
  const _HousingPreviewSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final listingsAsync = ref.watch(topHousingProvider);

    return listingsAsync.when(
      data: (listings) {
        if (listings.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Nearby Housing',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/housing'),
                      child: Text(
                        'View All',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.indigo.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: listings.length > 5 ? 5 : listings.length,
                  itemBuilder: (context, index) => SizedBox(
                    width: 190,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: HousingCard(
                        listing: listings[index],
                        isCompact: true,
                        onTap: () => NavigationUtils.pushDebounced(context, '/housing-detail/${listings[index].id}', extra: listings[index]),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }
}



void _handleItemTap(BuildContext context, SmartFeedItem item) {
  if (item.model.type == FeedType.housing) {
    if (item.originalData is RoommateProfile) {
      NavigationUtils.pushDebounced(context, '/roommates');
    } else if (item.originalData is HousingListing) {
      final h = item.originalData as HousingListing;
      NavigationUtils.pushDebounced(context, '/housing-detail/${h.id}', extra: h);
    }
  } else if (item.model.type == FeedType.notes) {
    if (item.originalData is NoteListing) {
      final n = item.originalData as NoteListing;
      NavigationUtils.pushDebounced(context, '/note-detail/${n.id}', extra: n);
    }
  } else if (item.model.type == FeedType.marketplace) {
    if (item.originalData is Listing) {
      final l = item.originalData as Listing;
      NavigationUtils.pushDebounced(context, '/listing-detail/${l.id}', extra: l);
    }
  } else if (item.model.type == FeedType.community) {
    if (item.originalData is FeedItem) {
      final f = item.originalData as FeedItem;
      NavigationUtils.pushDebounced(context, '/community-detail/${f.id}', extra: f);
    }
  }
}

class _ContinueReadingSection extends ConsumerWidget {
  const _ContinueReadingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final historyAsync = ref.watch(studyHistoryProvider);

    return historyAsync.when(
      data: (history) {
        if (history.isEmpty) return const SizedBox.shrink();

        final recent = history.first;
        final noteAsync = ref.watch(noteByIdProvider(recent.noteId));

        return noteAsync.when(
          data: (note) {
            if (note == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Continue Reading',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.highlightTealBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.description_rounded, color: AppColors.secondary, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  note.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${note.unitCode} • Page ${recent.lastPage + 1}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                    fontSize: 12.5
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: () => context.push('/note-detail/${note.id}', extra: note),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Resume', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}



class _SavedItemsSection extends ConsumerWidget {
  const _SavedItemsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final allSavedListings = ref.watch(savedListingsProvider).valueOrNull ?? [];
    final savedListings = allSavedListings.where((l) => l.status == ListingStatus.active).toList();
    final savedHousing = ref.watch(savedHousingProvider).valueOrNull ?? [];

    if (savedListings.isEmpty && savedHousing.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              'Saved Items',
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          SizedBox(
            height: 170,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: (savedHousing.length > 3 ? 3 : savedHousing.length) + 
                         (savedListings.length > 3 ? 3 : savedListings.length),
              itemBuilder: (context, index) {
                final limitedHousing = savedHousing.take(3).toList();
                final limitedListings = savedListings.take(3).toList();
                
                if (index < limitedHousing.length) {
                  final h = limitedHousing[index];
                  return _SavedItemCard(
                    title: h.title,
                    subtitle: 'KES ${h.rent.toInt()}',
                    imageUrl: h.images.isNotEmpty ? h.images.first : null,
                    onTap: () => context.push('/housing-detail/${h.id}', extra: h),
                  );
                } else {
                  final l = limitedListings[index - limitedHousing.length];
                  return _SavedItemCard(
                    title: l.title,
                    subtitle: 'KES ${l.price.toInt()}',
                    imageUrl: l.imageUrls.isNotEmpty ? l.imageUrls.first : null,
                    onTap: () => context.push('/listing-detail/${l.id}', extra: l),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedItemCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final VoidCallback onTap;

  const _SavedItemCard({
    required this.title,
    required this.subtitle,
    this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 135,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: imageUrl != null 
                ? OptimizedImage(
                    imageUrl: imageUrl!, 
                    height: 95, 
                    width: 135, 
                    fit: BoxFit.cover,
                    thumbnailWidth: 300,
                  )
                : Container(
                    height: 95, 
                    width: 135, 
                    color: theme.colorScheme.surfaceContainerHighest, 
                    child: Icon(Icons.image_outlined, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5), size: 20)
                  ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title, 
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 11.5), 
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle, 
                    style: TextStyle(
                      fontSize: 10.5,
                      color: theme.colorScheme.primary, 
                      fontWeight: FontWeight.w700
                    )
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
