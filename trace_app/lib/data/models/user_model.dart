import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final String userId;
  final String email;
  final String phone;
  final String name;
  final String role; // fisherman | authority | ngo
  final DateTime createdAt;
  final List<String> devices;
  final String? fcmToken;
  final String? photoUrl;

  const UserModel({
    required this.userId,
    required this.email,
    required this.phone,
    required this.name,
    required this.role,
    required this.createdAt,
    required this.devices,
    this.fcmToken,
    this.photoUrl,
  });

  factory UserModel.fromJson(String id, Map<dynamic, dynamic> json) {
    final devicesList = (json['devices'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return UserModel(
      userId: id,
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      name: json['name'] ?? 'User',
      role: json['role'] ?? 'fisherman',
      createdAt: json['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'])
          : DateTime.now(),
      devices: devicesList,
      fcmToken: json['fcmToken'] as String?,
      photoUrl: json['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'phone': phone,
      'name': name,
      'role': role,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'devices': devices,
      'fcmToken': fcmToken,
      'photoUrl': photoUrl,
    };
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  String get roleLabel {
    switch (role) {
      case 'fisherman':
        return 'Fisherman';
      case 'authority':
        return 'Authority';
      case 'ngo':
        return 'NGO';
      default:
        return 'User';
    }
  }

  @override
  List<Object?> get props => [userId, email, name, role];
}
