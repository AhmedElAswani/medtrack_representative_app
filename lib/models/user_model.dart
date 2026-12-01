class UserModel {
  const UserModel({
    required this.name,
    required this.email,
    required this.role,
    this.id,
    this.isActive = true,
  });

  final String name;
  final String email;
  final String role;
  final String? id;
  final bool isActive;

  String get displayRole =>
      role == 'Representative' ? 'Sales Representative' : role;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final name = json['fullName'];
    final role = json['role'];
    final isActive = json['isActive'];

    if (id is! String ||
        name is! String ||
        role is! String ||
        isActive is! bool ||
        (email != null && email is! String)) {
      throw const FormatException('Invalid current-user response.');
    }

    return UserModel(
      id: id,
      name: name,
      email: email is String ? email : '',
      role: role,
      isActive: isActive,
    );
  }
}
