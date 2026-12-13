class PropertyRoom {
  final String type;
  final String count;
  final String price;

  const PropertyRoom({
    required this.type,
    required this.count,
    required this.price,
  });

  factory PropertyRoom.fromJson(Map<String, dynamic> json) => PropertyRoom(
        type: json['type']?.toString() ?? '',
        count: json['count']?.toString() ?? '',
        price: json['price']?.toString() ?? '',
      );
}

class PropertyOutlet {
  final String name;
  final String description;

  const PropertyOutlet({required this.name, required this.description});

  factory PropertyOutlet.fromJson(Map<String, dynamic> json) => PropertyOutlet(
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
      );
}

class PropertyStaff {
  final String name;
  final String role;
  final String status;

  const PropertyStaff({
    required this.name,
    required this.role,
    required this.status,
  });

  factory PropertyStaff.fromJson(Map<String, dynamic> json) => PropertyStaff(
        name: json['name']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
        status: json['status']?.toString() ?? 'Active Access',
      );
}

class PropertyModel {
  final String id;
  final String name;
  final String category;
  final String location;
  final String district;
  final String registrationNo;
  final int roomCount;
  final List<PropertyRoom> rooms;
  final List<String> amenities;
  final List<PropertyOutlet> outlets;
  final List<PropertyOutlet> banquetHalls;
  final List<String> gallery;
  final List<PropertyStaff> staff;

  const PropertyModel({
    this.id = '',
    required this.name,
    required this.category,
    required this.location,
    required this.district,
    required this.registrationNo,
    required this.roomCount,
    required this.rooms,
    required this.amenities,
    required this.outlets,
    required this.banquetHalls,
    required this.gallery,
    required this.staff,
  });

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      registrationNo: json['registration_no']?.toString() ?? '',
      roomCount: _asInt(json['room_count'] ?? json['roomCount']),
      rooms: _list(json['rooms'], PropertyRoom.fromJson),
      amenities: (json['amenities'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      gallery: (json['gallery'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      outlets: _list(json['outlets'], PropertyOutlet.fromJson),
      banquetHalls: _list(json['banquet_halls'], PropertyOutlet.fromJson),
      staff: _list(json['staff'], PropertyStaff.fromJson),
    );
  }

  static int _asInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (value is! List) return <T>[];
    return value
        .whereType<Map>()
        .map((item) => fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static const PropertyModel emptyProperty = PropertyModel(
    name: '',
    category: '',
    location: '',
    district: '',
    registrationNo: '',
    roomCount: 0,
    rooms: [],
    amenities: [],
    gallery: [],
    outlets: [],
    banquetHalls: [],
    staff: [],
  );
  static const PropertyModel demoProperty = PropertyModel(
    name: 'Cherai Beach Resorts',
    category: '5 Star Beach Resort',
    location: 'Cherai Beach Road, Vypin Island',
    district: 'Ernakulam, Kerala - 683514',
    registrationNo: 'KTD-2024-CH-0891',
    roomCount: 50,
    rooms: [
      PropertyRoom(
        type: 'Beachfront Deluxe Rooms',
        count: '20 Units',
        price: '₹ 6,500 / night',
      ),
      PropertyRoom(
        type: 'Heritage Suite Villas',
        count: '15 Units',
        price: '₹ 9,500 / night',
      ),
      PropertyRoom(
        type: 'Garden Pool Villas',
        count: '15 Units',
        price: '₹ 12,000 / night',
      ),
    ],
    amenities: [
      'Swimming Pool',
      'Ayurvedic Spa',
      'Free High-Speed WiFi',
      'Direct Beach Access',
    ],
    gallery: [],
    outlets: [
      PropertyOutlet(
        name: 'Sunset Grill & Seafood',
        description: 'Multi-cuisine Beachfront Restaurant',
      ),
      PropertyOutlet(
        name: 'Waves Coffee & Bakery',
        description: '24/7 All-day Dining Cafe',
      ),
      PropertyOutlet(
        name: 'Ocean Breeze Ayurvedic Spa',
        description: 'Wellness & Rejuvenation',
      ),
    ],
    banquetHalls: [
      PropertyOutlet(
        name: 'Grand Ballroom',
        description: 'Capacity: 350 Guests • Air Conditioned • AV Ready',
      ),
      PropertyOutlet(
        name: 'Beachfront Lawns',
        description: 'Capacity: 600 Guests • Outdoor Weddings & Tourism Galas',
      ),
    ],
    staff: [
      PropertyStaff(
        name: 'Rajesh Kumar',
        role: 'General Manager',
        status: 'Active Access',
      ),
      PropertyStaff(
        name: 'Anjali Nair',
        role: 'Front Desk Operations',
        status: 'Active Access',
      ),
      PropertyStaff(
        name: 'Suresh V.',
        role: 'Security & Operations',
        status: 'Active Access',
      ),
    ],
  );
}
