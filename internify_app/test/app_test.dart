import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internify_app/app/app_container.dart';
import 'package:internify_app/app/internify_app.dart';
import 'package:internify_app/core/errors.dart';
import 'package:internify_app/core/formatters.dart';
import 'package:internify_app/data/app_repository.dart';
import 'package:internify_app/data/local_storage.dart';
import 'package:internify_app/domain/entities/job.dart';
import 'package:internify_app/domain/entities/job_application.dart';
import 'package:internify_app/domain/entities/outbox_message.dart';
import 'package:internify_app/domain/entities/user.dart';
import 'package:internify_app/domain/match_calculator.dart';
import 'package:internify_app/services/auth_service.dart';
import 'package:internify_app/services/job_service.dart';
import 'package:internify_app/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fresh app (seed data, nobody logged in) in the global [app].
Future<void> freshApp() async {
  SharedPreferences.setMockInitialValues({});
  app = AppContainer(AppRepository(await LocalStorage.open()));
}

Future<void> launch(WidgetTester t) async {
  t.view.physicalSize = const Size(800, 1800);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await freshApp();
  await t.pumpWidget(const InternifyApp());
  await t.pumpAndSettle();
}

Future<void> demoLogin(WidgetTester t, String chip) async {
  await t.tap(find.text('Login'));
  await t.pumpAndSettle();
  await t.tap(find.text(chip));
  await t.pumpAndSettle();
}

/// Expect a service call to fail with a business-rule message containing [text].
void expectRule(void Function() action, String text) =>
    expect(action, throwsA(isA<AppException>().having((e) => e.message, 'message', contains(text))));

void login(String email) => app.auth.loginAsDemo(email);

void main() {
  group('business rules', () {
    test('match score = 60% skills + 25% category + 15% location', () async {
      await freshApp();
      final ayesha = app.repo.userById('u1')!.studentProfile;
      expect(calculateMatch(ayesha, app.repo.jobById('j1')!), 100); // all skills, Development, Remote
      expect(calculateMatch(ayesha, app.repo.jobById('j3')!), 70); // half skills + category + Dhaka
      expect(calculateMatch(ayesha, app.repo.jobById('j4')!), 0);
    });

    test('email verification gates applying; duplicate apply blocked', () async {
      await freshApp();
      app.auth.signUp(const SignUpRequest(
        role: UserRole.student, name: 'New Kid', email: 'new@test.com', detail: 'GUB', phone: '+8801711111111', password: 'secret1',
      ));
      final me = app.repo.currentUser!;
      app.profiles.save(ProfileForm(
        name: 'New Kid', phone: '+8801711111111', emailAlerts: true, smsAlerts: true,
        student: StudentProfile(resume: 'cv.pdf', skills: ['PHP']),
      ));
      expectRule(() => app.applications.apply('j1', 'hi'), 'verify your email');
      final token = me.verifyToken;
      app.auth.verifyEmail(token);
      expectRule(() => app.auth.verifyEmail(token), 'invalid'); // single use
      app.applications.apply('j1', 'hi');
      expectRule(() => app.applications.apply('j1', 'again'), 'already applied');
    });

    test('accepting an application notifies the student by email and SMS', () async {
      await freshApp();
      app.auth.signUp(const SignUpRequest(
        role: UserRole.student, name: 'Sms Kid', email: 'sms@test.com', detail: 'GUB', phone: '+8801722222222', password: 'secret1',
      ));
      final kid = app.repo.currentUser!;
      app.auth.verifyEmail(kid.verifyToken);
      app.profiles.save(ProfileForm(
        name: 'Sms Kid', phone: '+8801722222222', emailAlerts: true, smsAlerts: true, student: StudentProfile(resume: 'cv.pdf'),
      ));
      app.applications.apply('j1', '');
      login('employer@internify.com');
      final application = app.applications.forStudent(kid.id).single;
      app.applications.decide(application.id, ApplicationStatus.accepted);

      final outbox = app.repo.data.outbox;
      expect(outbox.any((m) => m.isSms && m.text.contains('accepted')), isTrue);
      expect(outbox.any((m) => m.channel == MessageChannel.email && m.to == 'sms@test.com' && m.text.contains('accepted')), isTrue);
    });

    test('password reset link works once and expires', () async {
      await freshApp();
      app.auth.requestPasswordReset('student@internify.com');
      final link = app.repo.data.outbox.firstWhere((m) => m.subject.startsWith('Reset')).link;
      final token = link.split('/').last;
      expect(app.auth.isResetTokenValid(token), isTrue);
      app.auth.resetPassword(token, 'brandnew1');
      expectRule(() => app.auth.resetPassword(token, 'again123'), 'expired');
      app.auth.login('student@internify.com', 'brandnew1');
      expectRule(() => app.auth.login('student@internify.com', '123456'), 'Invalid');
    });

    test('admin rules: unverified employer cannot be approved, suspended user is signed out, reports work', () async {
      await freshApp();
      login('admin@internify.com');
      expectRule(() => app.admin.approveJob('j7'), 'Verify this employer');
      app.admin.verifyEmployer('u5');
      app.admin.approveJob('j7');
      expect(app.repo.jobById('j7')!.status, JobStatus.approved);

      login('student@internify.com');
      app.jobs.report('j2', 'Spam / duplicate', '');
      expectRule(() => app.jobs.report('j2', 'Spam / duplicate', ''), 'already reported');

      login('admin@internify.com');
      app.admin.removeReportedPost(app.admin.openReports.first.id);
      expect(app.repo.jobById('j2')!.status, JobStatus.rejected);

      login('student@internify.com');
      expect(app.repo.currentUser, isNotNull);
      app.admin.toggleSuspend('u1'); // admin suspends the account while it is signed in
      expect(app.repo.currentUser, isNull); // ...and it is signed out immediately
      expectRule(() => app.auth.login('student@internify.com', '123456'), 'suspended');
    });

    test('expired posts are hidden and cannot be applied to', () async {
      await freshApp();
      app.repo.jobById('j1')!.deadline = DateTime(2020, 1, 1);
      expect(app.jobs.openJobs.any((j) => j.id == 'j1'), isFalse);
      login('student@internify.com');
      expectRule(() => app.applications.apply('j1', ''), 'no longer open');
    });

    test('employer can edit (back to review), close and reopen a post', () async {
      await freshApp();
      login('employer@internify.com');
      final draft = JobDraft(
        title: 'Web Dev Intern v2', type: 'Internship', category: 'Development', location: 'Dhaka', stipend: '9000',
        duration: '3 months', deadline: today(), skills: ['PHP'], description: 'x',
      );
      app.jobs.submit(draft, editingJobId: 'j1');
      expect(app.repo.jobById('j1')!.status, JobStatus.pending);

      login('admin@internify.com');
      app.admin.approveJob('j1');

      login('employer@internify.com');
      app.jobs.close('j1');
      app.jobs.reopen('j1');
      expectRule(() => app.admin.approveJob('j3'), 'Not allowed'); // employers cannot approve
      expectRule(() => app.jobs.submit(draft, editingJobId: 'j2'), 'Not allowed'); // not their post
    });
  });

  group('UI flows', () {
    testWidgets('guest home shows hero, services and listings', (t) async {
      await launch(t);
      expect(find.text('A Passion For Opportunities'), findsOneWidget);
      expect(find.text('Browse Internships'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Web Development Intern'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Web Development Intern'), findsWidgets);
    });

    testWidgets('student: login, dashboard recommendations, apply, track', (t) async {
      await launch(t);
      await demoLogin(t, '🎓 Student');
      expect(find.textContaining('Hi, Ayesha'), findsOneWidget);
      expect(find.text('Recommended for you'), findsWidgets);
      await t.scrollUntilVisible(find.text('Web Development Intern'), 300, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Web Development Intern').first);
      await t.pumpAndSettle();
      expect(find.text('100% match with your profile'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Submit Application'), 300, scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('Submit Application'));
      await t.pumpAndSettle();
      expect(find.textContaining('You applied on'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Applications'));
      await t.pumpAndSettle();
      expect(find.text('My Applications'), findsWidgets);
      expect(find.text('Web Development Intern'), findsOneWidget);
      expect(find.text('Junior Flutter Developer'), findsOneWidget);
    });

    testWidgets('student: notifications screen lists and clears unread badge', (t) async {
      await launch(t);
      await demoLogin(t, '🎓 Student');
      expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget); // two unread seed notifications
      await t.tap(find.byTooltip('Notifications'));
      await t.pumpAndSettle();
      expect(find.textContaining('Junior Flutter Developer'), findsWidgets);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsNothing);
    });

    testWidgets('guest: browse search filters results', (t) async {
      await launch(t);
      await t.tap(find.text('Browse').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'flutter');
      await t.pumpAndSettle();
      expect(find.text('1 opportunity found'), findsOneWidget);
      expect(find.text('Junior Flutter Developer'), findsOneWidget);
    });

    testWidgets('employer: dashboard shows posts and applicants screen', (t) async {
      await launch(t);
      await demoLogin(t, '🏢 Employer');
      expect(find.text('TechNova Ltd'), findsWidgets);
      expect(find.text('Live posts'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Applicants').first, 300, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Applicants').first);
      await t.pumpAndSettle();
      expect(find.textContaining('application'), findsWidgets);
    });

    testWidgets('employer: post a job goes to pending', (t) async {
      await launch(t);
      await demoLogin(t, '🏢 Employer');
      await t.tap(find.text('Post').last);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Title'), 'QA Intern');
      await t.enterText(find.widgetWithText(TextFormField, 'Stipend / Salary'), '5000');
      await t.enterText(find.widgetWithText(TextFormField, 'Duration'), '2 months');
      await t.enterText(find.widgetWithText(TextFormField, 'Description'), 'Test the app');
      await t.tap(find.text('PHP'));
      await t.pump();
      await t.tap(find.text('Choose a date'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Submit for review'), 300, scrollable: find.byType(Scrollable).last);
      await t.tap(find.text('Submit for review'));
      await t.pumpAndSettle();
      expect(app.repo.data.jobs.any((j) => j.title == 'QA Intern' && j.status == JobStatus.pending), isTrue);
    });

    testWidgets('admin: panel shows analytics, reports and pending items', (t) async {
      await launch(t);
      await demoLogin(t, '🛡 Admin');
      expect(find.text('Admin Panel'), findsOneWidget);
      expect(find.text('Platform analytics'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Posts awaiting approval'), 400, scrollable: find.byType(Scrollable).last);
      await t.scrollUntilVisible(find.text('Business Development Intern'), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('Business Development Intern'), findsWidgets);
    });

    testWidgets('signup, verification via demo inbox, then logout', (t) async {
      await launch(t);
      await t.tap(find.text('Sign Up'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Widget Tester');
      await t.enterText(find.widgetWithText(TextFormField, 'Email'), 'w@test.com');
      await t.enterText(find.widgetWithText(TextFormField, 'University'), 'GUB');
      await t.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret1');
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.scrollUntilVisible(find.text('Create account'), 200, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Create account'));
      await t.pumpAndSettle();
      expect(find.textContaining('Hi, Widget'), findsOneWidget);
      expect(find.textContaining('verify your email'), findsWidgets);
      await t.tap(find.text('Open demo inbox'));
      await t.pumpAndSettle();
      expect(find.text('Verify your Internify email'), findsOneWidget);
      await t.tap(find.text('Open link'));
      await t.pumpAndSettle();
      expect(app.repo.currentUser!.emailVerified, isTrue);
    });
  });
}
