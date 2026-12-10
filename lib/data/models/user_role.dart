enum UserRole {
  customer,
  admin;

  static UserRole fromString(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == 'admin') {
      return UserRole.admin;
    }
    return UserRole.customer;
  }

  String get apiValue => name;

  String get label => switch (this) {
    UserRole.admin => 'Admin',
    UserRole.customer => 'Customer',
  };
}
