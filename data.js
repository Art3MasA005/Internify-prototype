// Seed data for the Internify clickable prototype.
// Stored in localStorage on first load; "Reset demo data" in the footer restores it.
const CATEGORIES = ['Development', 'Design', 'Marketing', 'Business'];
const SKILLS = [
  'PHP', 'Laravel', 'MySQL', 'JavaScript', 'React', 'Vue', 'Flutter', 'Python', 'Django',
  'Figma', 'UI/UX', 'Photoshop', 'Illustrator', 'SEO', 'Content Writing', 'Social Media',
  'Digital Marketing', 'Excel', 'Accounting', 'Sales', 'Communication', 'Data Analysis'
];
const LOCATIONS = ['Dhaka', 'Chattogram', 'Sylhet', 'Rajshahi', 'Khulna', 'Remote'];
const JOB_TYPES = ['Internship', 'Part-time', 'Full-time'];

const DAY = 86400000;
const now = Date.now();
// Deadlines are relative to "today" so the demo data never expires.
const dateIn = (days) => new Date(Date.now() + days * DAY).toISOString().slice(0, 10);

const SEED = {
  users: [
    { id: 'u1', role: 'student', name: 'Ayesha Rahman', email: 'student@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { university: 'Green University of Bangladesh', department: 'CSE', year: '4th Year', location: 'Dhaka',
        skills: ['PHP', 'Laravel', 'MySQL', 'JavaScript'], categories: ['Development'],
        bio: 'Final-year CSE student who enjoys building web applications.', resume: 'ayesha_rahman_cv.pdf' } },
    { id: 'u7', role: 'student', name: 'Tanvir Hossain', email: 'tanvir@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { university: 'Green University of Bangladesh', department: 'CSE', year: '3rd Year', location: 'Dhaka',
        skills: ['Figma', 'UI/UX', 'JavaScript'], categories: ['Design', 'Development'],
        bio: 'Designer who codes.', resume: 'tanvir_cv.pdf' } },
    { id: 'u2', role: 'employer', name: 'TechNova Ltd', email: 'employer@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { website: 'technova.example', location: 'Dhaka', about: 'A software company building web and mobile products for local businesses.' } },
    { id: 'u3', role: 'employer', name: 'PixelCraft Studio', email: 'pixel@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { website: 'pixelcraft.example', location: 'Dhaka', about: 'Creative design studio for brands and apps.' } },
    { id: 'u4', role: 'employer', name: 'GrowthHive', email: 'growth@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { website: 'growthhive.example', location: 'Chattogram', about: 'Digital marketing agency.' } },
    { id: 'u5', role: 'employer', name: 'BizBridge Consulting', email: 'bizbridge@internify.com', password: '123456', verified: false, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false },
      profile: { website: 'bizbridge.example', location: 'Sylhet', about: 'Business consulting for SMEs.' } },
    { id: 'u6', role: 'admin', name: 'Platform Admin', email: 'admin@internify.com', password: '123456', verified: true, suspended: false, emailVerified: true, phone: '', prefs: { email: true, sms: false }, profile: {} }
  ],
  jobs: [
    { id: 'j1', employerId: 'u2', title: 'Web Development Intern', type: 'Internship', category: 'Development',
      skills: ['PHP', 'Laravel', 'MySQL'], location: 'Remote', stipend: '৳8,000/mo', duration: '3 months',
      deadline: dateIn(30), status: 'approved', createdAt: now - 6 * DAY,
      description: 'Work with our backend team to build REST APIs and admin panels using Laravel and MySQL. You will learn code review, Git workflow and deployment.' },
    { id: 'j2', employerId: 'u3', title: 'UI/UX Design Intern', type: 'Internship', category: 'Design',
      skills: ['Figma', 'UI/UX'], location: 'Dhaka', stipend: '৳6,000/mo', duration: '3 months',
      deadline: dateIn(20), status: 'approved', createdAt: now - 5 * DAY,
      description: 'Design user flows, wireframes and high-fidelity screens for mobile and web apps with our senior designers.' },
    { id: 'j3', employerId: 'u2', title: 'Junior Flutter Developer', type: 'Full-time', category: 'Development',
      skills: ['Flutter', 'JavaScript'], location: 'Dhaka', stipend: '৳25,000/mo', duration: 'Permanent',
      deadline: dateIn(42), status: 'approved', createdAt: now - 4 * DAY,
      description: 'Build cross-platform mobile apps with Flutter. Fresh graduates with a strong portfolio are welcome.' },
    { id: 'j4', employerId: 'u4', title: 'Digital Marketing Intern', type: 'Internship', category: 'Marketing',
      skills: ['Social Media', 'SEO', 'Content Writing'], location: 'Chattogram', stipend: '৳5,000/mo', duration: '2 months',
      deadline: dateIn(15), status: 'approved', createdAt: now - 3 * DAY,
      description: 'Plan and run social media campaigns, write SEO content and report on campaign performance.' },
    { id: 'j5', employerId: 'u3', title: 'Graphic Designer (Part-time)', type: 'Part-time', category: 'Design',
      skills: ['Photoshop', 'Illustrator'], location: 'Remote', stipend: '৳10,000/mo', duration: '6 months',
      deadline: dateIn(35), status: 'approved', createdAt: now - 2 * DAY,
      description: 'Create social media creatives, banners and brand assets for our clients.' },
    { id: 'j6', employerId: 'u2', title: 'Frontend Developer Intern (React)', type: 'Internship', category: 'Development',
      skills: ['JavaScript', 'React'], location: 'Dhaka', stipend: '৳7,000/mo', duration: '3 months',
      deadline: dateIn(40), status: 'approved', createdAt: now - 1 * DAY,
      description: 'Build responsive interfaces in React and connect them to our Laravel APIs.' },
    { id: 'j7', employerId: 'u5', title: 'Business Development Intern', type: 'Internship', category: 'Business',
      skills: ['Sales', 'Communication', 'Excel'], location: 'Sylhet', stipend: 'Negotiable', duration: '3 months',
      deadline: dateIn(41), status: 'pending', createdAt: now - 1 * DAY,
      description: 'Research leads, prepare proposals and support client meetings.' },
    { id: 'j8', employerId: 'u4', title: 'Data Analyst Intern', type: 'Internship', category: 'Business',
      skills: ['Excel', 'Data Analysis', 'Python'], location: 'Remote', stipend: '৳6,000/mo', duration: '3 months',
      deadline: dateIn(50), status: 'pending', createdAt: now,
      description: 'Clean campaign data and build weekly performance dashboards.' }
  ],
  applications: [
    { id: 'a1', jobId: 'j3', studentId: 'u1', cover: 'I have built two Flutter apps in my university courses.', status: 'Shortlisted', createdAt: now - 3 * DAY },
    { id: 'a2', jobId: 'j1', studentId: 'u7', cover: 'I want to learn backend development.', status: 'Applied', createdAt: now - 2 * DAY },
    { id: 'a3', jobId: 'j2', studentId: 'u7', cover: 'Portfolio attached in my CV.', status: 'Accepted', createdAt: now - 4 * DAY }
  ],
  reviews: [
    { id: 'r1', fromId: 'u7', toId: 'u3', applicationId: 'a3', stars: 5, comment: 'Very supportive mentors and a clear onboarding.', createdAt: now - DAY }
  ],
  outbox: [],
  reports: [],
  notifications: [
    { id: 'n1', userId: 'u1', text: 'Your application for "Junior Flutter Developer" was shortlisted.', link: '#/applications', read: false, createdAt: now - DAY },
    { id: 'n2', userId: 'u1', text: 'New match: "Web Development Intern" at TechNova Ltd (85% match).', link: '#/job/j1', read: false, createdAt: now - 6 * DAY },
    { id: 'n3', userId: 'u2', text: 'New application from Tanvir Hossain for "Web Development Intern".', link: '#/applicants/j1', read: false, createdAt: now - 2 * DAY },
    { id: 'n4', userId: 'u6', text: 'New employer "BizBridge Consulting" is waiting for verification.', link: '#/admin', read: false, createdAt: now - DAY }
  ]
};
