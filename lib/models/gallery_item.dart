class GalleryItem {
  final String id;
  final String title;
  final String category;
  final String? imageUrl;
  final String? assetPath;

  const GalleryItem({
    required this.id,
    required this.title,
    required this.category,
    this.imageUrl,
    this.assetPath,
  });

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    return GalleryItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Gallery',
      imageUrl: json['image_url']?.toString() ?? json['url']?.toString(),
    );
  }

  static const List<GalleryItem> demoItems = [
    GalleryItem(
      id: 'IMG-001',
      title: 'Cherai Beach at Golden Hour',
      category: 'Beach',
      assetPath: 'assets/images/cherai_beach.jpg',
    ),
    GalleryItem(
      id: 'IMG-002',
      title: 'Sunset over the Arabian Sea',
      category: 'Sunset',
      assetPath: 'assets/images/gallery_sunset.jpg',
    ),
    GalleryItem(
      id: 'IMG-003',
      title: 'Backwaters of Vypin',
      category: 'Backwaters',
      assetPath: 'assets/images/gallery_backwaters.jpg',
    ),
    GalleryItem(
      id: 'IMG-004',
      title: 'Resort Life in Cherai',
      category: 'Resorts',
      assetPath: 'assets/images/gallery_resort.jpg',
    ),
  ];
}
