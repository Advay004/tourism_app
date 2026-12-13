class BenefitModel {
  final String id;
  final String category;
  final String title;
  final String partner;
  final String description;
  final String code;

  const BenefitModel({
    required this.id,
    required this.category,
    required this.title,
    required this.partner,
    required this.description,
    required this.code,
  });

  factory BenefitModel.fromJson(Map<String, dynamic> json) {
    return BenefitModel(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      partner: json['partner']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'partner': partner,
        'description': description,
        'code': code,
      };

  static const List<BenefitModel> demoBenefits = [
    BenefitModel(
      id: 'BEN-001',
      category: 'Dining',
      title: '20% OFF Seafood Feast',
      partner: 'Sunset Grill & Restaurant',
      description: 'Flat 20% discount on all food items for member guests.',
      code: 'SEAFOOD20',
    ),
    BenefitModel(
      id: 'BEN-002',
      category: 'Spas',
      title: '25% OFF Rejuvenation Package',
      partner: 'AyurMana Wellness Center',
      description:
          'Complimentary herbal steam session with any 60-min massage.',
      code: 'AYUR25',
    ),
    BenefitModel(
      id: 'BEN-003',
      category: 'Adventure',
      title: 'Buy 1 Get 1 Water Sports Voucher',
      partner: 'Cherai Aqua Sports Club',
      description: 'Jet ski & Speedboat adventure pass for resort guests.',
      code: 'AQUA2FOR1',
    ),
  ];
}
