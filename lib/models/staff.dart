enum StaffRole { waiter, admin }

class Staff {
  const Staff({
    required this.id,
    required this.name,
    required this.pin,
    required this.role,
    this.email,
  });

  final String id;
  final String name;
  final String pin;
  final StaffRole role;
  final String? email;

  String get initials {
    final parts = name.split(' ').where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool get isWaiter => role == StaffRole.waiter;
  bool get isAdmin => role == StaffRole.admin;
}
