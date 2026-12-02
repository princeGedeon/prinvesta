class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.name,
    required this.salt,
    this.iterations = 600000,
  });
  final String id, name, salt;
  final int iterations;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'salt': salt,
    'iterations': iterations,
  };
  factory ProfileModel.fromJson(Map<String, dynamic> j) => ProfileModel(
    id: j['id'],
    name: j['name'],
    salt: j['salt'],
    iterations: j['iterations'],
  );
}
