import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../app/theme/app_colors.dart';
import '../auth/shared/providers.dart';
import 'feed_repository.dart';
import '../../widgets/feed/feed_card.dart';

class FeedItemDetailScreen extends ConsumerWidget {
  final FeedItem? item;
  final String itemId;

  const FeedItemDetailScreen({
    super.key, 
    this.item, 
    required this.itemId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final feedAsync = ref.watch(feedItemByIdProvider(itemId));

    return feedAsync.when(
      data: (feedItem) {
        final currentItem = feedItem ?? item;
        if (currentItem == null) {
          return const Scaffold(body: Center(child: Text('Post no longer available.')));
        }

        final user = ref.watch(appUserProvider).valueOrNull;
        
        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            backgroundColor: theme.colorScheme.surface,
            elevation: 0,
            title: Text(
              'Post Details',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: theme.colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
          ),
          body: _GenericDetailView(item: currentItem, user: user),
        );
      },
      loading: () => item != null 
          ? _buildInitialState(item!) 
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(body: Center(child: Text('Error: $err'))),
    );
  }

  Widget _buildInitialState(FeedItem item) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post Details')),
      body: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _GenericDetailView extends ConsumerWidget {
  final FeedItem item;
  final dynamic user;

  const _GenericDetailView({required this.item, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: FeedCard(
                    item: item,
                    isFullView: true,
                    isLiked: user != null && item.likedBy.contains(user.uid),
                    showDelete: user != null && item.authorId == user.uid,
                    onLike: () => ref.read(feedRepositoryProvider).toggleLike(item.id, user.uid),
                    onDelete: () {
                      ref.read(feedRepositoryProvider).deleteFeedItem(item.id);
                      Navigator.pop(context);
                    },
                  ),
                ),
                _CommentsList(item: item),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        _CommentInput(item: item, user: user),
      ],
    );
  }
}

class _CommentsList extends ConsumerWidget {
  final FeedItem item;
  const _CommentsList({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final commentsAsync = ref.watch(commentsStreamProvider(item.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text('Replies', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${item.commentsCount}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        commentsAsync.when(
          data: (comments) => comments.isEmpty
              ? _buildEmptyState(theme)
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    return _CommentTile(comment: comments[index]);
                  },
                ),
          loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
          error: (err, _) => const Center(child: Text('Error loading replies')),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 48, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Text('No replies yet. Be the first!', 
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _CommentInput extends ConsumerStatefulWidget {
  final FeedItem item;
  final dynamic user;
  const _CommentInput({required this.item, required this.user});

  @override
  ConsumerState<_CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends ConsumerState<_CommentInput> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.user;
    if (user == null) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              maxLines: null,
              decoration: InputDecoration(
                hintText: 'Add a reply...',
                hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () {
              if (_commentController.text.trim().isNotEmpty) {
                ref.read(feedRepositoryProvider).addComment(
                  itemId: widget.item.id,
                  userId: user.uid,
                  userName: user.fullName ?? 'User',
                  userPhotoUrl: user.photoUrl,
                  text: _commentController.text.trim(),
                );
                _commentController.clear();
                FocusScope.of(context).unfocus();
              }
            },
            icon: const Icon(Icons.send_rounded),
            style: IconButton.styleFrom(backgroundColor: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Map<String, dynamic> comment;
  const _CommentTile({required this.comment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userName = comment['userName'] ?? 'User';
    final userPhotoUrl = comment['userPhotoUrl'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            backgroundImage: userPhotoUrl != null ? CachedNetworkImageProvider(userPhotoUrl) : null,
            child: userPhotoUrl == null 
                ? const Icon(Icons.person_rounded, size: 14, color: AppColors.primary)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(userName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 2),
                Text(comment['text'] ?? '', style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
