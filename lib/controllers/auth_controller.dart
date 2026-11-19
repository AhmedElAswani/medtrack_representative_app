import '../models/user_model.dart';

class AuthController {
  UserModel? signIn({required String email, required String password}) {
    if (email.trim().isEmpty || password.isEmpty) {
      return null;
    }

    return UserModel(
      name: 'Ahmed Mohamed',
      email: email.trim(),
      role: 'Sales Representative',
    );
  }

  bool sendPasswordResetLink(String email) {
    return email.trim().isNotEmpty;
  }
}
