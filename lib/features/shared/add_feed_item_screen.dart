import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/app_colors.dart';
import '../../models/feed_type.dart';
import 'add_feed_item_controller.dart';
import 'package:unihub_mobile/core/widgets/creation_success_dialog.dart';
import '../community/domain/models/community_categories.dart';

class AddFeedItemScreen extends ConsumerStatefulWidget {
  final FeedType type;
  const AddFeedItemScreen({super.key, required this.type});

  @override
  ConsumerState<AddFeedItemScreen> createState() => _AddFeedItemScreenState();
}

class _AddFeedItemScreenState extends ConsumerState<AddFeedItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final List<XFile> _selectedImages = [];
  String? _selectedCategory;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    final bool isDirty = _titleController.text.isNotEmpty || 
                        _contentController.text.isNotEmpty || 
                        _selectedImages.isNotEmpty;
    
    if (!isDirty) {
      Navigator.pop(context);
      return;
    }

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes'),
        content: const Text('You have unsaved changes. Are you sure you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (proceed == true && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    final content = _contentController.text.trim();

    if (content.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post content too short.'))
      );
      return;
    }

    final success = await ref.read(addFeedItemControllerProvider.notifier).submit(
      type: widget.type,
      title: _titleController.text.trim(),
      content: content,
      images: _selectedImages.map((e) => File(e.path)).toList(),
      category: _selectedCategory,
    );
      
    if (success && mounted) {
      const String successTitle = 'Post Shared!';
      const String successMsg = 'Your post is now visible in the community feed.';

      CreationSuccessDialog.show(
        context,
        title: successTitle,
        message: successMsg,
        onDone: () {
          if (mounted) {
            if (widget.type == FeedType.community) {
              context.go('/community');
            } else {
              context.pop();
            }
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(addFeedItemControllerProvider);
    
    const String title = 'Post to Community';

    ref.listen(addFeedItemControllerProvider, (previous, next) {
      if (next.error != null && next.error != previous?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!), backgroundColor: AppColors.error),
        );
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleBack();
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
          title: Text(title, 
            style: GoogleFonts.plusJakartaSans(
              color: theme.colorScheme.onSurface, 
              fontWeight: FontWeight.w700,
              fontSize: 18,
            )),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: _handleBack,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel(context, 'Post Details', Icons.title_rounded),
                const SizedBox(height: 16),
                _buildModernField(
                  context,
                  controller: _titleController,
                  hint: 'Title (optional)',
                ),
                const SizedBox(height: 24),
                _buildCommunityCategoryPicker(context),
                const SizedBox(height: 24),
                _buildModernField(
                  context,
                  controller: _contentController,
                  hint: 'What\'s on your mind?',
                  maxLines: 12,
                  maxLength: 2000,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Content cannot be empty';
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                if (state.isLoading)
                  Column(
                    children: [
                      LinearProgressIndicator(value: state.uploadProgress, color: theme.colorScheme.primary, minHeight: 6, borderRadius: BorderRadius.circular(4)),
                      const SizedBox(height: 8),
                      Text('Sharing your post... ${(state.uploadProgress * 100).toInt()}%', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600, fontSize: 12)),
                      const SizedBox(height: 24),
                    ],
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton(
                    onPressed: state.isLoading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      'Post Now', 
                      style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommunityCategoryPicker(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _showCommunityCategorySheet(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(
              _selectedCategory != null 
                  ? CommunityCategories.getIcon(_selectedCategory!) 
                  : Icons.category_outlined, 
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              _selectedCategory ?? 'Select a category',
              style: TextStyle(
                fontSize: 14,
                color: _selectedCategory == null 
                    ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5) 
                    : theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Icon(Icons.expand_more_rounded, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7), size: 18),
          ],
        ),
      ),
    );
  }

  void _showCommunityCategorySheet() {
    final theme = Theme.of(context);
    final categories = CommunityCategories.all;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select Category', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
            const SizedBox(height: 10),
            Text('Where does this post fit best?', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(CommunityCategories.getIcon(cat), color: theme.colorScheme.primary, size: 20),
                    ),
                    title: Text(cat, style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
                    trailing: _selectedCategory == cat ? Icon(Icons.check_circle, color: theme.colorScheme.primary) : null,
                    onTap: () {
                      setState(() => _selectedCategory = cat);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 10),
        Text(
          label,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildModernField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      validator: validator,
      style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5), fontWeight: FontWeight.w400),
        prefixIcon: icon != null ? Icon(icon, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)) : null,
        prefixText: prefixText,
        prefixStyle: TextStyle(fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.all(16),
        counterStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5), fontSize: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
      ),
    );
  }
}