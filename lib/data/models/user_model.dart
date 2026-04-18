// lib/data/models/user_model.dart

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    this.photo, // Berubah dari urlPhoto menjadi photo
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String username;
  final String? photo; // URL publik foto profil dengan timestamp
  final String createdAt;
  final String updatedAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:        json['id']        as String,
      name:      json['name']      as String,
      username:  json['username']  as String,
      photo:     json['photo']     as String?, // Menyesuaikan field dari server
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }
}
