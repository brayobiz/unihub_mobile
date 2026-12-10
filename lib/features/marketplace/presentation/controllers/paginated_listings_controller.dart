import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/paginated_state.dart';
import '../../../auth/shared/providers.dart';
import '../../domain/models/listing.dart';
import '../../domain/models/listing_filter.dart';
import '../../shared/providers.dart';

class PaginatedListingsController extends StateNotifier<PaginatedState<Listing>> {
  final Ref _ref;
  final ListingFilter _filter;
  StreamSubscription? _subscription;
  static const int _pageSize = 20;

  PaginatedListingsController(this._ref, this._filter) : super(PaginatedState(items: [])) {
    _init();
  }

  List<Listing> _filterBlocked(List<Listing> items) {
    // Note: We use read here because this is called inside listeners or async methods,
    // and we want the latest value without triggering a rebuild of the entire controller.
    final user = _ref.read(appUserProvider).valueOrNull;
    if (user == null || user.blockedUids.isEmpty) return items;
    return items.where((l) => !user.blockedUids.contains(l.sellerId)).toList();
  }

  void _init() {
    _subscription?.cancel();
    state = state.copyWith(isLoading: true, error: null);
    
    final bool hasClientFilters = (_filter.searchQuery.isNotEmpty) ||
                                  (_filter.selectedConditions.isNotEmpty) ||
                                  (_filter.categoryAttributes.isNotEmpty);

    // We only use stream for the FIRST page to keep it fresh
    _subscription = _ref.read(marketplaceRepositoryProvider).watchListings(
      limit: _pageSize,
      category: _filter.selectedCategory,
      conditions: _filter.selectedConditions,
      minPrice: _filter.priceRange?.start,
      maxPrice: _filter.priceRange?.end,
      searchQuery: _filter.searchQuery,
      sortBy: _filter.sortBy,
      status: _filter.status,
      categoryAttributes: _filter.categoryAttributes,
    ).listen((items) {
      if (mounted) {
        final filteredItems = _filterBlocked(items);
        // Only update if we are on the first page or it's the initial load
        if (state.items.length <= _pageSize) {
          state = state.copyWith(
            items: filteredItems,
            isLoading: false,
            hasMore: hasClientFilters ? items.isNotEmpty : items.length >= _pageSize,
            lastCursor: items.isNotEmpty ? items.last : null,
            error: null,
          );
        }
      }
    }, onError: (err) {
      if (mounted) {
        state = state.copyWith(isLoading: false, error: err);
      }
    });
  }

  void retry() {
    if (state.items.isEmpty) {
      _init();
    } else {
      fetchMore();
    }
  }

  Future<void> fetchMore() async {
    if (state.isFetchingMore || !state.hasMore || state.lastCursor == null) return;

    state = state.copyWith(isFetchingMore: true);
    try {
      final newItems = await _ref.read(marketplaceRepositoryProvider).getListings(
        limit: _pageSize,
        startAfter: state.lastCursor as Listing,
        category: _filter.selectedCategory,
        conditions: _filter.selectedConditions,
        minPrice: _filter.priceRange?.start,
        maxPrice: _filter.priceRange?.end,
        searchQuery: _filter.searchQuery,
        sortBy: _filter.sortBy,
        status: _filter.status,
        categoryAttributes: _filter.categoryAttributes,
      );
      
      if (mounted) {
        final filteredNewItems = _filterBlocked(newItems);
        // Avoid adding duplicates if the stream also pushed an item
        final existingIds = state.items.map((i) => i.id).toSet();
        final uniqueNewItems = filteredNewItems.where((i) => !existingIds.contains(i.id)).toList();

        final bool hasClientFilters = (_filter.searchQuery.isNotEmpty) ||
                                      (_filter.selectedConditions.isNotEmpty) ||
                                      (_filter.categoryAttributes.isNotEmpty);

        state = state.copyWith(
          items: [...state.items, ...uniqueNewItems],
          isFetchingMore: false,
          hasMore: hasClientFilters ? newItems.isNotEmpty : newItems.length >= _pageSize,
          lastCursor: newItems.isNotEmpty ? newItems.last : state.lastCursor,
        );
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(isFetchingMore: false, error: e);
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final paginatedListingsProvider = StateNotifierProvider.family<PaginatedListingsController, PaginatedState<Listing>, ListingFilter>((ref, filter) {
  // Watch the repository to ensure the controller is recreated and data is re-fetched
  // whenever the campus filter (which influences the repository) changes.
  ref.watch(marketplaceRepositoryProvider);
  return PaginatedListingsController(ref, filter);
});
