enum ProfileKind {
  personal('Personnel'),
  business('Entreprise');

  const ProfileKind(this.label);
  final String label;
}

class OrganizationModel {
  const OrganizationModel({
    this.kind = ProfileKind.personal,
    this.name = '',
    this.registration = '',
    this.address = '',
    this.logoBase64 = '',
  });

  final ProfileKind kind;
  final String name, registration, address, logoBase64;
  bool get professional => kind != ProfileKind.personal;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'name': name,
    'registration': registration,
    'address': address,
    'logoBase64': logoBase64,
  };

  factory OrganizationModel.fromJson(Map<String, dynamic> json) =>
      OrganizationModel(
        kind: ProfileKind.values.firstWhere(
          (value) => value.name == json['kind'],
          orElse: () => ProfileKind.personal,
        ),
        name: json['name'] as String? ?? '',
        registration: json['registration'] as String? ?? '',
        address: json['address'] as String? ?? '',
        logoBase64: json['logoBase64'] as String? ?? '',
      );
}
