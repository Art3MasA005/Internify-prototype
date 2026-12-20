import '../../core/json.dart';

enum UserRole { student, employer, admin }

/// Which channels a user wants notifications on.
class NotificationPrefs {
  NotificationPrefs({this.email = true, this.sms = false});

  bool email;
  bool sms;

  factory NotificationPrefs.fromJson(Json j) => NotificationPrefs(email: j['email'] as bool, sms: j['sms'] as bool);
  Json toJson() => {'email': email, 'sms': sms};
}

/// Extra details only students have. These drive recommendations.
class StudentProfile {
  StudentProfile({
    this.university = '',
    this.department = '',
    this.year = '',
    this.location = 'Dhaka',
    List<String>? skills,
    List<String>? categories,
    this.bio = '',
    this.resume = '',
  })  : skills = skills ?? [],
        categories = categories ?? [];

  String university, department, year, location, bio;

  /// Name of the uploaded CV file ('' = none yet).
  String resume;
  List<String> skills;
  List<String> categories;

  bool get hasResume => resume.isNotEmpty;

  /// How many of the 6 profile sections are filled in (for the "profile is x% complete" banner).
  int get completedSections =>
      [university, department, skills, categories, resume, bio].where((v) => v is String ? v.isNotEmpty : (v as List).isNotEmpty).length;

  static const totalSections = 6;

  factory StudentProfile.fromJson(Json j) => StudentProfile(
        university: j['university'] as String,
        department: j['department'] as String,
        year: j['year'] as String,
        location: j['location'] as String,
        skills: (j['skills'] as List).cast<String>().toList(),
        categories: (j['categories'] as List).cast<String>().toList(),
        bio: j['bio'] as String,
        resume: j['resume'] as String,
      );

  Json toJson() => {
        'university': university, 'department': department, 'year': year, 'location': location,
        'skills': skills, 'categories': categories, 'bio': bio, 'resume': resume,
      };
}

/// Extra details only employers have.
class EmployerProfile {
  EmployerProfile({this.website = '', this.location = 'Dhaka', this.about = ''});

  String website, location, about;

  factory EmployerProfile.fromJson(Json j) =>
      EmployerProfile(website: j['website'] as String, location: j['location'] as String, about: j['about'] as String);
  Json toJson() => {'website': website, 'location': location, 'about': about};
}

/// Any account: student, employer or admin.
class AppUser {
  AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.password,
    this.verified = true,
    this.suspended = false,
    this.emailVerified = true,
    this.verifyToken = '',
    this.resetToken = '',
    this.resetExpiry,
    this.phone = '',
    NotificationPrefs? prefs,
    this.student,
    this.employer,
  }) : prefs = prefs ?? NotificationPrefs();

  final String id;
  final UserRole role;
  String name;
  final String email;
  String password;

  /// Admin-approved. Students are verified on sign-up; employers need an admin.
  bool verified;
  bool suspended;

  /// The user clicked the link in the verification email.
  bool emailVerified;
  String verifyToken;
  String resetToken;
  DateTime? resetExpiry;

  String phone;
  NotificationPrefs prefs;

  /// Set when [role] is student.
  StudentProfile? student;

  /// Set when [role] is employer.
  EmployerProfile? employer;

  bool get isStudent => role == UserRole.student;
  bool get isEmployer => role == UserRole.employer;
  bool get isAdmin => role == UserRole.admin;

  StudentProfile get studentProfile => student!;
  EmployerProfile get employerProfile => employer!;

  String get firstName => name.split(' ').first;

  factory AppUser.fromJson(Json j) => AppUser(
        id: j['id'] as String,
        role: UserRole.values.byName(j['role'] as String),
        name: j['name'] as String,
        email: j['email'] as String,
        password: j['password'] as String,
        verified: j['verified'] as bool,
        suspended: j['suspended'] as bool,
        emailVerified: j['emailVerified'] as bool,
        verifyToken: j['verifyToken'] as String? ?? '',
        resetToken: j['resetToken'] as String? ?? '',
        resetExpiry: j['resetExpiry'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['resetExpiry'] as int),
        phone: j['phone'] as String,
        prefs: NotificationPrefs.fromJson(j['prefs'] as Json),
        student: j['student'] == null ? null : StudentProfile.fromJson(j['student'] as Json),
        employer: j['employer'] == null ? null : EmployerProfile.fromJson(j['employer'] as Json),
      );

  Json toJson() => {
        'id': id, 'role': role.name, 'name': name, 'email': email, 'password': password,
        'verified': verified, 'suspended': suspended, 'emailVerified': emailVerified,
        'verifyToken': verifyToken, 'resetToken': resetToken,
        'resetExpiry': resetExpiry?.millisecondsSinceEpoch,
        'phone': phone, 'prefs': prefs.toJson(),
        'student': student?.toJson(), 'employer': employer?.toJson(),
      };
}
