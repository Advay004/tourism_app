class AdminMember {
  final String id;
  final String name;
  final String role;
  final String roleLabel;
  final String mobile;
  final String email;
  final String memberId;
  final String propertyName;
  final String membershipStatus;
  final String validTill;
  final bool isActivated;

  const AdminMember({
    required this.id,
    required this.name,
    required this.role,
    required this.roleLabel,
    required this.mobile,
    required this.email,
    required this.memberId,
    required this.propertyName,
    required this.membershipStatus,
    required this.validTill,
    required this.isActivated,
  });

  factory AdminMember.fromJson(Map<String, dynamic> json) {
    return AdminMember(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'member',
      roleLabel: json['role_label']?.toString() ?? json['role']?.toString() ?? 'Member',
      mobile: json['mobile']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      memberId: json['member_id']?.toString() ?? '',
      propertyName: json['property_name']?.toString() ?? '',
      membershipStatus: json['membership_status']?.toString() ?? '',
      validTill: json['valid_till']?.toString() ?? '',
      isActivated: json['is_activated'] == true,
    );
  }
}
