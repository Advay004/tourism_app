enum UserRole {
  president,
  secretary,
  treasurer,
  executiveCommittee,
  techCoordinator,
  member,
  representative,
  applicant,
  systemAdmin,
  auditor,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.president:
        return 'President';
      case UserRole.secretary:
        return 'Secretary';
      case UserRole.treasurer:
        return 'Treasurer';
      case UserRole.executiveCommittee:
        return 'Executive Committee Member';
      case UserRole.techCoordinator:
        return 'Technology Coordinator';
      case UserRole.member:
        return 'Member';
      case UserRole.representative:
        return 'Representative / General Manager';
      case UserRole.applicant:
        return 'Applicant';
      case UserRole.systemAdmin:
        return 'System Administrator';
      case UserRole.auditor:
        return 'Auditor / Read-only';
    }
  }

  /// Whether this role can create/publish notices, events, and meetings.
  bool get canPublishNoticesAndEvents {
    return this == UserRole.president ||
        this == UserRole.secretary ||
        this == UserRole.executiveCommittee;
  }

  /// Whether this role can inspect all association properties and owners.
  bool get canViewAllProperties {
    return this == UserRole.president || this == UserRole.secretary;
  }

  /// Stable value used when talking to the backend.
  String get apiValue {
    switch (this) {
      case UserRole.president:
        return 'president';
      case UserRole.secretary:
        return 'secretary';
      case UserRole.treasurer:
        return 'treasurer';
      case UserRole.executiveCommittee:
        return 'executive_committee';
      case UserRole.techCoordinator:
        return 'tech_coordinator';
      case UserRole.member:
        return 'member';
      case UserRole.representative:
        return 'representative';
      case UserRole.applicant:
        return 'applicant';
      case UserRole.systemAdmin:
        return 'system_admin';
      case UserRole.auditor:
        return 'auditor';
    }
  }

  /// Accepts the API values above plus common aliases.
  static UserRole fromApi(String? value) {
    final normalized = (value ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\-/]+'), '_');

    switch (normalized) {
      case 'president':
        return UserRole.president;
      case 'secretary':
        return UserRole.secretary;
      case 'treasurer':
        return UserRole.treasurer;
      case 'executive_committee':
      case 'executive_committee_member':
      case 'committee':
      case 'ec_member':
        return UserRole.executiveCommittee;
      case 'tech_coordinator':
      case 'technology_coordinator':
      case 'technical_coordinator':
        return UserRole.techCoordinator;
      case 'representative':
      case 'general_manager':
      case 'representative_general_manager':
        return UserRole.representative;
      case 'applicant':
        return UserRole.applicant;
      case 'system_admin':
      case 'system_administrator':
      case 'admin':
        return UserRole.systemAdmin;
      case 'auditor':
      case 'read_only':
      case 'readonly':
        return UserRole.auditor;
      case 'member':
      default:
        return UserRole.member;
    }
  }
}

class UserModel {
  final String id;
  final String name;
  final UserRole role;
  final String propertyName;
  final String propertyCategory;
  final int roomCount;
  final String mobileNumber;
  final String email;
  final String memberId;
  final String membershipStatus;
  final String validTill;
  final String? avatarUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.role,
    required this.propertyName,
    required this.propertyCategory,
    required this.roomCount,
    required this.mobileNumber,
    required this.email,
    required this.memberId,
    required this.membershipStatus,
    required this.validTill,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _asString(json['id'] ?? json['user_id']),
      name: _asString(json['name'] ?? json['full_name']),
      role: UserRoleExtension.fromApi(
        json['role']?.toString() ?? json['role_name']?.toString(),
      ),
      propertyName: _asString(
        json['property_name'] ?? json['propertyName'] ?? json['property'],
      ),
      propertyCategory: _asString(
        json['property_category'] ?? json['propertyCategory'],
      ),
      roomCount: _asInt(json['room_count'] ?? json['roomCount']),
      mobileNumber: _asString(
        json['mobile'] ?? json['mobile_number'] ?? json['mobileNumber'],
      ),
      email: _asString(json['email']),
      memberId: _asString(json['member_id'] ?? json['memberId']),
      membershipStatus:
          _asString(json['membership_status'] ?? json['membershipStatus']),
      validTill: _asString(json['valid_till'] ?? json['validTill']),
      avatarUrl: _asNullableString(json['avatar_url'] ?? json['avatarUrl']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role.apiValue,
      'property_name': propertyName,
      'property_category': propertyCategory,
      'room_count': roomCount,
      'mobile': mobileNumber,
      'email': email,
      'member_id': memberId,
      'membership_status': membershipStatus,
      'valid_till': validTill,
      'avatar_url': avatarUrl,
    };
  }

  static String _asString(Object? value) {
    if (value == null) return '';
    return value.toString();
  }

  static String? _asNullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Used by the offline demo mode so every role can be exercised without a
  /// backend.
  factory UserModel.demoAccount({
    required UserRole role,
    required String id,
    required String name,
    required String mobileNumber,
    required String memberId,
    required String propertyName,
    required String propertyCategory,
  }) {
    final emailSlug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');

    return UserModel(
      id: id,
      name: name,
      role: role,
      propertyName: propertyName,
      propertyCategory: propertyCategory,
      roomCount: 50,
      mobileNumber: mobileNumber,
      email: '$emailSlug@cheraitourism.com',
      memberId: memberId,
      membershipStatus: 'Active',
      validTill: '31 Aug 2026',
      avatarUrl: null,
    );
  }

  static final UserModel demoUser = UserModel.demoAccount(
    role: UserRole.president,
    id: 'usr_001',
    name: 'Vinoj M.V.',
    mobileNumber: '9876543210',
    memberId: 'CTM-PR-001',
    propertyName: 'Cherai Beach Resorts',
    propertyCategory: '5 Star Beach Resort',
  );
}
