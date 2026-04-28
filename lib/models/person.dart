/// Person model representing a registered individual in the system
/// Supports various ID types: PhilSys, Driver's License, Passport, etc.
class Person {
  final String id;
  final String displayId;
  final String name;
  final String? dateOfBirth;
  final String? address;
  final String? email;
  final String? phone;
  final String idType; // 'philsys', 'drivers_license', 'passport', 'national_id', etc.
  final Map<String, dynamic>? additionalInfo;
  final List<String> faceEmbeddings;
  final DateTime? createdAt;

  Person({
    required this.id,
    required this.displayId,
    required this.name,
    this.dateOfBirth,
    this.address,
    this.email,
    this.phone,
    required this.idType,
    this.additionalInfo,
    this.faceEmbeddings = const [],
    this.createdAt,
  });

  factory Person.fromJson(Map<String, dynamic> json) {
    final embeddings = json['faceEmbeddings'] as List<dynamic>?;
    return Person(
      id: json['id'] as String,
      displayId: json['displayId'] as String? ?? json['id'] as String,
      name: json['name'] as String,
      dateOfBirth: json['dateOfBirth'] as String?,
      address: json['address'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      idType: json['idType'] as String? ?? 'unknown',
      additionalInfo: json['additionalInfo'] as Map<String, dynamic>?,
      faceEmbeddings: embeddings?.map((e) => e as String).toList() ?? [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayId': displayId,
        'name': name,
        'dateOfBirth': dateOfBirth,
        'address': address,
        'email': email,
        'phone': phone,
        'idType': idType,
        'additionalInfo': additionalInfo,
        'faceEmbeddings': faceEmbeddings,
        'createdAt': createdAt?.toIso8601String(),
      };
}

// Backward compatibility alias
typedef Student = Person;
