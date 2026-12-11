import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/housing_listing.dart';
import '../../domain/models/vacancy_request.dart';
import '../../shared/providers.dart';
import '../../../auth/shared/providers.dart';
import '../../../shared/storage_repository.dart';

class AddHousingState {
  final String id;
  final String title;
  final String description;
  final double rent;
  final double deposit;
  final HousingType type;
  final String? university;
  final String location;
  final String distance;
  final List<File> selectedImages;
  final List<String> existingImages;
  final File? selectedVideo;
  final String? existingVideo;
  final List<String> amenities;
  final HousingStatus status;
  final PropertySource source;
  final GenderRestriction genderRestriction;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;
  
  final bool isEditing;
  final bool isLoading;
  final double uploadProgress;
  final String? error;

  AddHousingState({
    required this.id,
    this.title = '',
    this.description = '',
    this.rent = 0.0,
    this.deposit = 0.0,
    this.type = HousingType.hostel,
    this.university,
    this.location = '',
    this.distance = '',
    this.selectedImages = const [],
    this.existingImages = const [],
    this.selectedVideo,
    this.existingVideo,
    this.amenities = const [],
    this.status = HousingStatus.available,
    this.source = PropertySource.plugDiscovery,
    this.genderRestriction = GenderRestriction.mixed,
    this.latitude,
    this.longitude,
    DateTime? createdAt,
    this.isEditing = false,
    this.isLoading = false,
    this.uploadProgress = 0.0,
    this.error,
  }) : createdAt = createdAt ?? DateTime.now();

  AddHousingState copyWith({
    String? title,
    String? description,
    double? rent,
    double? deposit,
    HousingType? type,
    String? university,
    String? location,
    String? distance,
    List<File>? selectedImages,
    List<String>? existingImages,
    File? selectedVideo,
    String? existingVideo,
    List<String>? amenities,
    HousingStatus? status,
    PropertySource? source,
    GenderRestriction? genderRestriction,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    bool? isEditing,
    bool? isLoading,
    double? uploadProgress,
    String? error,
  }) {
    return AddHousingState(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      rent: rent ?? this.rent,
      deposit: deposit ?? this.deposit,
      type: type ?? this.type,
      university: university ?? this.university,
      location: location ?? this.location,
      distance: distance ?? this.distance,
      selectedImages: selectedImages ?? this.selectedImages,
      existingImages: existingImages ?? this.existingImages,
      selectedVideo: selectedVideo ?? this.selectedVideo,
      existingVideo: existingVideo ?? this.existingVideo,
      amenities: amenities ?? this.amenities,
      status: status ?? this.status,
      source: source ?? this.source,
      genderRestriction: genderRestriction ?? this.genderRestriction,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      isEditing: isEditing ?? this.isEditing,
      isLoading: isLoading ?? this.isLoading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      error: error,
    );
  }
}

class AddHousingController extends StateNotifier<AddHousingState> {
  final Ref _ref;

  AddHousingController(this._ref, {HousingListing? listing, VacancyRequest? opportunity})
      : super(_createInitialState(listing, opportunity));

  static AddHousingState _createInitialState(HousingListing? listing, VacancyRequest? opportunity) {
    if (listing != null) {
      return AddHousingState(
        id: listing.id,
        title: listing.title,
        description: listing.description,
        rent: listing.rent,
        deposit: listing.deposit,
        type: listing.type,
        university: listing.university,
        location: listing.location,
        distance: listing.distance,
        existingImages: listing.images,
        existingVideo: listing.videoUrl,
        amenities: listing.amenities,
        status: listing.status,
        source: listing.source,
        genderRestriction: listing.genderRestriction,
        latitude: listing.latitude,
        longitude: listing.longitude,
        createdAt: listing.createdAt,
        isEditing: true,
      );
    } else if (opportunity != null) {
      return AddHousingState(
        id: const Uuid().v4(),
        location: opportunity.location,
        description: opportunity.description,
        university: opportunity.university,
        type: opportunity.type,
        rent: opportunity.expectedRent,
        isEditing: false,
      );
    }
    return AddHousingState(id: const Uuid().v4(), isEditing: false);
  }

  void updateTitle(String val) => state = state.copyWith(title: val);
  void updateDescription(String val) => state = state.copyWith(description: val);
  void updateRent(double val) => state = state.copyWith(rent: val);
  void updateDeposit(double val) => state = state.copyWith(deposit: val);
  void updateType(HousingType val) => state = state.copyWith(type: val);
  void updateUniversity(String? val) => state = state.copyWith(university: val);
  void updateLocation(String val) => state = state.copyWith(location: val);
  void updateDistance(String val) => state = state.copyWith(distance: val);
  void updateGender(GenderRestriction val) => state = state.copyWith(genderRestriction: val);
  void updateSource(PropertySource val) => state = state.copyWith(source: val);
  
  void updateCoordinates(double? lat, double? lng) {
    state = state.copyWith(latitude: lat, longitude: lng);
  }

  void toggleAmenity(String amenity) {
    final current = List<String>.from(state.amenities);
    if (current.contains(amenity)) {
      current.remove(amenity);
    } else {
      current.add(amenity);
    }
    state = state.copyWith(amenities: current);
  }

  void addImages(List<File> files) {
    state = state.copyWith(selectedImages: [...state.selectedImages, ...files]);
  }

  void removeSelectedImage(File file) {
    state = state.copyWith(selectedImages: state.selectedImages.where((f) => f != file).toList());
  }

  void removeExistingImage(String url) {
    state = state.copyWith(existingImages: state.existingImages.where((u) => u != url).toList());
  }

  void setSelectedVideo(File? file) => state = state.copyWith(selectedVideo: file);

  Future<bool> submit() async {
    if (state.isLoading) return false;

    final trimmedTitle = state.title.trim();
    final trimmedLocation = state.location.trim();
    final trimmedDescription = state.description.trim();
    final trimmedDistance = state.distance.trim();

    if (trimmedTitle.isEmpty || state.rent <= 0 || trimmedLocation.isEmpty || state.university == null || state.university!.isEmpty) {
      state = state.copyWith(error: 'Please fill in all required fields');
      return false;
    }

    state = state.copyWith(isLoading: true, uploadProgress: 0.0, error: null);

    try {
      final user = _ref.read(appUserProvider).valueOrNull;
      if (user == null) throw Exception('User not authenticated');

      final imageUrls = [...state.existingImages];
      final remainingImages = List<File>.from(state.selectedImages);
      final uploadedImages = <File>[];
      String? videoUrl = state.existingVideo;

      final totalFiles = state.selectedImages.length + (state.selectedVideo != null ? 1 : 0);
      int uploadedCount = 0;

      for (var file in state.selectedImages) {
        final url = await _ref.read(storageRepositoryProvider).uploadFile(
          path: 'housing/${state.id}',
          id: 'img_${DateTime.now().millisecondsSinceEpoch}_$uploadedCount',
          file: file,
          onProgress: (sent, total) {
            state = state.copyWith(
              uploadProgress: (uploadedCount / totalFiles) + ((sent / total) / totalFiles),
            );
          },
        );
        imageUrls.add(url);
        uploadedImages.add(file);
        uploadedCount++;
      }

      // Incrementally update state to keep successfully uploaded photos on failure
      if (uploadedImages.isNotEmpty) {
        remainingImages.removeWhere((f) => uploadedImages.contains(f));
        state = state.copyWith(
          existingImages: imageUrls,
          selectedImages: remainingImages,
        );
      }

      if (state.selectedVideo != null) {
        videoUrl = await _ref.read(storageRepositoryProvider).uploadFile(
          path: 'housing/${state.id}',
          id: 'video_${DateTime.now().millisecondsSinceEpoch}',
          file: state.selectedVideo!,
          onProgress: (sent, total) {
            state = state.copyWith(
              uploadProgress: (uploadedCount / totalFiles) + ((sent / total) / totalFiles),
            );
          },
        );
        uploadedCount++;
        state = state.copyWith(
          existingVideo: videoUrl,
          selectedVideo: null,
        );
      }

      final listing = HousingListing(
        id: state.id,
        title: trimmedTitle,
        description: trimmedDescription,
        rent: state.rent,
        deposit: state.deposit,
        type: state.type,
        university: state.university ?? user.university ?? 'Unknown',
        campus: state.university ?? user.campus ?? 'Main Campus',
        location: trimmedLocation,
        distance: trimmedDistance,
        images: imageUrls,
        videoUrl: videoUrl,
        amenities: state.amenities,
        createdAt: state.createdAt,
        status: state.status,
        source: state.source,
        plugId: user.uid,
        plugName: user.fullName,
        plugPhotoUrl: user.photoUrl,
        isFurnished: state.amenities.contains('Furnished'),
        genderRestriction: state.genderRestriction,
        latitude: state.latitude,
        longitude: state.longitude,
      );

      final repo = _ref.read(housingRepositoryProvider);
      
      if (state.isEditing) {
        await repo.updateListing(listing);
      } else {
        await repo.createListing(listing);
      }

      state = state.copyWith(isLoading: false, uploadProgress: 1.0);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final addHousingControllerProvider = StateNotifierProvider.family<AddHousingController, AddHousingState, ({HousingListing? listing, VacancyRequest? opportunity})>((ref, args) {
  return AddHousingController(ref, listing: args.listing, opportunity: args.opportunity);
});
