class DirectoryMember {
  final String id;
  final String name;
  final String role;
  final String propertyName;
  final String mobile;
  final String email;

  const DirectoryMember({
    required this.id,
    required this.name,
    required this.role,
    required this.propertyName,
    required this.mobile,
    required this.email,
  });

  factory DirectoryMember.fromJson(Map<String, dynamic> json) {
    return DirectoryMember(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      propertyName:
          json['property_name']?.toString() ?? json['propertyName']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  static const List<DirectoryMember> demoMembers = [
    DirectoryMember(
      id: 'usr_001',
      name: 'Vinoj M.V.',
      role: 'President',
      propertyName: 'Cherai Beach Resorts',
      mobile: '9876543210',
      email: 'vinoj@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_002',
      name: 'Shaju Antony',
      role: 'Secretary',
      propertyName: 'Blue Waters Resort',
      mobile: '9876543211',
      email: 'shaju@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_003',
      name: 'Saiju T.V.',
      role: 'Treasurer',
      propertyName: 'Sea Lagoon Health Resort',
      mobile: '9876543212',
      email: 'saiju@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_004',
      name: 'Anoop Kumar',
      role: 'Executive Committee Member',
      propertyName: 'Cherai Palace',
      mobile: '9876543213',
      email: 'anoop@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_005',
      name: 'Rahul Nair',
      role: 'Technology Coordinator',
      propertyName: 'Lagoon Bay Resort',
      mobile: '9876543214',
      email: 'rahul@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_006',
      name: 'Deepak Menon',
      role: 'Member',
      propertyName: 'Palm Shore Homestay',
      mobile: '9876543215',
      email: 'deepak@cheraitourism.com',
    ),
    DirectoryMember(
      id: 'usr_007',
      name: 'Priya Thomas',
      role: 'Representative / General Manager',
      propertyName: 'Backwater Retreat',
      mobile: '9876543216',
      email: 'priya@cheraitourism.com',
    ),
  ];
}
