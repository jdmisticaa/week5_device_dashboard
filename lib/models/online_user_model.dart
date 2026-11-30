
class OnlineUserModel {
  final int id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String company;

  const OnlineUserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.company,
  });

  factory OnlineUserModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return OnlineUserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      company: json['company']['name'] as String,
    );
  }
}
