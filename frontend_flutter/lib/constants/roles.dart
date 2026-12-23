const List<String> assignableRoles = [
  'EMPLOYEE',
  'SITE_MANAGER',
];

String formatRoleLabel(String? role) {
  switch (role) {
    case 'ADMIN':
      return 'Admin';
    case 'SITE_MANAGER':
      return 'Site Manager';
    case 'EMPLOYEE':
      return 'Employee';
    default:
      return role ?? 'Unassigned';
  }
}
