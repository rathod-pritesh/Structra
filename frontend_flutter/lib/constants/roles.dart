const String demoOtpCode = '482916';

const List<String> assignableRoles = [
  'Employee',
  'Site Manager',
];

class DemoLoginAccount {
  final String id;
  final String label;
  final String name;
  final String email;
  final String initials;
  final String tag;

  const DemoLoginAccount({
    required this.id,
    required this.label,
    required this.name,
    required this.email,
    required this.initials,
    required this.tag,
  });
}

const List<DemoLoginAccount> demoLoginAccounts = [
  DemoLoginAccount(
    id: 'employee',
    label: 'Employee',
    name: 'Site Employee',
    email: 'employee@structra.in',
    initials: 'SE',
    tag: 'Attendance & Leave',
  ),
  DemoLoginAccount(
    id: 'site_manager',
    label: 'Site Manager',
    name: 'Site Manager',
    email: 'manager@structra.in',
    initials: 'SM',
    tag: 'Site, Stock & Approvals',
  ),
  DemoLoginAccount(
    id: 'admin',
    label: 'Admin',
    name: 'System Admin',
    email: 'admin@structra.in',
    initials: 'AD',
    tag: 'Role Assign & Overviews',
  ),
];
