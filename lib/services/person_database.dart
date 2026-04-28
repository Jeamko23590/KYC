import 'dart:io';
import 'dart:convert';
import '../models/person.dart';

/// Database service for managing registered persons with various ID types
/// Supports: PhilSys, Driver's License, Passport, National ID, etc.
class PersonDatabase {
  static final PersonDatabase _instance = PersonDatabase._internal();
  factory PersonDatabase() => _instance;
  PersonDatabase._internal() {
    _loadDatabase();
  }

  final Map<String, Person> _persons = {};

  void _loadDatabase() {
    final dbPath = Platform.environment['PERSON_DB_PATH'] ?? 'data/persons.json';
    final file = File(dbPath);

    if (!file.existsSync()) {
      // Initialize with sample data for different ID types
      _persons['1234567890123'] = Person(
        id: '1234567890123',
        displayId: '1234-5678-9012-3',
        name: 'Juan Dela Cruz',
        dateOfBirth: '1990-01-15',
        address: 'Manila, Philippines',
        email: 'juan@example.com',
        phone: '+639171234567',
        idType: 'philsys',
        additionalInfo: {
          'sex': 'Male',
          'nationality': 'Filipino',
          'civilStatus': 'Single',
        },
        faceEmbeddings: [],
      );
      
      _persons['N1234567'] = Person(
        id: 'N1234567',
        displayId: 'N12-34-567890',
        name: 'Maria Santos',
        dateOfBirth: '1985-05-20',
        address: 'Quezon City, Philippines',
        email: 'maria@example.com',
        phone: '+639181234567',
        idType: 'drivers_license',
        additionalInfo: {
          'licenseType': 'Non-Professional',
          'expiryDate': '2028-05-20',
        },
        faceEmbeddings: [],
      );
      
      _persons['P1234567'] = Person(
        id: 'P1234567',
        displayId: 'P1234567',
        name: 'Pedro Reyes',
        dateOfBirth: '1992-08-10',
        address: 'Cebu City, Philippines',
        email: 'pedro@example.com',
        phone: '+639191234567',
        idType: 'passport',
        additionalInfo: {
          'nationality': 'Filipino',
          'issueDate': '2023-01-15',
          'expiryDate': '2033-01-15',
        },
        faceEmbeddings: [],
      );
      
      print('✅ Initialized with ${_persons.length} sample persons (PhilSys, Driver\'s License, Passport)');
      return;
    }

    try {
      final content = file.readAsStringSync();
      final data = json.decode(content) as Map<String, dynamic>;
      final persons = data['persons'] as List<dynamic>;

      for (final personData in persons) {
        final person = Person.fromJson(personData as Map<String, dynamic>);
        _persons[person.id] = person;
      }

      print('✅ Loaded ${_persons.length} persons from database');
    } catch (e) {
      print('⚠️  Error loading database: $e');
    }
  }

  Future<void> saveDatabase() async {
    final dbPath = Platform.environment['PERSON_DB_PATH'] ?? 'data/persons.json';
    final file = File(dbPath);

    if (!file.existsSync()) {
      file.createSync(recursive: true);
    }

    final data = {
      'persons': _persons.values.map((p) => p.toJson()).toList(),
      'lastUpdated': DateTime.now().toIso8601String(),
    };

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
    );
  }

  Person? getPersonById(String personId) {
    // Try exact match first
    if (_persons.containsKey(personId)) {
      return _persons[personId];
    }
    
    // Try normalized ID (remove dashes, spaces)
    final normalizedId = personId.replaceAll(RegExp(r'[\s\-]'), '');
    
    for (final person in _persons.values) {
      final normalizedPersonId = person.id.replaceAll(RegExp(r'[\s\-]'), '');
      if (normalizedPersonId == normalizedId) {
        return person;
      }
    }
    
    return null;
  }

  bool isValidPersonId(String personId) {
    return getPersonById(personId) != null;
  }

  /// Find valid ID in OCR text - supports multiple ID formats
  String? findValidIdInText(String text) {
    // PhilSys format: 1234-5678-9012-3 or 1234567890123
    final philsysPattern = RegExp(r'\d{4}[\s\-]?\d{4}[\s\-]?\d{4}[\s\-]?\d');
    final philsysMatch = philsysPattern.firstMatch(text);
    if (philsysMatch != null) {
      final id = philsysMatch.group(0)!.replaceAll(RegExp(r'[\s\-]'), '');
      if (getPersonById(id) != null) {
        return id;
      }
    }
    
    // Driver's License format: N12-34-567890 or similar
    final dlPattern = RegExp(r'[A-Z]\d{2}[\s\-]?\d{2}[\s\-]?\d{6}');
    final dlMatch = dlPattern.firstMatch(text);
    if (dlMatch != null) {
      final id = dlMatch.group(0)!.replaceAll(RegExp(r'[\s\-]'), '');
      if (getPersonById(id) != null) {
        return id;
      }
    }
    
    // Passport format: P1234567 or similar
    final passportPattern = RegExp(r'[A-Z]\d{7}');
    final passportMatch = passportPattern.firstMatch(text);
    if (passportMatch != null) {
      final id = passportMatch.group(0)!;
      if (getPersonById(id) != null) {
        return id;
      }
    }
    
    // Generic: Try all registered IDs
    for (final person in _persons.values) {
      if (text.contains(person.id) || text.contains(person.displayId)) {
        return person.id;
      }
    }
    
    return null;
  }

  Future<void> registerPerson(Person person) async {
    _persons[person.id] = person;
    await saveDatabase();
  }

  List<Person> getAllPersons() => _persons.values.toList();
  
  List<Person> getPersonsByIdType(String idType) {
    return _persons.values.where((p) => p.idType == idType).toList();
  }
}

// Backward compatibility
typedef StudentDatabase = PersonDatabase;
