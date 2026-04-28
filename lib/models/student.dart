class Student {
  final String id;
  final String displayId;
  final String name;
  final String department;
  final String year;
  final String email;
  final List<String> faceEmbeddings;
  final DateTime? createdAt;

  Student({
    required this.id,
    required this.displayId,
    required this.name,
    required this.department,
    required this.year,
    required this.email,
    this.faceEmbeddings = const [],
    this.createdAt,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    final embeddings = json['faceEmbeddings'] as List<dynamic>?;
    return Student(
      id: json['id'] as String,
      displayId: json['displayId'] as String? ?? json['id'] as String,
      name: json['name'] as String,
      department: json['department'] as String,
      year: json['year'] as String,
      email: json['email'] as String? ?? '',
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
        'department': department,
        'year': year,
        'email': email,
        'faceEmbeddings': faceEmbeddings,
        'createdAt': createdAt?.toIso8601String(),
      };
}
