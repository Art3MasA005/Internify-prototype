/// Fixed choices used across the app (filters, forms, recommendations).
const kCategories = ['Development', 'Design', 'Marketing', 'Business'];

const kSkills = [
  'PHP', 'Laravel', 'MySQL', 'JavaScript', 'React', 'Vue', 'Flutter', 'Python', 'Django',
  'Figma', 'UI/UX', 'Photoshop', 'Illustrator', 'SEO', 'Content Writing', 'Social Media',
  'Digital Marketing', 'Excel', 'Accounting', 'Sales', 'Communication', 'Data Analysis',
];

const kLocations = ['Dhaka', 'Chattogram', 'Sylhet', 'Rajshahi', 'Khulna', 'Remote'];

const kJobTypes = ['Internship', 'Part-time', 'Full-time'];

/// Reasons a user can pick when reporting a post.
const kReportReasons = [
  'Asks for money / application fee',
  'Fake or misleading company',
  'Inappropriate content',
  'Spam / duplicate',
  'Other',
];

/// A student needs at least this match % for a job to show up as "recommended".
const kMatchThreshold = 50;

/// Largest CV the app accepts.
const kMaxCvBytes = 5 * 1024 * 1024;
