import '../core/formatters.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_application.dart';
import '../domain/entities/notification.dart';
import '../domain/entities/review.dart';
import '../domain/entities/user.dart';
import 'app_data.dart';

/// Demo data shown on first launch (same as the website). Password for every account is 123456.
AppData buildSeedData() {
  final now = DateTime.now();
  DateTime daysAgo(int d) => now.subtract(Duration(days: d));
  DateTime inDays(int d) => today().add(Duration(days: d));

  AppUser employer(String id, String name, String email, String website, String location, String about,
          {bool verified = true}) =>
      AppUser(
        id: id, role: UserRole.employer, name: name, email: email, password: '123456', verified: verified,
        employer: EmployerProfile(website: website, location: location, about: about),
      );

  final users = [
    AppUser(
      id: 'u1', role: UserRole.student, name: 'Ayesha Rahman', email: 'student@internify.com', password: '123456',
      student: StudentProfile(
        university: 'Green University of Bangladesh', department: 'CSE', year: '4th Year', location: 'Dhaka',
        skills: ['PHP', 'Laravel', 'MySQL', 'JavaScript'], categories: ['Development'],
        bio: 'Final-year CSE student who enjoys building web applications.', resume: 'ayesha_rahman_cv.pdf',
      ),
    ),
    AppUser(
      id: 'u7', role: UserRole.student, name: 'Tanvir Hossain', email: 'tanvir@internify.com', password: '123456',
      student: StudentProfile(
        university: 'Green University of Bangladesh', department: 'CSE', year: '3rd Year', location: 'Dhaka',
        skills: ['Figma', 'UI/UX', 'JavaScript'], categories: ['Design', 'Development'],
        bio: 'Designer who codes.', resume: 'tanvir_cv.pdf',
      ),
    ),
    employer('u2', 'TechNova Ltd', 'employer@internify.com', 'technova.example', 'Dhaka',
        'A software company building web and mobile products for local businesses.'),
    employer('u3', 'PixelCraft Studio', 'pixel@internify.com', 'pixelcraft.example', 'Dhaka',
        'Creative design studio for brands and apps.'),
    employer('u4', 'GrowthHive', 'growth@internify.com', 'growthhive.example', 'Chattogram', 'Digital marketing agency.'),
    employer('u5', 'BizBridge Consulting', 'bizbridge@internify.com', 'bizbridge.example', 'Sylhet',
        'Business consulting for SMEs.', verified: false),
    AppUser(id: 'u6', role: UserRole.admin, name: 'Platform Admin', email: 'admin@internify.com', password: '123456'),
  ];

  Job job(String id, String employerId, String title, String type, String category, List<String> skills,
          String location, String stipend, String duration, int deadlineInDays, JobStatus status, int postedDaysAgo,
          String description) =>
      Job(
        id: id, employerId: employerId, title: title, type: type, category: category, skills: skills,
        location: location, stipend: stipend, duration: duration, deadline: inDays(deadlineInDays),
        status: status, createdAt: daysAgo(postedDaysAgo), description: description,
      );

  final jobs = [
    job('j1', 'u2', 'Web Development Intern', 'Internship', 'Development', ['PHP', 'Laravel', 'MySQL'], 'Remote',
        '৳8,000/mo', '3 months', 30, JobStatus.approved, 6,
        'Work with our backend team to build REST APIs and admin panels using Laravel and MySQL. You will learn code review, Git workflow and deployment.'),
    job('j2', 'u3', 'UI/UX Design Intern', 'Internship', 'Design', ['Figma', 'UI/UX'], 'Dhaka', '৳6,000/mo', '3 months', 20,
        JobStatus.approved, 5,
        'Design user flows, wireframes and high-fidelity screens for mobile and web apps with our senior designers.'),
    job('j3', 'u2', 'Junior Flutter Developer', 'Full-time', 'Development', ['Flutter', 'JavaScript'], 'Dhaka',
        '৳25,000/mo', 'Permanent', 42, JobStatus.approved, 4,
        'Build cross-platform mobile apps with Flutter. Fresh graduates with a strong portfolio are welcome.'),
    job('j4', 'u4', 'Digital Marketing Intern', 'Internship', 'Marketing', ['Social Media', 'SEO', 'Content Writing'],
        'Chattogram', '৳5,000/mo', '2 months', 15, JobStatus.approved, 3,
        'Plan and run social media campaigns, write SEO content and report on campaign performance.'),
    job('j5', 'u3', 'Graphic Designer (Part-time)', 'Part-time', 'Design', ['Photoshop', 'Illustrator'], 'Remote',
        '৳10,000/mo', '6 months', 35, JobStatus.approved, 2,
        'Create social media creatives, banners and brand assets for our clients.'),
    job('j6', 'u2', 'Frontend Developer Intern (React)', 'Internship', 'Development', ['JavaScript', 'React'], 'Dhaka',
        '৳7,000/mo', '3 months', 40, JobStatus.approved, 1,
        'Build responsive interfaces in React and connect them to our Laravel APIs.'),
    job('j7', 'u5', 'Business Development Intern', 'Internship', 'Business', ['Sales', 'Communication', 'Excel'],
        'Sylhet', 'Negotiable', '3 months', 41, JobStatus.pending, 1,
        'Research leads, prepare proposals and support client meetings.'),
    job('j8', 'u4', 'Data Analyst Intern', 'Internship', 'Business', ['Excel', 'Data Analysis', 'Python'], 'Remote',
        '৳6,000/mo', '3 months', 50, JobStatus.pending, 0,
        'Clean campaign data and build weekly performance dashboards.'),
  ];

  return AppData(
    users: users,
    jobs: jobs,
    applications: [
      JobApplication(id: 'a1', jobId: 'j3', studentId: 'u1', cover: 'I have built two Flutter apps in my university courses.',
          status: ApplicationStatus.shortlisted, createdAt: daysAgo(3)),
      JobApplication(id: 'a2', jobId: 'j1', studentId: 'u7', cover: 'I want to learn backend development.', createdAt: daysAgo(2)),
      JobApplication(id: 'a3', jobId: 'j2', studentId: 'u7', cover: 'Portfolio attached in my CV.',
          status: ApplicationStatus.accepted, createdAt: daysAgo(4)),
    ],
    reviews: [
      Review(id: 'r1', fromId: 'u7', toId: 'u3', applicationId: 'a3', stars: 5,
          comment: 'Very supportive mentors and a clear onboarding.', createdAt: daysAgo(1)),
    ],
    notifications: [
      AppNotification(id: 'n1', userId: 'u1', text: 'Your application for "Junior Flutter Developer" was shortlisted.',
          link: AppLink.applications, createdAt: daysAgo(1)),
      AppNotification(id: 'n2', userId: 'u1', text: 'New match: "Web Development Intern" at TechNova Ltd (100% match).',
          link: AppLink.job('j1'), createdAt: daysAgo(6)),
      AppNotification(id: 'n3', userId: 'u2', text: 'New application from Tanvir Hossain for "Web Development Intern".',
          link: AppLink.applicants('j1'), createdAt: daysAgo(2)),
      AppNotification(id: 'n4', userId: 'u6', text: 'New employer "BizBridge Consulting" is waiting for verification.',
          link: AppLink.admin, createdAt: daysAgo(1)),
    ],
    outbox: [],
    reports: [],
  );
}
