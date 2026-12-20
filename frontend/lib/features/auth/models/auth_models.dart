import 'package:json_annotation/json_annotation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/enums.dart';

part 'auth_models.g.dart';

@JsonSerializable()
class UserProfile {
  const UserProfile({
    required this.id,
    this.name = '',
    this.email,
    this.role = UserRole.participant,
  });

  final String id;
  final String name;
  final String? email;
  final UserRole role;

  bool get isDemoAccount =>
      email != null && ApiConstants.demoEmails.contains(email);

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);
}

@JsonSerializable(explicitToJson: true)
class AuthSession {
  const AuthSession({required this.token, required this.profile});

  final String token;
  final UserProfile profile;

  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionFromJson(json);

  Map<String, dynamic> toJson() => _$AuthSessionToJson(this);
}

@JsonSerializable()
class LoginRequest {
  const LoginRequest({required this.email, required this.password});

  final String email;
  final String password;

  factory LoginRequest.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestFromJson(json);

  Map<String, dynamic> toJson() => _$LoginRequestToJson(this);
}

@JsonSerializable()
class RegisterRequest {
  const RegisterRequest({
    required this.email,
    required this.password,
    required this.name,
    required this.role,
  });

  final String email;
  final String password;
  final String name;
  final UserRole role;

  factory RegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestFromJson(json);

  Map<String, dynamic> toJson() => _$RegisterRequestToJson(this);
}

@JsonSerializable()
class UpdateProfileRequest {
  const UpdateProfileRequest({required this.name});

  final String name;

  factory UpdateProfileRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateProfileRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UpdateProfileRequestToJson(this);
}
