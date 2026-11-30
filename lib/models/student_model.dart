
class StudentModel {
  final String studentNumber;
  final String fullName;
  final String email;
  final String program;
  final String yearLevel;
  final String contactNumber;
  final String address;
  final double? grade;

  const StudentModel({
    required this.studentNumber,
    required this.fullName,
    required this.email,
    required this.program,
    required this.yearLevel,
    this.contactNumber = '',
    this.address = '',
    this.grade,
  });

  Map<String, dynamic> toJson() {
    return {
      'studentNumber': studentNumber,
      'fullName': fullName,
      'email': email,
      'program': program,
      'yearLevel': yearLevel,
      'contactNumber': contactNumber,
      'address': address,
      'grade': grade,
    };
  }

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      studentNumber: json['studentNumber'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      program: json['program'] as String,
      yearLevel: json['yearLevel'] as String,
      contactNumber: json['contactNumber'] as String? ?? '',
      address: json['address'] as String? ?? '',
      grade: (json['grade'] as num?)?.toDouble(),
    );
  }
}
