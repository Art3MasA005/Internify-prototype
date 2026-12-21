<?php
/**
 * Internify API: one PHP function for Vercel (vercel-php runtime) backed by MySQL / TiDB through PDO.
 *
 * Endpoint:  /api/index.php?a=<action>
 *   GET  state                      -> everything the signed-in user (or a visitor) may see
 *   GET  cv&id=<studentId>          -> a student's CV (PDF) if the caller is allowed to read it
 *   POST everything else            -> JSON body, must carry the X-Internify header (CSRF guard)
 *
 * Configuration (Vercel -> Settings -> Environment Variables):
 *   DB_HOST, DB_PORT (default 3306; TiDB Cloud uses 4000), DB_USER, DB_PASS, DB_NAME
 *   or DATABASE_URL=mysql://user:pass@host:port/dbname
 *   APP_SECRET   long random string used to sign login cookies
 *   DB_SSL=0     only if your MySQL server does not use TLS (TiDB Cloud / Aiven / PlanetScale do)
 *   DB_SSL_CA    path to a CA bundle if the auto-detected one does not work
 *   DB_SSL_VERIFY=0   TLS without certificate verification (last resort)
 *   DEMO_INBOX=0 hide the public demo inbox (use once a real mail gateway is connected)
 *   DB_DRIVER=sqlite  local testing only (php -S), never on Vercel: /tmp is not shared between instances
 *
 * Tables are created and seeded automatically on the first request.
 */

error_reporting(E_ALL);
ini_set('display_errors', '0');
date_default_timezone_set('UTC');

// ---------------------------------------------------------------- constants
const CATEGORIES = ['Development', 'Design', 'Marketing', 'Business'];
const SKILLS = [
    'PHP', 'Laravel', 'MySQL', 'JavaScript', 'React', 'Vue', 'Flutter', 'Python', 'Django',
    'Figma', 'UI/UX', 'Photoshop', 'Illustrator', 'SEO', 'Content Writing', 'Social Media',
    'Digital Marketing', 'Excel', 'Accounting', 'Sales', 'Communication', 'Data Analysis',
];
const LOCATIONS = ['Dhaka', 'Chattogram', 'Sylhet', 'Rajshahi', 'Khulna', 'Remote'];
const JOB_TYPES = ['Internship', 'Part-time', 'Full-time'];
const MATCH_THRESHOLD = 50;
const MAX_CV_BYTES = 4 * 1024 * 1024; // Vercel functions accept request bodies up to 4.5 MB
const COOKIE = 'internify_session';

class ApiError extends Exception
{
    public function __construct(string $message, public int $status = 400)
    {
        parent::__construct($message);
    }
}

// ---------------------------------------------------------------- small helpers
function env(string $k, ?string $default = null): ?string
{
    $v = getenv($k);
    if ($v === false || $v === '') {
        $v = $_SERVER[$k] ?? $_ENV[$k] ?? false;
    }
    return ($v === false || $v === '') ? $default : (string) $v;
}

function now_ms(): int
{
    return (int) round(microtime(true) * 1000);
}

function new_id(string $prefix): string
{
    return $prefix . bin2hex(random_bytes(6));
}

function clip($v, int $max): string
{
    $s = trim((string) ($v ?? ''));
    return mb_substr($s, 0, $max);
}

function b64u(string $s): string
{
    return rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
}

function b64u_dec(string $s): string
{
    return (string) base64_decode(strtr($s, '-_', '+/'));
}

function is_https(): bool
{
    return (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https') || (($_SERVER['HTTPS'] ?? '') === 'on');
}

function send_json($data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

// ---------------------------------------------------------------- database
function db_driver(): string
{
    return env('DB_DRIVER', 'mysql') === 'sqlite' ? 'sqlite' : 'mysql';
}

function db(): PDO
{
    static $pdo = null;
    if ($pdo) {
        return $pdo;
    }
    if (db_driver() === 'sqlite') {
        $pdo = new PDO('sqlite:' . env('DB_SQLITE', sys_get_temp_dir() . '/internify.sqlite'), null, null, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
        return $pdo;
    }

    $host = env('DB_HOST');
    $port = env('DB_PORT', '3306');
    $name = env('DB_NAME');
    $user = env('DB_USER');
    $pass = env('DB_PASS', '');
    if ($url = env('DATABASE_URL')) {
        $p = parse_url($url);
        if ($p && !empty($p['host'])) {
            $host = $p['host'];
            $port = (string) ($p['port'] ?? $port);
            $name = isset($p['path']) ? ltrim($p['path'], '/') : $name;
            $user = isset($p['user']) ? urldecode($p['user']) : $user;
            $pass = isset($p['pass']) ? urldecode($p['pass']) : $pass;
        }
    }
    if (!$host || !$user || !$name) {
        throw new ApiError('Database is not configured. Set DB_HOST, DB_USER, DB_PASS and DB_NAME in the Vercel project settings.', 500);
    }

    $opts = [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
        PDO::ATTR_TIMEOUT => 10,
    ];
    // PHP 8.4+ moved the driver constants into Pdo\Mysql; the old names still work but are deprecated in 8.5.
    $mysqlConst = static fn (string $n) => defined("Pdo\\Mysql::$n") ? constant("Pdo\\Mysql::$n") : constant("PDO::MYSQL_$n");
    if (env('DB_SSL', '1') !== '0') {
        $ca = env('DB_SSL_CA');
        if (!$ca) {
            foreach ([
                '/etc/ssl/certs/ca-certificates.crt', '/etc/pki/tls/certs/ca-bundle.crt',
                '/etc/ssl/certs/ca-bundle.crt', '/etc/ssl/cert.pem', __DIR__ . '/certs/isrgrootx1.pem',
            ] as $cand) {
                if (is_readable($cand)) {
                    $ca = $cand;
                    break;
                }
            }
        }
        if ($ca) {
            $opts[$mysqlConst('ATTR_SSL_CA')] = $ca;
        }
        if (env('DB_SSL_VERIFY', '1') === '0') {
            $opts[$mysqlConst('ATTR_SSL_VERIFY_SERVER_CERT')] = false;
        }
    }
    $pdo = new PDO("mysql:host=$host;port=$port;dbname=$name;charset=utf8mb4", $user, $pass, $opts);
    return $pdo;
}

function q(string $sql, array $params = []): PDOStatement
{
    $st = db()->prepare($sql);
    $st->execute($params);
    return $st;
}

function rows(string $sql, array $params = []): array
{
    return q($sql, $params)->fetchAll();
}

function row(string $sql, array $params = []): ?array
{
    $r = q($sql, $params)->fetch();
    return $r ?: null;
}

function placeholders(array $ids): string
{
    return implode(',', array_fill(0, count($ids), '?'));
}

function schema_statements(): array
{
    $tail = db_driver() === 'mysql' ? ' ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci' : '';
    $t = [
        'users' => 'id VARCHAR(24) PRIMARY KEY, role VARCHAR(10) NOT NULL, name VARCHAR(120) NOT NULL, email VARCHAR(190) NOT NULL,
            password_hash VARCHAR(255) NOT NULL, verified TINYINT NOT NULL DEFAULT 0, suspended TINYINT NOT NULL DEFAULT 0,
            email_verified TINYINT NOT NULL DEFAULT 0, phone VARCHAR(20) NOT NULL DEFAULT \'\', pref_email TINYINT NOT NULL DEFAULT 1,
            pref_sms TINYINT NOT NULL DEFAULT 0, verify_token VARCHAR(64) NOT NULL DEFAULT \'\', reset_token VARCHAR(64) NOT NULL DEFAULT \'\',
            reset_exp BIGINT NOT NULL DEFAULT 0, profile TEXT, created_at BIGINT NOT NULL, UNIQUE (email)',
        'jobs' => 'id VARCHAR(24) PRIMARY KEY, employer_id VARCHAR(24) NOT NULL, title VARCHAR(200) NOT NULL, type VARCHAR(20) NOT NULL,
            category VARCHAR(20) NOT NULL, skills TEXT, location VARCHAR(20) NOT NULL, stipend VARCHAR(80) NOT NULL, duration VARCHAR(80) NOT NULL,
            deadline VARCHAR(10) NOT NULL, status VARCHAR(12) NOT NULL, description TEXT, created_at BIGINT NOT NULL',
        'applications' => 'id VARCHAR(24) PRIMARY KEY, job_id VARCHAR(24) NOT NULL, student_id VARCHAR(24) NOT NULL, cover TEXT,
            status VARCHAR(12) NOT NULL, created_at BIGINT NOT NULL, UNIQUE (job_id, student_id)',
        'reviews' => 'id VARCHAR(24) PRIMARY KEY, from_id VARCHAR(24) NOT NULL, to_id VARCHAR(24) NOT NULL, application_id VARCHAR(24) NOT NULL,
            stars TINYINT NOT NULL, comment TEXT, created_at BIGINT NOT NULL, UNIQUE (application_id, from_id)',
        'notifications' => 'id VARCHAR(24) PRIMARY KEY, user_id VARCHAR(24) NOT NULL, text TEXT NOT NULL, link VARCHAR(200) NOT NULL DEFAULT \'\',
            is_read TINYINT NOT NULL DEFAULT 0, created_at BIGINT NOT NULL',
        'outbox' => 'id VARCHAR(24) PRIMARY KEY, channel VARCHAR(8) NOT NULL, to_addr VARCHAR(190) NOT NULL, subject VARCHAR(200) NOT NULL DEFAULT \'\',
            body TEXT NOT NULL, link VARCHAR(200) NOT NULL DEFAULT \'\', created_at BIGINT NOT NULL',
        'reports' => 'id VARCHAR(24) PRIMARY KEY, job_id VARCHAR(24) NOT NULL, reporter_id VARCHAR(24) NOT NULL, reason VARCHAR(120) NOT NULL,
            note TEXT, status VARCHAR(12) NOT NULL, created_at BIGINT NOT NULL',
        'cvs' => 'user_id VARCHAR(24) PRIMARY KEY, filename VARCHAR(120) NOT NULL, data LONGBLOB NOT NULL',
    ];
    $out = [];
    foreach ($t as $name => $cols) {
        $out[] = "CREATE TABLE IF NOT EXISTS $name ($cols)$tail";
    }
    return $out;
}

function is_missing_table(PDOException $e): bool
{
    $m = $e->getMessage();
    return ($e->getCode() === '42S02') || str_contains($m, 'no such table') || str_contains($m, "doesn't exist");
}

function setup_schema(): void
{
    foreach (schema_statements() as $sql) {
        db()->exec($sql);
    }
    $n = (int) (row('SELECT COUNT(*) AS c FROM users')['c'] ?? 0);
    if ($n === 0) {
        seed_demo_data();
    }
}

// ---------------------------------------------------------------- seed data (same demo content as the old data.js)
function seed_demo_data(): void
{
    $now = now_ms();
    $DAY = 86400000;
    $dateIn = static fn (int $d): string => gmdate('Y-m-d', time() + $d * 86400);
    $hash = password_hash('123456', PASSWORD_DEFAULT);

    $student = static fn ($uni, $dept, $year, $loc, $skills, $cats, $bio, $cv) => [
        'university' => $uni, 'department' => $dept, 'year' => $year, 'location' => $loc,
        'skills' => $skills, 'categories' => $cats, 'bio' => $bio, 'resume' => $cv,
    ];
    $users = [
        ['u1', 'student', 'Ayesha Rahman', 'student@internify.com', 1, $student('Green University of Bangladesh', 'CSE', '4th Year', 'Dhaka', ['PHP', 'Laravel', 'MySQL', 'JavaScript'], ['Development'], 'Final-year CSE student who enjoys building web applications.', 'ayesha_rahman_cv.pdf')],
        ['u7', 'student', 'Tanvir Hossain', 'tanvir@internify.com', 1, $student('Green University of Bangladesh', 'CSE', '3rd Year', 'Dhaka', ['Figma', 'UI/UX', 'JavaScript'], ['Design', 'Development'], 'Designer who codes.', 'tanvir_cv.pdf')],
        ['u2', 'employer', 'TechNova Ltd', 'employer@internify.com', 1, ['website' => 'technova.example', 'location' => 'Dhaka', 'about' => 'A software company building web and mobile products for local businesses.']],
        ['u3', 'employer', 'PixelCraft Studio', 'pixel@internify.com', 1, ['website' => 'pixelcraft.example', 'location' => 'Dhaka', 'about' => 'Creative design studio for brands and apps.']],
        ['u4', 'employer', 'GrowthHive', 'growth@internify.com', 1, ['website' => 'growthhive.example', 'location' => 'Chattogram', 'about' => 'Digital marketing agency.']],
        ['u5', 'employer', 'BizBridge Consulting', 'bizbridge@internify.com', 0, ['website' => 'bizbridge.example', 'location' => 'Sylhet', 'about' => 'Business consulting for SMEs.']],
        ['u6', 'admin', 'Platform Admin', 'admin@internify.com', 1, new stdClass()],
    ];
    foreach ($users as [$id, $role, $name, $email, $verified, $profile]) {
        q('INSERT INTO users (id, role, name, email, password_hash, verified, suspended, email_verified, phone, pref_email, pref_sms, profile, created_at)
           VALUES (?, ?, ?, ?, ?, ?, 0, 1, \'\', 1, 0, ?, ?)', [$id, $role, $name, $email, $hash, $verified, json_encode($profile, JSON_UNESCAPED_UNICODE), $now]);
    }

    $jobs = [
        ['j1', 'u2', 'Web Development Intern', 'Internship', 'Development', ['PHP', 'Laravel', 'MySQL'], 'Remote', '৳8,000/mo', '3 months', 30, 'approved', 6, 'Work with our backend team to build REST APIs and admin panels using Laravel and MySQL. You will learn code review, Git workflow and deployment.'],
        ['j2', 'u3', 'UI/UX Design Intern', 'Internship', 'Design', ['Figma', 'UI/UX'], 'Dhaka', '৳6,000/mo', '3 months', 20, 'approved', 5, 'Design user flows, wireframes and high-fidelity screens for mobile and web apps with our senior designers.'],
        ['j3', 'u2', 'Junior Flutter Developer', 'Full-time', 'Development', ['Flutter', 'JavaScript'], 'Dhaka', '৳25,000/mo', 'Permanent', 42, 'approved', 4, 'Build cross-platform mobile apps with Flutter. Fresh graduates with a strong portfolio are welcome.'],
        ['j4', 'u4', 'Digital Marketing Intern', 'Internship', 'Marketing', ['Social Media', 'SEO', 'Content Writing'], 'Chattogram', '৳5,000/mo', '2 months', 15, 'approved', 3, 'Plan and run social media campaigns, write SEO content and report on campaign performance.'],
        ['j5', 'u3', 'Graphic Designer (Part-time)', 'Part-time', 'Design', ['Photoshop', 'Illustrator'], 'Remote', '৳10,000/mo', '6 months', 35, 'approved', 2, 'Create social media creatives, banners and brand assets for our clients.'],
        ['j6', 'u2', 'Frontend Developer Intern (React)', 'Internship', 'Development', ['JavaScript', 'React'], 'Dhaka', '৳7,000/mo', '3 months', 40, 'approved', 1, 'Build responsive interfaces in React and connect them to our Laravel APIs.'],
        ['j7', 'u5', 'Business Development Intern', 'Internship', 'Business', ['Sales', 'Communication', 'Excel'], 'Sylhet', 'Negotiable', '3 months', 41, 'pending', 1, 'Research leads, prepare proposals and support client meetings.'],
        ['j8', 'u4', 'Data Analyst Intern', 'Internship', 'Business', ['Excel', 'Data Analysis', 'Python'], 'Remote', '৳6,000/mo', '3 months', 50, 'pending', 0, 'Clean campaign data and build weekly performance dashboards.'],
    ];
    foreach ($jobs as [$id, $emp, $title, $type, $cat, $skills, $loc, $stipend, $dur, $dl, $status, $ago, $desc]) {
        q('INSERT INTO jobs (id, employer_id, title, type, category, skills, location, stipend, duration, deadline, status, description, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', [$id, $emp, $title, $type, $cat, json_encode($skills), $loc, $stipend, $dur, $dateIn($dl), $status, $desc, $now - $ago * $DAY]);
    }

    $apps = [
        ['a1', 'j3', 'u1', 'I have built two Flutter apps in my university courses.', 'Shortlisted', 3],
        ['a2', 'j1', 'u7', 'I want to learn backend development.', 'Applied', 2],
        ['a3', 'j2', 'u7', 'Portfolio attached in my CV.', 'Accepted', 4],
    ];
    foreach ($apps as [$id, $job, $stu, $cover, $status, $ago]) {
        q('INSERT INTO applications (id, job_id, student_id, cover, status, created_at) VALUES (?, ?, ?, ?, ?, ?)', [$id, $job, $stu, $cover, $status, $now - $ago * $DAY]);
    }
    q('INSERT INTO reviews (id, from_id, to_id, application_id, stars, comment, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['r1', 'u7', 'u3', 'a3', 5, 'Very supportive mentors and a clear onboarding.', $now - $DAY]);

    $notes = [
        ['n1', 'u1', 'Your application for "Junior Flutter Developer" was shortlisted.', '#/applications', 1],
        ['n2', 'u1', 'New match: "Web Development Intern" at TechNova Ltd (85% match).', '#/job/j1', 6],
        ['n3', 'u2', 'New application from Tanvir Hossain for "Web Development Intern".', '#/applicants/j1', 2],
        ['n4', 'u6', 'New employer "BizBridge Consulting" is waiting for verification.', '#/admin', 1],
    ];
    foreach ($notes as [$id, $uid, $text, $link, $ago]) {
        q('INSERT INTO notifications (id, user_id, text, link, is_read, created_at) VALUES (?, ?, ?, ?, 0, ?)', [$id, $uid, $text, $link, $now - $ago * $DAY]);
    }
}

function reset_demo_data(): void
{
    foreach (['cvs', 'reports', 'outbox', 'notifications', 'reviews', 'applications', 'jobs', 'users'] as $t) {
        db()->exec("DELETE FROM $t");
    }
    seed_demo_data();
}

// ---------------------------------------------------------------- auth (stateless signed cookie, because serverless has no session store)
function secret(): string
{
    static $s = null;
    if ($s === null) {
        $s = env('APP_SECRET') ?: hash('sha256', 'internify|' . env('DB_PASS', '') . '|' . env('DB_HOST', '') . '|' . env('DB_USER', ''));
    }
    return $s;
}

function issue_session(string $userId): void
{
    $payload = b64u(json_encode(['u' => $userId, 'e' => time() + 7 * 86400]));
    $token = $payload . '.' . b64u(hash_hmac('sha256', $payload, secret(), true));
    setcookie(COOKIE, $token, ['expires' => time() + 7 * 86400, 'path' => '/', 'secure' => is_https(), 'httponly' => true, 'samesite' => 'Lax']);
    $_COOKIE[COOKIE] = $token;
    $GLOBALS['__me'] = null;
}

function clear_session(): void
{
    setcookie(COOKIE, '', ['expires' => time() - 3600, 'path' => '/', 'secure' => is_https(), 'httponly' => true, 'samesite' => 'Lax']);
    unset($_COOKIE[COOKIE]);
    $GLOBALS['__me'] = false;
}

/** The signed-in user row, or null. Suspended accounts count as signed out. */
function current_user(): ?array
{
    if (array_key_exists('__me', $GLOBALS) && $GLOBALS['__me'] !== null) {
        return $GLOBALS['__me'] ?: null;
    }
    $me = null;
    $tok = $_COOKIE[COOKIE] ?? '';
    if ($tok && substr_count($tok, '.') === 1) {
        [$payload, $sig] = explode('.', $tok);
        if (hash_equals(b64u(hash_hmac('sha256', $payload, secret(), true)), $sig)) {
            $d = json_decode(b64u_dec($payload), true);
            if (is_array($d) && ($d['e'] ?? 0) > time()) {
                $u = row('SELECT * FROM users WHERE id = ?', [(string) $d['u']]);
                if ($u && !(int) $u['suspended']) {
                    $me = $u;
                }
            }
        }
    }
    $GLOBALS['__me'] = $me ?: false;
    return $me;
}

function require_role(string ...$roles): array
{
    $u = current_user();
    if (!$u) {
        throw new ApiError('Please log in first.', 401);
    }
    if ($roles && !in_array($u['role'], $roles, true)) {
        throw new ApiError('You do not have access to that.', 403);
    }
    return $u;
}

function require_verified_email(array $u): void
{
    if (!(int) $u['email_verified']) {
        throw new ApiError('Please verify your email first. Check the demo inbox.', 403);
    }
}

// ---------------------------------------------------------------- domain helpers
function default_profile(string $role, array $p): array
{
    if ($role === 'student') {
        return $p + ['university' => '', 'department' => '', 'year' => '', 'location' => 'Dhaka', 'skills' => [], 'categories' => [], 'bio' => '', 'resume' => ''];
    }
    if ($role === 'employer') {
        return $p + ['website' => '', 'location' => 'Dhaka', 'about' => ''];
    }
    return $p;
}

function profile_of(array $u): array
{
    $p = json_decode((string) ($u['profile'] ?? ''), true);
    return default_profile($u['role'], is_array($p) ? $p : []);
}

function match_score(array $profile, array $job): int
{
    $mine = array_map('strtolower', $profile['skills'] ?? []);
    $need = $job['skills'];
    $hit = count(array_filter($need, static fn ($s) => in_array(strtolower($s), $mine, true)));
    $overlap = count($need) ? $hit / count($need) : 0;
    $cat = in_array($job['category'], $profile['categories'] ?? [], true) ? 1 : 0;
    $loc = ($job['location'] === 'Remote' || $job['location'] === ($profile['location'] ?? '')) ? 1 : 0;
    return (int) round((0.6 * $overlap + 0.25 * $cat + 0.15 * $loc) * 100);
}

function job_out(array $r): array
{
    return [
        'id' => $r['id'], 'employerId' => $r['employer_id'], 'title' => $r['title'], 'type' => $r['type'], 'category' => $r['category'],
        'skills' => json_decode((string) $r['skills'], true) ?: [], 'location' => $r['location'], 'stipend' => $r['stipend'],
        'duration' => $r['duration'], 'deadline' => $r['deadline'], 'status' => $r['status'], 'createdAt' => (int) $r['created_at'],
        'description' => (string) $r['description'],
    ];
}

function job_by_id(string $id): ?array
{
    $r = row('SELECT * FROM jobs WHERE id = ?', [$id]);
    return $r ? job_out($r) : null;
}

function is_expired(array $job): bool
{
    return $job['deadline'] < gmdate('Y-m-d');
}

function user_out(array $r, bool $full): array
{
    $u = ['id' => $r['id'], 'role' => $r['role'], 'name' => $r['name'], 'verified' => (bool) (int) $r['verified'],
        'suspended' => (bool) (int) $r['suspended'], 'profile' => profile_of($r) ?: new stdClass()];
    if ($full) {
        $u += ['email' => $r['email'], 'emailVerified' => (bool) (int) $r['email_verified'], 'phone' => $r['phone'],
            'prefs' => ['email' => (bool) (int) $r['pref_email'], 'sms' => (bool) (int) $r['pref_sms']]];
    }
    return $u;
}

/** Name-only stub for people mentioned in reviews; reveals nothing else about them. */
function user_stub(array $r): array
{
    return ['id' => $r['id'], 'role' => $r['role'], 'name' => $r['name'], 'verified' => (bool) (int) $r['verified'],
        'suspended' => false, 'profile' => default_profile($r['role'], [])];
}

function send_message(string $channel, string $to, string $subject, string $text, string $link = ''): void
{
    q('INSERT INTO outbox (id, channel, to_addr, subject, body, link, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [new_id('m'), $channel, $to, $subject, $text, $link, now_ms()]);
}

/** In-app notification, plus a (simulated) email/SMS copy according to the user's preferences. */
function notify(string $userId, string $text, string $link): void
{
    q('INSERT INTO notifications (id, user_id, text, link, is_read, created_at) VALUES (?, ?, ?, ?, 0, ?)', [new_id('n'), $userId, $text, $link, now_ms()]);
    $u = row('SELECT email, phone, pref_email, pref_sms FROM users WHERE id = ?', [$userId]);
    if (!$u) {
        return;
    }
    if ((int) $u['pref_email']) {
        send_message('email', $u['email'], 'Internify notification', $text, $link);
    }
    if ((int) $u['pref_sms'] && $u['phone'] !== '') {
        send_message('sms', $u['phone'], '', $text, $link);
    }
}

function notify_admins(string $text, string $link): void
{
    foreach (rows("SELECT id FROM users WHERE role = 'admin'") as $a) {
        notify($a['id'], $text, $link);
    }
}

function send_verification_email(array $u): void
{
    $tok = $u['verify_token'] ?: bin2hex(random_bytes(16));
    q('UPDATE users SET verify_token = ? WHERE id = ?', [$tok, $u['id']]);
    send_message('email', $u['email'], 'Verify your Internify email',
        "Hi {$u['name']}, please confirm your email address to start using Internify.", "#/verify/$tok");
}

// ---------------------------------------------------------------- state: what the caller is allowed to see
function build_state(): array
{
    $me = current_user();
    if ($me) { // re-read: the action that just ran may have changed this user's own row
        $me = row('SELECT * FROM users WHERE id = ?', [$me['id']]) ?: $me;
    }
    $role = $me['role'] ?? null;
    $myId = $me['id'] ?? null;

    // jobs
    if ($role === 'admin') {
        $jobRows = rows('SELECT * FROM jobs');
    } elseif ($role === 'employer') {
        $jobRows = rows("SELECT * FROM jobs WHERE status = 'approved' OR employer_id = ?", [$myId]);
    } elseif ($role === 'student') {
        $jobRows = rows("SELECT * FROM jobs WHERE status = 'approved' OR id IN (SELECT job_id FROM applications WHERE student_id = ?)", [$myId]);
    } else {
        $jobRows = rows("SELECT * FROM jobs WHERE status = 'approved'");
    }
    $jobs = array_map('job_out', $jobRows);
    $jobIds = array_column($jobs, 'id');

    // applications
    if ($role === 'admin') {
        $appRows = rows('SELECT * FROM applications');
    } elseif ($role === 'employer') {
        $appRows = rows('SELECT a.* FROM applications a JOIN jobs j ON j.id = a.job_id WHERE j.employer_id = ?', [$myId]);
    } elseif ($role === 'student') {
        $appRows = rows('SELECT * FROM applications WHERE student_id = ?', [$myId]);
    } else {
        $appRows = [];
    }
    $apps = array_map(static fn ($a) => ['id' => $a['id'], 'jobId' => $a['job_id'], 'studentId' => $a['student_id'],
        'cover' => (string) $a['cover'], 'status' => $a['status'], 'createdAt' => (int) $a['created_at']], $appRows);

    // users
    $users = [];
    if ($role === 'admin') {
        foreach (rows('SELECT * FROM users') as $r) {
            $users[$r['id']] = user_out($r, true);
        }
    } else {
        $want = array_unique(array_column($jobs, 'employerId'));
        if ($role === 'employer') {
            $want = array_merge($want, array_column($apps, 'studentId'));
        }
        if ($want) {
            foreach (rows('SELECT * FROM users WHERE id IN (' . placeholders($want) . ')', array_values($want)) as $r) {
                $users[$r['id']] = user_out($r, false);
            }
        }
    }
    if ($me) {
        $users[$me['id']] = user_out($me, true);
    }

    // reviews: about visible employers, or involving me (admin sees all)
    if ($role === 'admin') {
        $revRows = rows('SELECT * FROM reviews');
    } else {
        $to = array_keys(array_filter($users, static fn ($u) => $u['role'] === 'employer'));
        $sql = 'SELECT * FROM reviews WHERE ' . ($to ? 'to_id IN (' . placeholders($to) . ')' : '1 = 0');
        $params = array_values($to);
        if ($myId) {
            $sql .= ' OR to_id = ? OR from_id = ?';
            array_push($params, $myId, $myId);
        }
        $revRows = rows($sql, $params);
    }
    $reviews = array_map(static fn ($r) => ['id' => $r['id'], 'fromId' => $r['from_id'], 'toId' => $r['to_id'], 'applicationId' => $r['application_id'],
        'stars' => (int) $r['stars'], 'comment' => (string) $r['comment'], 'createdAt' => (int) $r['created_at']], $revRows);
    $missing = array_values(array_unique(array_filter(array_column($reviews, 'fromId'), static fn ($id) => !isset($users[$id]))));
    if ($missing) {
        foreach (rows('SELECT * FROM users WHERE id IN (' . placeholders($missing) . ')', $missing) as $r) {
            $users[$r['id']] = user_stub($r);
        }
    }

    // reports (admin only), notifications and demo inbox (own)
    $reports = [];
    if ($role === 'admin') {
        $reports = array_map(static fn ($r) => ['id' => $r['id'], 'jobId' => $r['job_id'], 'reporterId' => $r['reporter_id'], 'reason' => $r['reason'],
            'note' => (string) $r['note'], 'status' => $r['status'], 'createdAt' => (int) $r['created_at']], rows('SELECT * FROM reports ORDER BY created_at DESC'));
    }
    $notifs = [];
    if ($me) {
        $notifs = array_map(static fn ($n) => ['id' => $n['id'], 'userId' => $n['user_id'], 'text' => $n['text'], 'link' => $n['link'],
            'read' => (bool) (int) $n['is_read'], 'createdAt' => (int) $n['created_at']],
            rows('SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 100', [$myId]));
    }
    if ($me) {
        $outRows = rows('SELECT * FROM outbox WHERE to_addr = ? OR to_addr = ? ORDER BY created_at DESC LIMIT 100', [$me['email'], $me['phone'] !== '' ? $me['phone'] : $me['email']]);
    } elseif (env('DEMO_INBOX', '1') !== '0') {
        // Visitors have no account yet, so the verification / reset links they need are shown publicly (never for admin accounts).
        $outRows = rows("SELECT * FROM outbox WHERE (link LIKE '#/verify/%' OR link LIKE '#/reset/%')
            AND to_addr NOT IN (SELECT email FROM users WHERE role = 'admin') ORDER BY created_at DESC LIMIT 20");
    } else {
        $outRows = [];
    }
    $outbox = array_map(static fn ($m) => ['id' => $m['id'], 'channel' => $m['channel'], 'to' => $m['to_addr'], 'subject' => $m['subject'],
        'text' => $m['body'], 'link' => $m['link'], 'createdAt' => (int) $m['created_at']], $outRows);

    $stats = [
        'students' => (int) row("SELECT COUNT(*) AS c FROM users WHERE role = 'student'")['c'],
        'verifiedEmployers' => (int) row("SELECT COUNT(*) AS c FROM users WHERE role = 'employer' AND verified = 1")['c'],
    ];

    return ['meId' => $myId, 'users' => array_values($users), 'jobs' => $jobs, 'applications' => $apps, 'reviews' => $reviews,
        'reports' => $reports, 'notifications' => $notifs, 'outbox' => $outbox, 'stats' => $stats];
}

function ok(array $extra = []): array
{
    return ['ok' => true, 'state' => build_state()] + $extra;
}

// ---------------------------------------------------------------- shared rule: change a post's status
function change_job_status(array $actor, string $jobId, string $status): void
{
    $j = job_by_id($jobId);
    if (!$j || !($actor['role'] === 'admin' || $actor['id'] === $j['employerId'])) {
        throw new ApiError('Post not found.', 404);
    }
    if (!in_array($status, ['approved', 'rejected', 'closed'], true)) {
        throw new ApiError('Invalid status.');
    }
    if ($actor['role'] === 'employer') {
        if (!in_array($status, ['closed', 'approved'], true)) {
            throw new ApiError('Employers may only close or reopen their posts.', 403);
        }
        if ($status === 'approved' && ($j['status'] !== 'closed' || is_expired($j))) {
            throw new ApiError('Edit the post (new deadline) to reopen it.');
        }
    }
    $emp = row('SELECT * FROM users WHERE id = ?', [$j['employerId']]);
    if ($actor['role'] === 'admin' && $status === 'approved' && !(int) $emp['verified']) {
        throw new ApiError('Verify this employer before approving their posts.');
    }
    q('UPDATE jobs SET status = ? WHERE id = ?', [$status, $jobId]);
    if ($status === 'rejected') {
        q("UPDATE reports SET status = 'actioned' WHERE job_id = ? AND status = 'open'", [$jobId]);
    }
    if ($status === 'approved') {
        notify($j['employerId'], "Your post \"{$j['title']}\" is now live.", "#/job/$jobId");
        foreach (rows("SELECT * FROM users WHERE role = 'student' AND suspended = 0") as $s) {
            $m = match_score(profile_of($s), $j);
            if ($m >= MATCH_THRESHOLD) {
                notify($s['id'], "New match: \"{$j['title']}\" at {$emp['name']} ($m% match).", "#/job/$jobId");
            }
        }
    } elseif ($status === 'rejected') {
        notify($j['employerId'], "Your post \"{$j['title']}\" was not approved. Please review our posting guidelines.", '#/dashboard');
    }
}

// ---------------------------------------------------------------- actions
function input(): array
{
    static $in = null;
    if ($in === null) {
        $raw = file_get_contents('php://input');
        $in = ($raw !== '' && $raw !== false) ? (json_decode($raw, true) ?: []) : [];
        if (!is_array($in)) {
            $in = [];
        }
    }
    return $in;
}

function valid_phone(string $p): bool
{
    return $p === '' || (bool) preg_match('/^\+?[0-9\s-]{7,15}$/', $p);
}

function pick_list($v, array $allowed): array
{
    $v = is_array($v) ? $v : [];
    return array_values(array_intersect($allowed, array_map('strval', $v)));
}

function handle(string $a): array
{
    $in = $a === 'cv_upload' ? [] : input(); // the CV upload body is the raw PDF, not JSON
    switch ($a) {
        case 'state':
            return ['state' => build_state()];

        case 'signup': {
            $role = ($in['role'] ?? '') === 'employer' ? 'employer' : 'student';
            $name = clip($in['name'] ?? '', 120);
            $email = strtolower(clip($in['email'] ?? '', 190));
            $extra = clip($in['extra'] ?? '', 200);
            $phone = clip($in['phone'] ?? '', 20);
            $pass = (string) ($in['password'] ?? '');
            if ($name === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
                throw new ApiError('Please enter your name and a valid email address.');
            }
            if ($role === 'student' && $extra === '') {
                throw new ApiError('Please enter your university.');
            }
            if (!valid_phone($phone)) {
                throw new ApiError('Please enter a valid mobile number.');
            }
            if (strlen($pass) < 6) {
                throw new ApiError('Password must be at least 6 characters.');
            }
            if (row('SELECT id FROM users WHERE email = ?', [$email])) {
                throw new ApiError('An account with this email already exists.', 409);
            }
            $profile = $role === 'student'
                ? ['university' => $extra, 'department' => '', 'year' => '', 'location' => 'Dhaka', 'skills' => [], 'categories' => [], 'bio' => '', 'resume' => '']
                : ['website' => $extra, 'location' => 'Dhaka', 'about' => ''];
            $id = new_id('u');
            $token = bin2hex(random_bytes(16));
            q('INSERT INTO users (id, role, name, email, password_hash, verified, suspended, email_verified, phone, pref_email, pref_sms, verify_token, profile, created_at)
               VALUES (?, ?, ?, ?, ?, ?, 0, 0, ?, 1, ?, ?, ?, ?)',
                [$id, $role, $name, $email, password_hash($pass, PASSWORD_DEFAULT), $role === 'student' ? 1 : 0, $phone, $phone !== '' ? 1 : 0, $token, json_encode($profile, JSON_UNESCAPED_UNICODE), now_ms()]);
            if ($role === 'employer') {
                notify_admins("New employer \"$name\" is waiting for verification.", '#/admin');
            }
            send_verification_email(row('SELECT * FROM users WHERE id = ?', [$id]));
            issue_session($id);
            return ok();
        }

        case 'login': {
            $email = strtolower(clip($in['email'] ?? '', 190));
            $u = row('SELECT * FROM users WHERE email = ?', [$email]);
            // Verify against a dummy hash for unknown emails so response time does not reveal which accounts exist.
            $good = password_verify((string) ($in['password'] ?? ''), $u['password_hash'] ?? password_hash('no-such-user', PASSWORD_DEFAULT));
            if (!$u || !$good) {
                throw new ApiError('Invalid email or password.', 401);
            }
            if ((int) $u['suspended']) {
                throw new ApiError('This account is suspended. Contact support.', 403);
            }
            issue_session($u['id']);
            return ok(['name' => $u['name']]);
        }

        case 'logout':
            clear_session();
            return ok();

        case 'resend_verification': {
            $me = require_role();
            send_verification_email($me);
            return ok();
        }

        case 'verify': {
            $tok = clip($in['token'] ?? '', 64);
            $u = $tok !== '' ? row("SELECT * FROM users WHERE verify_token = ? AND verify_token <> ''", [$tok]) : null;
            if (!$u) {
                return ['ok' => false];
            }
            q("UPDATE users SET email_verified = 1, verify_token = '' WHERE id = ?", [$u['id']]);
            notify($u['id'], 'Your email address has been verified.', '#/dashboard');
            return ['ok' => true, 'name' => $u['name']];
        }

        case 'forgot': {
            $email = strtolower(clip($in['email'] ?? '', 190));
            $u = row('SELECT * FROM users WHERE email = ?', [$email]);
            if ($u) {
                $tok = bin2hex(random_bytes(16));
                q('UPDATE users SET reset_token = ?, reset_exp = ? WHERE id = ?', [$tok, now_ms() + 30 * 60 * 1000, $u['id']]);
                send_message('email', $u['email'], 'Reset your Internify password', 'Use this link within 30 minutes to choose a new password.', "#/reset/$tok");
            }
            return ['ok' => true]; // same answer whether or not the email exists
        }

        case 'reset_check': {
            $tok = clip($in['token'] ?? '', 64);
            $u = $tok !== '' ? row("SELECT id FROM users WHERE reset_token = ? AND reset_token <> '' AND reset_exp > ?", [$tok, now_ms()]) : null;
            return ['ok' => (bool) $u];
        }

        case 'reset': {
            $tok = clip($in['token'] ?? '', 64);
            $pass = (string) ($in['password'] ?? '');
            $u = $tok !== '' ? row("SELECT id FROM users WHERE reset_token = ? AND reset_token <> '' AND reset_exp > ?", [$tok, now_ms()]) : null;
            if (!$u) {
                throw new ApiError('This link has expired.', 410);
            }
            if (strlen($pass) < 6) {
                throw new ApiError('Password must be at least 6 characters.');
            }
            q("UPDATE users SET password_hash = ?, reset_token = '', reset_exp = 0 WHERE id = ?", [password_hash($pass, PASSWORD_DEFAULT), $u['id']]);
            return ['ok' => true];
        }

        case 'profile_save': {
            $me = require_role();
            $name = clip($in['name'] ?? '', 120);
            $phone = clip($in['phone'] ?? '', 20);
            $prefs = is_array($in['prefs'] ?? null) ? $in['prefs'] : [];
            $pe = !empty($prefs['email']);
            $ps = !empty($prefs['sms']);
            if ($name === '') {
                throw new ApiError('Please enter a name.');
            }
            if (!valid_phone($phone)) {
                throw new ApiError('Please enter a valid mobile number.');
            }
            if ($ps && $phone === '') {
                throw new ApiError('Add a mobile number to receive SMS alerts.');
            }
            $p = profile_of($me);
            $loc = in_array($in['location'] ?? '', LOCATIONS, true) ? $in['location'] : $p['location'];
            if ($me['role'] === 'student') {
                $p = array_merge($p, [
                    'university' => clip($in['university'] ?? '', 150), 'department' => clip($in['department'] ?? '', 80), 'year' => clip($in['year'] ?? '', 40),
                    'location' => $loc, 'skills' => pick_list($in['skills'] ?? [], SKILLS), 'categories' => pick_list($in['categories'] ?? [], CATEGORIES),
                    'bio' => clip($in['bio'] ?? '', 1000),
                ]);
            } elseif ($me['role'] === 'employer') {
                $p = array_merge($p, ['website' => clip($in['website'] ?? '', 200), 'location' => $loc, 'about' => clip($in['about'] ?? '', 2000)]);
            }
            q('UPDATE users SET name = ?, phone = ?, pref_email = ?, pref_sms = ?, profile = ? WHERE id = ?',
                [$name, $phone, $pe ? 1 : 0, $ps ? 1 : 0, json_encode($p, JSON_UNESCAPED_UNICODE), $me['id']]);
            return ok();
        }

        case 'cv_upload': {
            $me = require_role('student');
            $data = file_get_contents('php://input');
            if ($data === false || $data === '') {
                throw new ApiError('No file received.');
            }
            if (strlen($data) > MAX_CV_BYTES) {
                throw new ApiError('CV must be smaller than 4 MB.', 413);
            }
            if (!str_starts_with($data, '%PDF')) {
                throw new ApiError('CV must be a PDF file.', 415);
            }
            $fname = mb_substr(preg_replace('/[^\w .()\-]+/u', '_', basename((string) ($_GET['name'] ?? 'cv.pdf'))), 0, 100) ?: 'cv.pdf';
            q('DELETE FROM cvs WHERE user_id = ?', [$me['id']]);
            $st = db()->prepare('INSERT INTO cvs (user_id, filename, data) VALUES (?, ?, ?)');
            $st->bindValue(1, $me['id']);
            $st->bindValue(2, $fname);
            $st->bindValue(3, $data, PDO::PARAM_LOB);
            $st->execute();
            $p = profile_of($me);
            $p['resume'] = $fname;
            q('UPDATE users SET profile = ? WHERE id = ?', [json_encode($p, JSON_UNESCAPED_UNICODE), $me['id']]);
            return ok();
        }

        case 'job_save': {
            $me = require_role('employer');
            require_verified_email($me);
            $id = clip($in['jobId'] ?? '', 24);
            $f = [
                'title' => clip($in['title'] ?? '', 200), 'type' => $in['type'] ?? '', 'category' => $in['category'] ?? '', 'location' => $in['location'] ?? '',
                'stipend' => clip($in['stipend'] ?? '', 80), 'duration' => clip($in['duration'] ?? '', 80), 'deadline' => clip($in['deadline'] ?? '', 10),
                'description' => clip($in['description'] ?? '', 5000),
            ];
            $skills = pick_list($in['skills'] ?? [], SKILLS);
            if ($f['title'] === '' || $f['stipend'] === '' || $f['duration'] === '' || $f['description'] === '') {
                throw new ApiError('Please fill in all required fields.');
            }
            if (!in_array($f['type'], JOB_TYPES, true) || !in_array($f['category'], CATEGORIES, true) || !in_array($f['location'], LOCATIONS, true)) {
                throw new ApiError('Invalid type, category or location.');
            }
            if (!$skills) {
                throw new ApiError('Please select at least one required skill.');
            }
            if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $f['deadline']) || $f['deadline'] < gmdate('Y-m-d')) {
                throw new ApiError('Deadline must be today or later.');
            }
            if ($id !== '') {
                $j = job_by_id($id);
                if (!$j || $j['employerId'] !== $me['id']) {
                    throw new ApiError('Post not found.', 404);
                }
                q("UPDATE jobs SET title = ?, type = ?, category = ?, location = ?, stipend = ?, duration = ?, deadline = ?, description = ?, skills = ?, status = 'pending' WHERE id = ?",
                    [$f['title'], $f['type'], $f['category'], $f['location'], $f['stipend'], $f['duration'], $f['deadline'], $f['description'], json_encode($skills), $id]);
            } else {
                $id = new_id('j');
                q("INSERT INTO jobs (id, employer_id, title, type, category, skills, location, stipend, duration, deadline, status, description, created_at)
                   VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?)",
                    [$id, $me['id'], $f['title'], $f['type'], $f['category'], json_encode($skills), $f['location'], $f['stipend'], $f['duration'], $f['deadline'], $f['description'], now_ms()]);
            }
            $isEdit = !empty($in['jobId']);
            notify_admins(($isEdit ? 'Updated post' : 'New post') . " \"{$f['title']}\" by {$me['name']} needs approval.", '#/admin');
            return ok(['jobId' => $id]);
        }

        case 'job_status': {
            $me = require_role('employer', 'admin');
            change_job_status($me, clip($in['jobId'] ?? '', 24), (string) ($in['status'] ?? ''));
            return ok();
        }

        case 'apply': {
            $me = require_role('student');
            require_verified_email($me);
            if (profile_of($me)['resume'] === '') {
                throw new ApiError('Please upload your CV in your profile first.');
            }
            $j = job_by_id(clip($in['jobId'] ?? '', 24));
            if (!$j || $j['status'] !== 'approved' || is_expired($j)) {
                throw new ApiError('This post is no longer open.');
            }
            if (row('SELECT id FROM applications WHERE job_id = ? AND student_id = ?', [$j['id'], $me['id']])) {
                throw new ApiError('You have already applied.', 409);
            }
            q("INSERT INTO applications (id, job_id, student_id, cover, status, created_at) VALUES (?, ?, ?, ?, 'Applied', ?)",
                [new_id('a'), $j['id'], $me['id'], clip($in['cover'] ?? '', 3000), now_ms()]);
            notify($j['employerId'], "New application from {$me['name']} for \"{$j['title']}\".", "#/applicants/{$j['id']}");
            return ok();
        }

        case 'app_status': {
            $me = require_role('employer');
            $status = (string) ($in['status'] ?? '');
            if (!in_array($status, ['Shortlisted', 'Accepted', 'Rejected'], true)) {
                throw new ApiError('Invalid status.');
            }
            $app = row('SELECT * FROM applications WHERE id = ?', [clip($in['appId'] ?? '', 24)]);
            $j = $app ? job_by_id($app['job_id']) : null;
            if (!$j || $j['employerId'] !== $me['id']) {
                throw new ApiError('Application not found.', 404);
            }
            q('UPDATE applications SET status = ? WHERE id = ?', [$status, $app['id']]);
            notify($app['student_id'], "Your application for \"{$j['title']}\" was " . strtolower($status) . '.', '#/applications');
            return ok();
        }

        case 'withdraw': {
            $me = require_role('student');
            $app = row('SELECT * FROM applications WHERE id = ? AND student_id = ?', [clip($in['appId'] ?? '', 24), $me['id']]);
            if (!$app || !in_array($app['status'], ['Applied', 'Shortlisted'], true)) {
                throw new ApiError('Application not found.', 404);
            }
            $j = job_by_id($app['job_id']);
            q('DELETE FROM applications WHERE id = ?', [$app['id']]);
            notify($j['employerId'], "{$me['name']} withdrew their application for \"{$j['title']}\".", "#/applicants/{$j['id']}");
            return ok();
        }

        case 'review': {
            $me = require_role('student', 'employer');
            $stars = (int) ($in['stars'] ?? 0);
            if ($stars < 1 || $stars > 5) {
                throw new ApiError('Please choose 1-5 stars.');
            }
            $app = row('SELECT * FROM applications WHERE id = ?', [clip($in['applicationId'] ?? '', 24)]);
            $j = $app ? job_by_id($app['job_id']) : null;
            if (!$j || $app['status'] !== 'Accepted') {
                throw new ApiError('You can only rate after an application is accepted.');
            }
            if ($me['role'] === 'student' && $app['student_id'] === $me['id']) {
                $toId = $j['employerId'];
            } elseif ($me['role'] === 'employer' && $j['employerId'] === $me['id']) {
                $toId = $app['student_id'];
            } else {
                throw new ApiError('You cannot rate this application.', 403);
            }
            if (row('SELECT id FROM reviews WHERE application_id = ? AND from_id = ?', [$app['id'], $me['id']])) {
                throw new ApiError('You already rated this.', 409);
            }
            q('INSERT INTO reviews (id, from_id, to_id, application_id, stars, comment, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
                [new_id('r'), $me['id'], $toId, $app['id'], $stars, clip($in['comment'] ?? '', 1000), now_ms()]);
            notify($toId, "{$me['name']} rated you {$stars}★.", '#/profile');
            return ok();
        }

        case 'report': {
            $me = require_role();
            $j = job_by_id(clip($in['jobId'] ?? '', 24));
            if (!$j) {
                throw new ApiError('Post not found.', 404);
            }
            if (row("SELECT id FROM reports WHERE job_id = ? AND reporter_id = ? AND status = 'open'", [$j['id'], $me['id']])) {
                throw new ApiError('You already reported this post.', 409);
            }
            q("INSERT INTO reports (id, job_id, reporter_id, reason, note, status, created_at) VALUES (?, ?, ?, ?, ?, 'open', ?)",
                [new_id('rp'), $j['id'], $me['id'], clip($in['reason'] ?? 'Other', 120), clip($in['note'] ?? '', 1000), now_ms()]);
            notify_admins("A post was reported: \"{$j['title']}\".", '#/admin');
            return ok();
        }

        case 'report_resolve': {
            $me = require_role('admin');
            $r = row('SELECT * FROM reports WHERE id = ?', [clip($in['reportId'] ?? '', 24)]);
            if (!$r) {
                throw new ApiError('Report not found.', 404);
            }
            if (($in['action'] ?? '') === 'remove') {
                change_job_status($me, $r['job_id'], 'rejected');
            } else {
                q("UPDATE reports SET status = 'dismissed' WHERE id = ?", [$r['id']]);
            }
            return ok();
        }

        case 'verify_employer': {
            require_role('admin');
            $e = row("SELECT * FROM users WHERE id = ? AND role = 'employer'", [clip($in['userId'] ?? '', 24)]);
            if (!$e) {
                throw new ApiError('Employer not found.', 404);
            }
            q('UPDATE users SET verified = 1 WHERE id = ?', [$e['id']]);
            notify($e['id'], 'Your company has been verified. Your posts can now go live.', '#/dashboard');
            return ok(['name' => $e['name']]);
        }

        case 'toggle_suspend': {
            require_role('admin');
            $x = row("SELECT * FROM users WHERE id = ? AND role <> 'admin'", [clip($in['userId'] ?? '', 24)]);
            if (!$x) {
                throw new ApiError('User not found.', 404);
            }
            $now = (int) $x['suspended'] ? 0 : 1;
            q('UPDATE users SET suspended = ? WHERE id = ?', [$now, $x['id']]);
            return ok(['name' => $x['name'], 'suspended' => (bool) $now]);
        }

        case 'notifications_read': {
            $me = require_role();
            q('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [$me['id']]);
            return ['ok' => true];
        }

        case 'reset_demo': {
            require_role('admin');
            reset_demo_data();
            return ok();
        }
    }
    throw new ApiError('Unknown action.', 404);
}

function serve_cv(): never
{
    $me = require_role();
    $sid = clip($_GET['id'] ?? '', 24);
    $allowed = $me['id'] === $sid || $me['role'] === 'admin'
        || ($me['role'] === 'employer' && row('SELECT a.id FROM applications a JOIN jobs j ON j.id = a.job_id WHERE a.student_id = ? AND j.employer_id = ?', [$sid, $me['id']]));
    if (!$allowed) {
        throw new ApiError('You cannot view this CV.', 403);
    }
    $st = db()->prepare('SELECT filename, data FROM cvs WHERE user_id = ?');
    $st->execute([$sid]);
    $r = $st->fetch();
    if (!$r) {
        throw new ApiError('No CV file has been uploaded.', 404);
    }
    $data = is_resource($r['data']) ? stream_get_contents($r['data']) : $r['data'];
    header('Content-Type: application/pdf');
    header('Content-Disposition: inline; filename="' . str_replace('"', '', $r['filename']) . '"');
    header('Cache-Control: private, no-store');
    header('X-Content-Type-Options: nosniff');
    header('Content-Length: ' . strlen($data));
    echo $data;
    exit;
}

// ---------------------------------------------------------------- entry point
$action = (string) ($_GET['a'] ?? '');
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$readOnly = in_array($action, ['state', 'cv'], true);

try {
    if ($readOnly ? $method !== 'GET' : $method !== 'POST') {
        throw new ApiError('Method not allowed.', 405);
    }
    // A custom header cannot be sent cross-site without a CORS preflight (which we never grant): blocks CSRF.
    if (!$readOnly && ($_SERVER['HTTP_X_INTERNIFY'] ?? '') !== '1') {
        throw new ApiError('Bad request.', 400);
    }

    $attempt = 0;
    while (true) {
        try {
            if ($action === 'cv') {
                serve_cv();
            }
            $pdo = db();
            if (!$readOnly) {
                $pdo->beginTransaction();
            }
            $result = handle($action);
            if (!$readOnly && $pdo->inTransaction()) {
                $pdo->commit();
            }
            send_json($result);
        } catch (PDOException $e) {
            if (isset($pdo) && $pdo->inTransaction()) {
                $pdo->rollBack();
            }
            if ($attempt++ === 0 && is_missing_table($e)) { // first run: create tables + demo data, then retry once
                setup_schema();
                $GLOBALS['__me'] = null;
                continue;
            }
            throw $e;
        } catch (ApiError $e) {
            if (isset($pdo) && $pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $e;
        }
    }
} catch (ApiError $e) {
    send_json(['error' => $e->getMessage()], $e->status);
} catch (Throwable $e) {
    error_log('[internify] ' . $e->getMessage());
    $hint = env('DEBUG') === '1' ? ' (' . $e->getMessage() . ')' : '';
    send_json(['error' => 'Server error. Please try again.' . $hint], 500);
}
