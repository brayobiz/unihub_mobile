import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:unihub_mobile/app/theme/app_colors.dart';
import 'package:unihub_mobile/features/auth/shared/providers.dart';
import 'package:unihub_mobile/core/widgets/optimized_image.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/models/listing.dart';
import '../../shared/providers.dart';
import '../../../chat/domain/models/chat_context.dart';
import 'package:unihub_mobile/core/utils/navigation_utils.dart';

class MarketplaceCard extends ConsumerWidget {
  final Listing listing;
  final int index;
  final String? heroTag;
  
  const MarketplaceCard({
    super.key, 
    required this.listing, 
    required this.index,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUserId = ref.watch(firebaseAuthProvider).currentUser?.uid;
    final isOwner = currentUserId == listing.sellerId;
    
    // Optimization: only watch current user ID for actions
    final uid = ref.watch(appUserProvider.select((user) => user.valueOrNull?.uid));
    
    final isSaved = ref.watch(savedListingsProvider.select((value) => 
      value.valueOrNull?.any((l) => l.id == listing.id) ?? false
    ));
    
    final effectiveHeroTag = heroTag ?? 'listing_img_${listing.id}_$index';

    return RepaintBoundary(
      child: Semantics(
        label: 'Listing: ${listing.title}, KES ${NumberFormat('#,###').format(listing.price)}. Condition: ${listing.condition.name}. From ${listing.sellerName}.',
        hint: 'Tap to view listing details',
        button: true,
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                NavigationUtils.pushDebounced(context, '/listing-detail/${listing.id}', extra: {
                  'listing': listing,
                  'heroTag': effectiveHeroTag,
                });
              },
              borderRadius: BorderRadius.circular(16),
              splashColor: theme.colorScheme.primary.withValues(alpha: 0.05),
              highlightColor: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Hero(
                          tag: effectiveHeroTag,
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.05),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            child: listing.imageUrls.isNotEmpty
                                ? OptimizedImage(
                                    imageUrl: listing.imageUrls.first,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    thumbnailWidth: 400,
                                  )
                                : Center(
                                    child: Icon(
                                      Icons.shopping_bag_outlined,
                                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                                      size: 40,
                                    ),
                                  ),
                          ),
                        ),
                        if (listing.isFeatured == true || listing.isSponsored == true)
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: listing.isSponsored ? Colors.purple : AppColors.warning,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: (listing.isSponsored ? Colors.purple : AppColors.warning).withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                listing.isSponsored ? 'SPONSORED' : 'FEATURED',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        
                        if (listing.status != ListingStatus.active || DateTime.now().difference(listing.createdAt).inHours < 48)
                          Positioned(
                            bottom: 10,
                            left: 10,
                            child: _buildStatusBadge(listing),
                          ),

                        Positioned(
                          top: 6,
                          right: 6,
                          child: isOwner 
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildActionIcon(
                                    context,
                                    icon: Icons.edit_outlined,
                                    color: theme.colorScheme.primary,
                                    onTap: () => context.push('/add-listing', extra: listing),
                                  ),
                                  const SizedBox(width: 4),
                                  _buildActionIcon(
                                    context,
                                    icon: Icons.delete_outline,
                                    color: AppColors.error,
                                    onTap: () => _confirmDelete(context, ref, listing),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildActionIcon(
                                    context,
                                    icon: Icons.share_outlined,
                                    color: theme.colorScheme.onSurfaceVariant,
                                    onTap: () => _shareListing(context, ref),
                                  ),
                                  const SizedBox(width: 4),
                                  _buildActionIcon(
                                    context,
                                    icon: isSaved ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                                    color: isSaved ? AppColors.error : theme.colorScheme.onSurfaceVariant,
                                    onTap: () {
                                      if (uid != null) {
                                        ref.read(marketplaceRepositoryProvider).toggleSaveListing(uid, listing.id);
                                      }
                                    },
                                  ),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold, 
                            fontSize: 14,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'KES ${NumberFormat('#,###').format(listing.price)}',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormatter.formatRelative(listing.createdAt),
                              style: TextStyle(
                                fontSize: 9,
                                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (listing.viewsCount > 10)
                              Row(
                                children: [
                                  Icon(Icons.visibility_outlined, size: 10, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${NumberFormat.compact().format(listing.viewsCount)} views',
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Consumer(
                          builder: (context, ref, child) {
                            final sellerAsync = ref.watch(publicUserProvider(listing.sellerId));
                            return sellerAsync.when(
                              data: (seller) {
                                final isBusiness = seller.accountType == 'business';
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 11,
                                          backgroundColor: isBusiness 
                                              ? AppColors.business.withValues(alpha: 0.1)
                                              : theme.colorScheme.primary.withValues(alpha: 0.1),
                                          backgroundImage: seller.photoUrl != null 
                                              ? CachedNetworkImageProvider(seller.photoUrl!)
                                              : null,
                                          child: seller.photoUrl == null
                                            ? Text(
                                                seller.fullName.isNotEmpty ? seller.fullName[0].toUpperCase() : '?',
                                                style: TextStyle(
                                                  fontSize: 10, 
                                                  fontWeight: FontWeight.bold, 
                                                  color: isBusiness ? AppColors.business : theme.colorScheme.primary
                                                ),
                                              )
                                            : null,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isBusiness 
                                                ? (seller.businessName ?? seller.fullName) 
                                                : seller.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.colorScheme.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isBusiness)
                                          const Icon(Icons.verified, color: AppColors.businessGold, size: 14)
                                        else if (seller.isVerifiedSeller)
                                          Icon(Icons.verified, color: theme.colorScheme.primary, size: 14),
                                        if (seller.hasActiveWarning)
                                          const Padding(
                                            padding: EdgeInsets.only(left: 4),
                                            child: Icon(Icons.report_problem_rounded, color: Colors.orange, size: 14),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isBusiness 
                                            ? AppColors.businessGold.withValues(alpha: 0.15)
                                            : (seller.displayTrustScore > 80 ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6),
                                        border: isBusiness 
                                            ? Border.all(color: AppColors.businessGold.withValues(alpha: 0.3))
                                            : Border.all(color: (seller.displayTrustScore > 80 ? Colors.green : Colors.orange).withValues(alpha: 0.2)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isBusiness ? Icons.business_center_rounded : Icons.verified_user_rounded, 
                                            size: 11, 
                                            color: isBusiness ? AppColors.business : (seller.displayTrustScore > 80 ? Colors.green : Colors.orange)
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isBusiness ? 'BUSINESS PRO' : '${seller.displayTrustScore.toInt()}% TRUST',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: isBusiness ? AppColors.business : (seller.displayTrustScore > 80 ? Colors.green.shade700 : Colors.orange.shade900),
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                              loading: () => const SizedBox(height: 24),
                              error: (_, __) => Text(
                                'By Student',
                                style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionIcon(BuildContext context, {required IconData icon, required Color color, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(10),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: 16),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(Listing listing) {
    Color color;
    String label;
    final isRecent = DateTime.now().difference(listing.createdAt).inHours < 48;

    if (listing.status == ListingStatus.sold) {
      color = AppColors.error;
      label = 'SOLD';
    } else if (listing.status == ListingStatus.reserved) {
      color = Colors.orange;
      label = 'RESERVED';
    } else if (isRecent) {
      color = AppColors.secondary;
      label = 'NEW';
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Listing listing) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Listing'),
        content: const Text('This will permanently remove this item from the marketplace.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final user = ref.read(appUserProvider).valueOrNull;
                if (user == null) return;
                await ref.read(marketplaceRepositoryProvider).deleteListing(listing.id, user.uid);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Listing deleted successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete listing: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _shareListing(BuildContext context, WidgetRef ref) {
    final chatContext = ChatContext(
      type: 'marketplace',
      id: listing.id,
      title: listing.title,
      thumbnail: listing.imageUrls.isNotEmpty ? listing.imageUrls.first : null,
      metadata: {'price': listing.price},
    );
    context.push('/share-to-chat', extra: chatContext);
    ref.read(marketplaceRepositoryProvider).recordShare(listing.id);
  }
}
