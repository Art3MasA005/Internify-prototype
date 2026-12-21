// Internify clickable prototype: hash-routed single page app with a localStorage "backend".
// The data layer (db / save / helpers) is the part that will be replaced by Laravel API calls.

const DB_KEY = 'internify_db_v1';
const SESSION_KEY = 'internify_session_v1';

let db = loadDb();

function loadDb() {
  const raw = localStorage.getItem(DB_KEY);
  if (raw) {
    try { return migrate(JSON.parse(raw)); } catch (e) { /* fall through to seed */ }
  }
  const fresh = JSON.parse(JSON.stringify(SEED));
  localStorage.setItem(DB_KEY, JSON.stringify(fresh));
  return fresh;
}
// Older saved data (before outbox/reports/preferences existed) is upgraded in place.
function migrate(d) {
  d.outbox = d.outbox || [];
  d.reports = d.reports || [];
  d.users.forEach((u) => {
    if (u.emailVerified === undefined) u.emailVerified = true;
    u.phone = u.phone || '';
    u.prefs = u.prefs || { email: true, sms: false };
  });
  return d;
}
function save() { localStorage.setItem(DB_KEY, JSON.stringify(db)); }
async function resetDemo() {
  localStorage.removeItem(DB_KEY);
  localStorage.removeItem(SESSION_KEY);
  try { await clearFiles(); } catch (e) { /* ignore */ }
  db = loadDb();
  toast('Demo data has been reset.');
  go('#/');
}

// Uploaded CVs live in IndexedDB (too big for localStorage); the Laravel version will use file storage.
function filesDb() {
  return new Promise((res, rej) => {
    const r = indexedDB.open('internify_files', 1);
    r.onupgradeneeded = () => r.result.createObjectStore('files');
    r.onsuccess = () => res(r.result);
    r.onerror = () => rej(r.error);
  });
}
// If IndexedDB is unavailable (private mode, embedded/sandboxed frames), CVs are kept in memory for this visit.
const memFiles = new Map();
async function fileOp(mode, fn) {
  let conn;
  try { conn = await filesDb(); } catch (e) { conn = null; }
  if (!conn) {
    const mem = {
      put: (blob, key) => { memFiles.set(key, blob); return { result: key }; },
      get: (key) => ({ result: memFiles.get(key) }),
      clear: () => { memFiles.clear(); return { result: undefined }; },
    };
    return fn(mem).result;
  }
  return new Promise((res, rej) => {
    const tx = conn.transaction('files', mode);
    const req = fn(tx.objectStore('files'));
    tx.oncomplete = () => { conn.close(); res(req.result); };
    tx.onerror = () => { conn.close(); rej(tx.error); };
  });
}
const putFile = (key, blob) => fileOp('readwrite', (s) => s.put(blob, key));
const getFile = (key) => fileOp('readonly', (s) => s.get(key));
const clearFiles = () => fileOp('readwrite', (s) => s.clear());

// ---------- helpers ----------
const $ = (sel) => document.querySelector(sel);
const uid = (p) => p + Math.random().toString(36).slice(2, 9);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const userById = (id) => db.users.find((u) => u.id === id);
const jobById = (id) => db.jobs.find((j) => j.id === id);
const me = () => {
  const u = userById(localStorage.getItem(SESSION_KEY));
  return u && !u.suspended ? u : null; // a suspended account is signed out immediately
};
const todayStr = () => new Date().toISOString().slice(0, 10);
const isExpired = (j) => j.deadline < todayStr();
const go = (hash) => { if (location.hash === hash) render(); else location.hash = hash; };
const fmtDate = (ts) => new Date(ts).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
const LOGO_COLORS = ['#ff7675', '#6c5ce7', '#00b894', '#fdcb6e', '#0984e3', '#e17055'];
const logoColor = (id) => LOGO_COLORS[id.split('').reduce((a, c) => a + c.charCodeAt(0), 0) % LOGO_COLORS.length];

function toast(msg, type = 'ok') {
  document.querySelectorAll('.toast').forEach((x) => x.remove()); // one toast at a time
  const t = document.createElement('div');
  t.className = 'toast ' + type;
  t.textContent = msg;
  document.body.appendChild(t);
  setTimeout(() => t.classList.add('show'), 10);
  setTimeout(() => { t.classList.remove('show'); setTimeout(() => t.remove(), 300); }, 2600);
}

// Notification service: every in-app notification is also "delivered" by email (and SMS, if the user opted in).
// Delivered messages land in db.outbox, which the Demo Inbox page shows. A real mail/SMS gateway replaces this later.
function notify(userId, text, link) {
  db.notifications.unshift({ id: uid('n'), userId, text, link, read: false, createdAt: Date.now() });
  const u = userById(userId);
  if (!u) return;
  const prefs = u.prefs || {};
  if (prefs.email) sendMessage('email', u.email, 'Internify notification', text, link);
  if (prefs.sms && u.phone) sendMessage('sms', u.phone, '', text, link);
}
function sendMessage(channel, to, subject, text, link) {
  db.outbox.unshift({ id: uid('m'), channel, to, subject, text, link: link || '', createdAt: Date.now() });
  db.outbox.length = Math.min(db.outbox.length, 200);
}

// Rule-based recommendation (v1): 60% skill overlap + 25% preferred category + 15% location fit.
function matchScore(student, job) {
  const mine = new Set((student.profile.skills || []).map((s) => s.toLowerCase()));
  const overlap = job.skills.length ? job.skills.filter((s) => mine.has(s.toLowerCase())).length / job.skills.length : 0;
  const cat = (student.profile.categories || []).includes(job.category) ? 1 : 0;
  const loc = job.location === 'Remote' || job.location === student.profile.location ? 1 : 0;
  return Math.round((0.6 * overlap + 0.25 * cat + 0.15 * loc) * 100);
}
const MATCH_THRESHOLD = 50;

function avgRating(userId) {
  const r = db.reviews.filter((x) => x.toId === userId);
  if (!r.length) return null;
  return { avg: (r.reduce((a, x) => a + x.stars, 0) / r.length).toFixed(1), count: r.length };
}
const stars = (n) => '★'.repeat(n) + '☆'.repeat(5 - n);
const liveJobs = () => db.jobs.filter((j) => j.status === 'approved' && !isExpired(j));

function requireRole(...roles) {
  const u = me();
  if (!u) { toast('Please log in first.', 'warn'); go('#/login'); return null; }
  if (roles.length && !roles.includes(u.role)) { toast('You do not have access to that page.', 'warn'); go('#/dashboard'); return null; }
  return u;
}

function requireVerifiedEmail(u) {
  if (u.emailVerified) return true;
  toast('Please verify your email first. Check the demo inbox.', 'warn');
  go('#/outbox');
  return false;
}

// Only students (and logged-out visitors) browse and apply. Employers and admins manage from their dashboards.
function canBrowse() { const u = me(); return !u || u.role === 'student'; }

// ---------- layout ----------
const BRAND = '<span class="logo-mark">I</span>Internify';
function navbar() {
  const u = me();
  const cur = location.hash.split('?')[0] || '#/';
  const nl = (href, label, extra = '') => `<a href="${href}" class="${cur === href ? 'active' : ''}" ${extra}>${label}</a>`;
  const unread = u ? db.notifications.filter((n) => n.userId === u.id && !n.read).length : 0;
  const links = u
    ? `${nl('#/dashboard', 'Dashboard')}${u.role === 'student' ? nl('#/browse', 'Browse') : ''}
       ${u.role === 'student' ? nl('#/applications', 'My Applications') : ''}
       ${u.role === 'employer' ? nl('#/post', 'Post a Job') : ''}
       ${u.role === 'admin' ? nl('#/admin', 'Admin Panel') : ''}`
    : `${nl('#/', 'Home')}${nl('#/browse', 'Browse')}<a href="#/" onclick="setTimeout(()=>document.getElementById('how')?.scrollIntoView({behavior:'smooth'}),50)">How It Works</a>`;
  const right = u
    ? `<a class="bell" href="#/notifications" title="Notifications">🔔${unread ? `<span>${unread}</span>` : ''}</a>
       <a class="nav-user" href="#/profile">${esc(u.name)} <small>(${u.role})</small></a>
       <button class="btn ghost sm" onclick="logout()">Logout</button>`
    : `<a href="#/login" class="nav-login">Login</a><a class="btn white sm" href="#/signup">Sign Up</a>`;
  return `<nav class="nav"><div class="container nav-in">
    <a class="brand" href="#/">${BRAND}</a>
    <div class="nav-links">${links}</div>
    <div class="nav-right">${right}</div></div></nav>`;
}

function footer() {
  return `<footer class="footer"><div class="container foot-grid">
    <div><div class="brand">${BRAND}</div><p>Connecting talent with opportunity.</p>
      <div class="socials"><span>f</span><span>x</span><span>in</span><span>ig</span></div></div>
    <div><h4>Quick Links</h4><a href="#/">Home</a>${canBrowse() ? '<a href="#/browse">Internships</a>' : ''}${me() ? '' : '<a href="#/login">Login</a><a href="#/signup">Register</a>'}<a href="#/outbox">Demo inbox (email/SMS)</a></div>
    <div><h4>Contact</h4><p>✉ contact@internify.example</p><p>☎ +880 1XXX-XXXXXX</p><p>📍 Dhaka, Bangladesh</p></div>
  </div><div class="container foot-bottom">© ${new Date().getFullYear()} Internify. All rights reserved. ·
    <a href="javascript:void(0)" onclick="resetDemo()">Reset demo data</a></div></footer>`;
}

function jobCard(j) {
  const emp = userById(j.employerId);
  const u = me();
  const m = u && u.role === 'student' ? matchScore(u, j) : null;
  return `<div class="card job">
    <div class="job-top">
      <div class="logo" style="background:${logoColor(emp.id)}">${esc(emp.name[0])}</div>
      <div class="job-title"><small>${esc(emp.name)} ${emp.verified ? '<span class="vbadge" title="Verified employer">✔</span>' : ''}</small>
        <h3>${esc(j.title)}</h3></div>
      ${m !== null ? `<span class="match ${m >= 70 ? 'hi' : m >= MATCH_THRESHOLD ? 'mid' : 'lo'}">${m}% match</span>` : ''}
    </div>
    <div class="tags"><span>${esc(j.type)}</span><span>${esc(j.category)}</span><span>📍 ${esc(j.location)}</span><span>⏱ ${esc(j.duration)}</span></div>
    <div class="job-bottom"><div><b>${esc(j.stipend)}</b><small>Apply by ${esc(j.deadline)}</small></div>
      <a class="btn sm" href="#/job/${j.id}">${canBrowse() ? 'Apply Now' : 'View'}</a></div>
  </div>`;
}

// ---------- pages ----------
function pageHome() {
  const jobs = liveJobs().slice().sort((a, b) => b.createdAt - a.createdAt);
  return `
  <section class="hero"><div class="container">
    <span class="hero-badge"><i></i>${liveJobs().length} live opportunities, updated weekly</span>
    <h1>A Passion For <em>Opportunities</em></h1>
    <p>Internify connects students with employers for internships and jobs — with personalized recommendations, application tracking, and centralized recruitment.</p>
    ${canBrowse() ? `<form class="hero-search" onsubmit="heroSearch(event)">
      <input id="h-q" placeholder="Job title, skill or company" aria-label="Search opportunities">
      <select id="h-cat" aria-label="Category"><option value="">All categories</option>${CATEGORIES.map((c) => `<option>${c}</option>`).join('')}</select>
      <button class="btn">Search</button>
    </form>` : ''}
    <div class="hero-btns">${canBrowse() ? '<a class="btn white" href="#/browse">Browse Internships</a>' : '<a class="btn white" href="#/dashboard">Go to Dashboard</a>'}${me()?.role === 'admin' ? '' : `<a class="btn outline-white" href="${me()?.role === 'employer' ? '#/post' : '#/signup?role=employer'}">Post a Job</a>`}</div>
    <div class="hero-stats"><div><b>${liveJobs().length}</b>Live opportunities</div><div><b>${db.users.filter((u) => u.role === 'employer' && u.verified).length}</b>Verified employers</div><div><b>${db.users.filter((u) => u.role === 'student').length}</b>Students</div></div>
  </div></section>

  <section class="section"><div class="container">
    <span class="eyebrow">What we do</span><h2 class="center">Our Services</h2><p class="center muted">Specialized services for students and employers</p>
    <div class="grid3">
      <div class="card svc"><div class="ico">🎓</div><h3>For Students</h3><p>Find the perfect internship to kickstart your career with our curated opportunities.</p></div>
      <div class="card svc"><div class="ico">🏢</div><h3>For Employers</h3><p>Discover talented students ready to contribute to your organization's success.</p></div>
      <div class="card svc"><div class="ico">🤝</div><h3>Matching</h3><p>Our smart matching connects students with ideal internship positions based on skills.</p></div>
    </div></div></section>

  ${canBrowse() ? `<section class="section alt"><div class="container">
    <span class="eyebrow">Opportunities</span><h2 class="center">Browse our top internship opportunities</h2><p class="center muted">New openings added every week</p>
    <div class="chips center-row" id="home-cats">
      ${['All Categories', ...CATEGORIES].map((c, i) => `<button class="chip ${i === 0 ? 'active' : ''}" onclick="homeFilter('${c}', this)">${c}</button>`).join('')}
    </div>
    <div class="grid3" id="home-jobs">${jobs.slice(0, 6).map(jobCard).join('')}</div>
    <div class="center" style="margin-top:24px"><a class="btn" href="#/browse">View all opportunities →</a></div>
  </div></section>` : ''}

  <section class="section" id="how"><div class="container">
    <span class="eyebrow">Simple process</span><h2 class="center">How It Works</h2><p class="center muted">Simple steps to get started</p>
    <div class="grid3 steps">
      <div><div class="step">1</div><h3>Create an Account</h3><p class="muted">Register as a student or employer</p></div>
      <div><div class="step">2</div><h3>Find or Post</h3><p class="muted">Students browse, employers post internships</p></div>
      <div><div class="step">3</div><h3>Connect</h3><p class="muted">Students apply, employers review applications</p></div>
    </div></div></section>`;
}

function heroSearch(e) {
  e.preventDefault();
  const q = $('#h-q').value.trim(), cat = $('#h-cat').value;
  const qs = [q && 'q=' + encodeURIComponent(q), cat && 'cat=' + encodeURIComponent(cat)].filter(Boolean).join('&');
  go('#/browse' + (qs ? '?' + qs : ''));
}

function homeFilter(cat, btn) {
  document.querySelectorAll('#home-cats .chip').forEach((b) => b.classList.remove('active'));
  btn.classList.add('active');
  const jobs = liveJobs().filter((j) => cat === 'All Categories' || j.category === cat);
  $('#home-jobs').innerHTML = jobs.length ? jobs.slice(0, 6).map(jobCard).join('') : '<p class="muted center">No openings in this category yet.</p>';
}

function pageBrowse(params) {
  return `<section class="page"><div class="container">
    <h1>Browse Opportunities</h1>
    <div class="card filters">
      <input id="f-q" placeholder="Search by title, skill or company…" value="${esc(params.get('q') || '')}" oninput="applyFilters()">
      <select id="f-cat" onchange="applyFilters()"><option value="">All categories</option>${CATEGORIES.map((c) => `<option ${params.get('cat') === c ? 'selected' : ''}>${c}</option>`).join('')}</select>
      <select id="f-type" onchange="applyFilters()"><option value="">All types</option>${JOB_TYPES.map((c) => `<option>${c}</option>`).join('')}</select>
      <select id="f-loc" onchange="applyFilters()"><option value="">Any location</option>${LOCATIONS.map((c) => `<option>${c}</option>`).join('')}</select>
      ${me()?.role === 'student' ? '<select id="f-sort" onchange="applyFilters()"><option value="new">Newest first</option><option value="match">Best match first</option></select>' : ''}
    </div>
    <p class="muted" id="f-count"></p>
    <div class="grid3" id="browse-list"></div>
  </div></section>`;
}

function applyFilters() {
  const q = $('#f-q').value.trim().toLowerCase();
  const cat = $('#f-cat').value, type = $('#f-type').value, loc = $('#f-loc').value;
  const sort = $('#f-sort')?.value || 'new';
  let jobs = liveJobs().filter((j) => {
    const emp = userById(j.employerId);
    const hay = [j.title, emp.name, ...j.skills].join(' ').toLowerCase();
    return (!q || hay.includes(q)) && (!cat || j.category === cat) && (!type || j.type === type) && (!loc || j.location === loc);
  });
  const u = me();
  jobs.sort(sort === 'match' && u ? (a, b) => matchScore(u, b) - matchScore(u, a) : (a, b) => b.createdAt - a.createdAt);
  $('#f-count').textContent = `${jobs.length} opportunit${jobs.length === 1 ? 'y' : 'ies'} found`;
  $('#browse-list').innerHTML = jobs.length ? jobs.map(jobCard).join('') : '<div class="empty">No results. Try removing a filter.</div>';
}

function pageJob(id) {
  const j = jobById(id);
  const u = me();
  if (!j || ((j.status !== 'approved' || isExpired(j)) && !(u && (u.role === 'admin' || u.id === j.employerId)) && !(u && db.applications.some((a) => a.jobId === j.id && a.studentId === u.id)))) {
    return `<section class="page"><div class="container"><div class="empty">This opportunity is not available.</div></div></section>`;
  }
  const emp = userById(j.employerId);
  const rating = avgRating(emp.id);
  let action = '';
  if (!u) action = `<a class="btn block" href="#/login">Log in to apply</a>`;
  else if (u.role === 'student') {
    const existing = db.applications.find((a) => a.jobId === j.id && a.studentId === u.id);
    const m = matchScore(u, j);
    action = existing
      ? `<div class="status-box">You applied on ${fmtDate(existing.createdAt)}<br><span class="status s-${existing.status.toLowerCase()}">${existing.status}</span></div>
         <a class="btn ghost block" href="#/applications">Track my applications</a>`
      : j.status !== 'approved' || isExpired(j)
        ? `<div class="status-box">${isExpired(j) ? 'The application deadline has passed.' : 'This post is not open for applications.'}</div>`
        : `<div class="match-big">${m}% match with your profile</div>
           <label>Cover letter (optional)</label>
           <textarea id="cover" rows="5" placeholder="Why are you a good fit?"></textarea>
           <p class="small muted">Your CV <b>${esc(u.profile.resume || 'not uploaded')}</b> will be shared with the employer.</p>
           <button class="btn block" onclick="applyJob('${j.id}')">Submit Application</button>`;
  } else if (u.id === j.employerId) {
    action = `<a class="btn block" href="#/applicants/${j.id}">View applicants (${db.applications.filter((a) => a.jobId === j.id).length})</a>
              <a class="btn ghost block" href="#/edit/${j.id}">Edit post</a>`;
  } else if (u.role === 'admin' && j.status === 'pending') {
    action = `<button class="btn block" onclick="setJobStatus('${j.id}','approved')">Approve post</button>
              <button class="btn danger block" onclick="setJobStatus('${j.id}','rejected')">Reject post</button>`;
  }
  return `<section class="page"><div class="container detail">
    <div class="card">
      <a href="${canBrowse() ? '#/browse' : '#/dashboard'}" class="muted small">${canBrowse() ? '← Back to listings' : '← Back to dashboard'}</a>
      <div class="job-top big"><div class="logo" style="background:${logoColor(emp.id)}">${esc(emp.name[0])}</div>
        <div><h1>${esc(j.title)}</h1><p class="muted"><a href="#/company/${emp.id}">${esc(emp.name)}</a> ${emp.verified ? '<span class="vbadge">✔ Verified</span>' : '<span class="pill warn">Unverified</span>'}
        ${rating ? `· <span class="stars">★ ${rating.avg}</span> (${rating.count} review${rating.count > 1 ? 's' : ''})` : ''}</p></div></div>
      ${j.status !== 'approved' ? `<p class="pill warn">Status: ${j.status}</p>` : isExpired(j) ? '<p class="pill warn">Deadline passed</p>' : ''}
      <div class="facts">
        <div><small>Type</small><b>${esc(j.type)}</b></div><div><small>Category</small><b>${esc(j.category)}</b></div>
        <div><small>Location</small><b>${esc(j.location)}</b></div><div><small>Stipend / Salary</small><b>${esc(j.stipend)}</b></div>
        <div><small>Duration</small><b>${esc(j.duration)}</b></div><div><small>Deadline</small><b>${esc(j.deadline)}</b></div>
      </div>
      <h3>About the role</h3><p>${esc(j.description)}</p>
      <h3>Required skills</h3><div class="tags">${j.skills.map((s) => `<span>${esc(s)}</span>`).join('')}</div>
      <h3>About ${esc(emp.name)}</h3><p>${esc(emp.profile.about || '')}</p>
      <div class="safety">⚠ Internify employers will never ask you for an application fee. <a href="javascript:void(0)" onclick="reportJob('${j.id}')">Report this post</a></div>
    </div>
    <aside class="card apply-box">${action}</aside>
  </div></section>`;
}

function applyJob(jobId) {
  const u = requireRole('student'); if (!u) return;
  if (!requireVerifiedEmail(u)) return;
  if (!u.profile.resume) { toast('Please upload your CV in your profile first.', 'warn'); go('#/profile'); return; }
  const j = jobById(jobId);
  if (!j || j.status !== 'approved' || isExpired(j)) { toast('This post is no longer open.', 'warn'); render(); return; }
  if (db.applications.some((a) => a.jobId === jobId && a.studentId === u.id)) { toast('You have already applied.', 'warn'); render(); return; }
  db.applications.push({ id: uid('a'), jobId, studentId: u.id, cover: $('#cover').value.trim(), status: 'Applied', createdAt: Date.now() });
  notify(j.employerId, `New application from ${u.name} for "${j.title}".`, `#/applicants/${j.id}`);
  save();
  toast('Application submitted successfully!');
  render();
}

function pageLogin() {
  return `<section class="page auth"><div class="card auth-card">
    <h1>Welcome back</h1><p class="muted">Log in to continue to Internify</p>
    <form onsubmit="doLogin(event)">
      <label>Email</label><input id="l-email" type="email" required placeholder="you@example.com">
      <label>Password</label><input id="l-pass" type="password" required placeholder="••••••">
      <button class="btn block">Log in</button>
    </form>
    <p class="small"><a href="#/forgot">Forgot password?</a></p>
    <p class="small">No account? <a href="#/signup">Sign up</a></p>
  </div></section>`;
}

function loginAs(user) {
  if (user.suspended) { toast('This account is suspended. Contact support.', 'err'); return; }
  localStorage.setItem(SESSION_KEY, user.id);
  toast(`Welcome, ${user.name}!`);
  go('#/dashboard');
}
function doLogin(e) {
  e.preventDefault();
  const email = $('#l-email').value.trim().toLowerCase();
  const user = db.users.find((u) => u.email.toLowerCase() === email && u.password === $('#l-pass').value);
  if (!user) { toast('Invalid email or password.', 'err'); return; }
  loginAs(user);
}
function logout() { localStorage.removeItem(SESSION_KEY); toast('Logged out.'); go('#/'); }

function pageSignup(params) {
  const role = params.get('role') === 'employer' ? 'employer' : 'student';
  return `<section class="page auth"><div class="card auth-card">
    <h1>Create your account</h1>
    <div class="role-toggle">
      <button type="button" class="${role === 'student' ? 'active' : ''}" onclick="go('#/signup?role=student')">🎓 I'm a Student</button>
      <button type="button" class="${role === 'employer' ? 'active' : ''}" onclick="go('#/signup?role=employer')">🏢 I'm an Employer</button>
    </div>
    <form onsubmit="doSignup(event,'${role}')">
      <label>${role === 'employer' ? 'Company name' : 'Full name'}</label><input id="s-name" required>
      <label>${role === 'employer' ? 'Official email' : 'Email'}</label><input id="s-email" type="email" required>
      ${role === 'student'
        ? `<label>University</label><input id="s-extra" required placeholder="e.g. Green University of Bangladesh">`
        : `<label>Company website / Facebook page <span class="muted small">(optional)</span></label><input id="s-extra" placeholder="https://">`}
      <label>Mobile number <span class="muted small">(optional, for SMS alerts)</span></label><input id="s-phone" type="tel" placeholder="+8801XXXXXXXXX">
      <label>Password</label><input id="s-pass" type="password" minlength="6" required placeholder="At least 6 characters">
      <label class="check"><input type="checkbox" required> I agree to the Terms of Use and Privacy Policy</label>
      <button class="btn block">Create account</button>
    </form>
    <p class="small">Already have an account? <a href="#/login">Log in</a></p>
  </div></section>`;
}

function doSignup(e, role) {
  e.preventDefault();
  const email = $('#s-email').value.trim().toLowerCase();
  if (db.users.some((u) => u.email.toLowerCase() === email)) { toast('An account with this email already exists.', 'err'); return; }
  const name = $('#s-name').value.trim();
  const extra = $('#s-extra').value.trim();
  const phone = $('#s-phone').value.trim();
  if (phone && !/^\+?[0-9\s-]{7,15}$/.test(phone)) { toast('Please enter a valid mobile number.', 'err'); return; }
  const user = {
    id: uid('u'), role, name, email, password: $('#s-pass').value,
    verified: role === 'student', suspended: false,
    emailVerified: false, verifyToken: uid('v') + uid('v'), phone, prefs: { email: true, sms: !!phone },
    profile: role === 'student'
      ? { university: extra, department: '', year: '', location: 'Dhaka', skills: [], categories: [], bio: '', resume: '' }
      : { website: extra, location: 'Dhaka', about: '' }
  };
  db.users.push(user);
  if (role === 'employer') {
    db.users.filter((u) => u.role === 'admin').forEach((a) => notify(a.id, `New employer "${name}" is waiting for verification.`, '#/admin'));
  }
  sendVerificationEmail(user);
  save();
  localStorage.setItem(SESSION_KEY, user.id);
  toast('Account created! Verify your email using the link in the demo inbox.');
  go(role === 'student' ? '#/profile' : '#/dashboard');
}

function sendVerificationEmail(user) {
  user.verifyToken = user.verifyToken || uid('v') + uid('v');
  sendMessage('email', user.email, 'Verify your Internify email',
    `Hi ${user.name}, please confirm your email address to start using Internify.`, `#/verify/${user.verifyToken}`);
}
function resendVerification() {
  const u = me(); if (!u) return;
  sendVerificationEmail(u); save();
  toast('Verification email sent. Open the demo inbox.');
  go('#/outbox');
}
function pageVerify(token) {
  const u = db.users.find((x) => x.verifyToken && x.verifyToken === token);
  if (!u) return `<section class="page auth"><div class="card auth-card"><h1>Link not valid</h1><p class="muted">This verification link is invalid or was already used.</p><a class="btn block" href="#/login">Go to login</a></div></section>`;
  u.emailVerified = true; u.verifyToken = '';
  notify(u.id, 'Your email address has been verified.', '#/dashboard');
  save();
  return `<section class="page auth"><div class="card auth-card"><h1>Email verified ✔</h1><p class="muted">Thanks, ${esc(u.name)}. Your email address is confirmed.</p>
    <a class="btn block" href="${me() ? '#/dashboard' : '#/login'}">${me() ? 'Go to dashboard' : 'Log in'}</a></div></section>`;
}

function pageForgot() {
  return `<section class="page auth"><div class="card auth-card">
    <h1>Reset your password</h1><p class="muted">Enter your account email and we will send you a reset link.</p>
    <form onsubmit="doForgot(event)"><label>Email</label><input id="fp-email" type="email" required placeholder="you@example.com">
      <button class="btn block">Send reset link</button></form>
    <p class="small"><a href="#/login">← Back to login</a></p></div></section>`;
}
function doForgot(e) {
  e.preventDefault();
  const email = $('#fp-email').value.trim().toLowerCase();
  const u = db.users.find((x) => x.email.toLowerCase() === email);
  if (u) {
    u.resetToken = uid('r') + uid('r'); u.resetExp = Date.now() + 30 * 60 * 1000;
    sendMessage('email', u.email, 'Reset your Internify password', 'Use this link within 30 minutes to choose a new password.', `#/reset/${u.resetToken}`);
    save();
  }
  // Same answer whether or not the email exists, so accounts cannot be probed.
  toast('If that email is registered, a reset link has been sent. Check the demo inbox.');
  go('#/outbox');
}
function pageReset(token) {
  const u = db.users.find((x) => x.resetToken && x.resetToken === token && x.resetExp > Date.now());
  if (!u) return `<section class="page auth"><div class="card auth-card"><h1>Link expired</h1><p class="muted">This reset link is invalid or has expired.</p><a class="btn block" href="#/forgot">Request a new link</a></div></section>`;
  return `<section class="page auth"><div class="card auth-card"><h1>Choose a new password</h1>
    <form onsubmit="doReset(event,'${token}')">
      <label>New password</label><input id="rp-pass" type="password" minlength="6" required>
      <label>Confirm password</label><input id="rp-pass2" type="password" minlength="6" required>
      <button class="btn block">Update password</button></form></div></section>`;
}
function doReset(e, token) {
  e.preventDefault();
  const u = db.users.find((x) => x.resetToken === token && x.resetExp > Date.now());
  if (!u) { toast('This link has expired.', 'err'); go('#/forgot'); return; }
  if ($('#rp-pass').value !== $('#rp-pass2').value) { toast('Passwords do not match.', 'err'); return; }
  u.password = $('#rp-pass').value; u.resetToken = ''; u.resetExp = 0;
  save();
  toast('Password updated. Please log in.');
  go('#/login');
}

// Demo inbox: shows every simulated email/SMS the notification service "sent".
function pageOutbox() {
  const u = me();
  const list = db.outbox.slice().sort((a, b) => b.createdAt - a.createdAt);
  const mine = u ? list.filter((m) => m.to === u.email || (u.phone && m.to === u.phone)) : [];
  const rows = (u ? mine : list);
  return `<section class="page"><div class="container narrow">
    <h1>Demo inbox</h1>
    <p class="muted">Internify's real email/SMS gateway is not connected in this prototype, so every message the system would send appears here.
      ${u ? 'Showing messages sent to you.' : 'Log in to see only your own messages.'}</p>
    ${rows.map((m) => `<div class="card msg"><div class="msg-head"><span class="pill ${m.channel === 'sms' ? 'p-pending' : 'p-approved'}">${m.channel === 'sms' ? '💬 SMS' : '✉ Email'}</span>
        <small class="muted">to ${esc(m.to)} · ${fmtDate(m.createdAt)}</small></div>
      ${m.subject ? `<h3>${esc(m.subject)}</h3>` : ''}<p>${esc(m.text)}</p>
      ${m.link ? `<a class="btn ghost sm" href="${esc(m.link)}">Open link</a>` : ''}</div>`).join('') || '<div class="empty">No messages yet.</div>'}
  </div></section>`;
}

function chipPicker(id, options, selected) {
  return `<div class="chips" id="${id}">${options.map((o) => `<button type="button" class="chip ${selected.includes(o) ? 'active' : ''}" onclick="this.classList.toggle('active')">${esc(o)}</button>`).join('')}</div>`;
}
const pickedChips = (id) => [...document.querySelectorAll(`#${id} .chip.active`)].map((b) => b.textContent);

function reviewsList(userId) {
  const list = db.reviews.filter((r) => r.toId === userId).sort((a, b) => b.createdAt - a.createdAt);
  if (!list.length) return '<p class="muted small">No reviews yet.</p>';
  return list.map((r) => `<div class="review"><div><span class="stars">${stars(r.stars)}</span> <b>${esc(userById(r.fromId)?.name || 'User')}</b>
    <small class="muted"> · ${fmtDate(r.createdAt)}</small></div>${r.comment ? `<p>${esc(r.comment)}</p>` : ''}</div>`).join('');
}
function prefsFields(u) {
  return `<h3 class="sect">Notification settings</h3>
    <label class="check"><input type="checkbox" id="p-pe" ${u.prefs.email ? 'checked' : ''}> Email me about matches, applications and status updates</label>
    <label class="check"><input type="checkbox" id="p-ps" ${u.prefs.sms ? 'checked' : ''}> Also send SMS alerts</label>
    <label>Mobile number</label><input id="p-phone" type="tel" value="${esc(u.phone)}" placeholder="+8801XXXXXXXXX">`;
}

function pageProfile() {
  const u = requireRole(); if (!u) return '';
  const p = u.profile;
  const rating = avgRating(u.id);
  if (u.role === 'student') {
    return `<section class="page"><div class="container narrow"><div class="card">
      <h1>My Profile</h1><p class="muted">A complete profile gives you better recommendations. ${rating ? `· <span class="stars">★ ${rating.avg}</span> from employers` : ''}</p>
      <form onsubmit="saveProfile(event)">
        <div class="row2"><div><label>Full name</label><input id="p-name" value="${esc(u.name)}" required></div>
          <div><label>Email</label><input value="${esc(u.email)}" disabled></div></div>
        <div class="row2"><div><label>University</label><input id="p-uni" value="${esc(p.university)}"></div>
          <div><label>Department</label><input id="p-dept" value="${esc(p.department)}"></div></div>
        <div class="row2"><div><label>Year</label><input id="p-year" value="${esc(p.year)}" placeholder="e.g. 3rd Year"></div>
          <div><label>Preferred location</label><select id="p-loc">${LOCATIONS.map((l) => `<option ${p.location === l ? 'selected' : ''}>${l}</option>`).join('')}</select></div></div>
        <label>Skills</label>${chipPicker('p-skills', SKILLS, p.skills)}
        <label>Interested categories</label>${chipPicker('p-cats', CATEGORIES, p.categories)}
        <label>Short bio</label><textarea id="p-bio" rows="3">${esc(p.bio)}</textarea>
        <label>Resume / CV (PDF, max 5 MB)</label>
        <div class="upload"><input id="p-cv" type="file" accept="application/pdf"><span>Current: <b>${esc(p.resume || 'none')}</b>
          ${p.resume ? `<a href="javascript:void(0)" onclick="viewCv('${u.id}')">view</a>` : ''}</span></div>
        ${prefsFields(u)}
        <button class="btn">Save profile</button>
      </form>
      <h2>Reviews from employers</h2>${reviewsList(u.id)}</div></div></section>`;
  }
  return `<section class="page"><div class="container narrow"><div class="card">
    <h1>${u.role === 'employer' ? 'Company Profile' : 'My Account'}</h1>
    ${u.role === 'employer' ? `<p>${u.verified ? '<span class="vbadge">✔ Verified employer</span>' : '<span class="pill warn">Verification pending</span>'} ${rating ? `· <span class="stars">★ ${rating.avg}</span> from students` : ''}</p>` : ''}
    <form onsubmit="saveProfile(event)">
      <label>${u.role === 'employer' ? 'Company name' : 'Name'}</label><input id="p-name" value="${esc(u.name)}" required>
      <label>Email</label><input value="${esc(u.email)}" disabled>
      ${u.role === 'employer' ? `
      <label>Website</label><input id="p-web" value="${esc(p.website)}">
      <label>Location</label><select id="p-loc">${LOCATIONS.map((l) => `<option ${p.location === l ? 'selected' : ''}>${l}</option>`).join('')}</select>
      <label>About the company</label><textarea id="p-about" rows="4">${esc(p.about)}</textarea>` : ''}
      ${prefsFields(u)}
      <button class="btn">Save</button>
    </form>
    ${u.role === 'employer' ? `<p><a href="#/company/${u.id}">View public company page →</a></p><h2>Reviews from students</h2>${reviewsList(u.id)}` : ''}</div></div></section>`;
}

async function saveProfile(e) {
  e.preventDefault();
  const u = me();
  const phone = $('#p-phone').value.trim();
  if (phone && !/^\+?[0-9\s-]{7,15}$/.test(phone)) { toast('Please enter a valid mobile number.', 'err'); return; }
  if ($('#p-ps').checked && !phone) { toast('Add a mobile number to receive SMS alerts.', 'warn'); return; }
  u.name = $('#p-name').value.trim();
  u.phone = phone;
  u.prefs = { email: $('#p-pe').checked, sms: $('#p-ps').checked };
  if (u.role === 'student') {
    Object.assign(u.profile, {
      university: $('#p-uni').value.trim(), department: $('#p-dept').value.trim(), year: $('#p-year').value.trim(),
      location: $('#p-loc').value, skills: pickedChips('p-skills'), categories: pickedChips('p-cats'), bio: $('#p-bio').value.trim()
    });
    const file = $('#p-cv').files[0];
    if (file) {
      if (file.type !== 'application/pdf' && !/\.pdf$/i.test(file.name)) { toast('CV must be a PDF file.', 'err'); return; }
      if (file.size > 5 * 1024 * 1024) { toast('CV must be smaller than 5 MB.', 'err'); return; }
      try { await putFile('cv:' + u.id, file); } catch (err) { toast('Could not store the CV file.', 'err'); return; }
      u.profile.resume = file.name;
    }
  } else if (u.role === 'employer') {
    Object.assign(u.profile, { website: $('#p-web').value.trim(), location: $('#p-loc').value, about: $('#p-about').value.trim() });
  }
  save();
  toast('Profile saved.');
  render();
}

async function viewCv(studentId) {
  const s = userById(studentId);
  let blob = null;
  try { blob = await getFile('cv:' + studentId); } catch (e) { /* no file */ }
  if (!blob) { toast(`${s.profile.resume || 'No CV'} is sample data. Upload a PDF in the profile to preview it.`, 'warn'); return; }
  const url = URL.createObjectURL(blob);
  window.open(url, '_blank');
  setTimeout(() => URL.revokeObjectURL(url), 60000);
}

function statBox(n, label) { return `<div class="card stat"><b>${n}</b><span>${label}</span></div>`; }

const verifyBanner = (u) => u.emailVerified ? '' :
  `<div class="banner warn">Please verify your email to apply or post. <a href="#/outbox">Open demo inbox</a> · <a href="javascript:void(0)" onclick="resendVerification()">Resend email</a></div>`;

function pageDashboard() {
  const u = requireRole(); if (!u) return '';
  if (u.role === 'student') {
    const apps = db.applications.filter((a) => a.studentId === u.id);
    const recs = liveJobs().map((j) => ({ j, m: matchScore(u, j) }))
      .filter((x) => x.m >= MATCH_THRESHOLD && !apps.some((a) => a.jobId === x.j.id))
      .sort((a, b) => b.m - a.m);
    const complete = [u.profile.university, u.profile.department, u.profile.skills.length, u.profile.categories.length, u.profile.resume, u.profile.bio].filter(Boolean).length;
    return `<section class="page"><div class="container">
      <h1>Hi, ${esc(u.name.split(' ')[0])} 👋</h1>
      ${verifyBanner(u)}
      <div class="grid4">${statBox(recs.length, 'Recommended for you')}${statBox(apps.length, 'Applications sent')}
        ${statBox(apps.filter((a) => a.status === 'Shortlisted').length, 'Shortlisted')}${statBox(apps.filter((a) => a.status === 'Accepted').length, 'Accepted')}</div>
      ${complete < 6 ? `<div class="banner">Your profile is ${Math.round(complete / 6 * 100)}% complete. <a href="#/profile">Complete it</a> to get better matches.</div>` : ''}
      <h2>Recommended for you</h2>
      <p class="muted small">Based on your skills (${u.profile.skills.map(esc).join(', ') || 'none yet'}), interests and preferred location.</p>
      <div class="grid3">${recs.length ? recs.map((x) => jobCard(x.j)).join('') : '<div class="empty">Add skills to your profile to see recommendations.</div>'}</div>
    </div></section>`;
  }
  if (u.role === 'employer') {
    const jobs = db.jobs.filter((j) => j.employerId === u.id).sort((a, b) => b.createdAt - a.createdAt);
    const apps = db.applications.filter((a) => jobs.some((j) => j.id === a.jobId));
    return `<section class="page"><div class="container">
      <div class="head-row"><h1>${esc(u.name)} — Dashboard</h1><a class="btn" href="#/post">+ Post a Job</a></div>
      ${verifyBanner(u)}
      ${u.verified ? '' : '<div class="banner warn">Your company is awaiting admin verification. Your posts will go live once verified and approved.</div>'}
      <div class="grid4">${statBox(jobs.filter((j) => j.status === 'approved').length, 'Live posts')}${statBox(jobs.filter((j) => j.status === 'pending').length, 'Pending approval')}
        ${statBox(apps.length, 'Total applications')}${statBox(apps.filter((a) => a.status === 'Applied').length, 'New (unreviewed)')}</div>
      <h2>My posts</h2>
      <div class="card table-wrap"><table><thead><tr><th>Title</th><th>Type</th><th>Status</th><th>Applicants</th><th>Deadline</th><th></th></tr></thead><tbody>
      ${jobs.map((j) => `<tr><td><a href="#/job/${j.id}">${esc(j.title)}</a></td><td>${esc(j.type)}</td><td><span class="pill p-${j.status}">${j.status}</span></td>
        <td>${db.applications.filter((a) => a.jobId === j.id).length}</td><td>${esc(j.deadline)}${isExpired(j) ? ' <span class="pill warn">expired</span>' : ''}</td>
        <td class="actions"><a class="btn sm" href="#/applicants/${j.id}">Applicants</a><a class="btn ghost sm" href="#/edit/${j.id}">Edit</a>${j.status === 'approved' ? `<button class="btn ghost sm" onclick="setJobStatus('${j.id}','closed')">Close</button>` : ''}${j.status === 'closed' ? `<button class="btn ghost sm" onclick="setJobStatus('${j.id}','approved')">Reopen</button>` : ''}</td></tr>`).join('') || '<tr><td colspan="6" class="muted">No posts yet.</td></tr>'}
      </tbody></table></div>
    </div></section>`;
  }
  go('#/admin');
  return '';
}

const optionList = (list, val) => list.map((t) => `<option ${t === val ? 'selected' : ''}>${esc(t)}</option>`).join('');

// One form for both "new post" (no jobId) and "edit post".
function pagePost(jobId) {
  const u = requireRole('employer'); if (!u) return '';
  const j = jobId ? jobById(jobId) : null;
  if (jobId && (!j || j.employerId !== u.id)) return `<section class="page"><div class="container"><div class="empty">Not found.</div></div></section>`;
  const v = j || { title: '', type: JOB_TYPES[0], category: CATEGORIES[0], location: LOCATIONS[0], stipend: '', duration: '', deadline: '', skills: [], description: '' };
  return `<section class="page"><div class="container narrow"><div class="card">
    <h1>${j ? 'Edit post' : 'Post an Internship / Job'}</h1>
    <p class="muted">${j ? 'Saving changes sends the post back to our admin team for re-approval.' : 'Posts are reviewed by our admin team before going live.'}</p>
    <form onsubmit="submitPost(event,'${j ? j.id : ''}')">
      <label>Title</label><input id="j-title" required value="${esc(v.title)}" placeholder="e.g. Web Development Intern">
      <div class="row3"><div><label>Type</label><select id="j-type">${optionList(JOB_TYPES, v.type)}</select></div>
        <div><label>Category</label><select id="j-cat">${optionList(CATEGORIES, v.category)}</select></div>
        <div><label>Location</label><select id="j-loc">${optionList(LOCATIONS, v.location)}</select></div></div>
      <div class="row3"><div><label>Stipend / Salary</label><input id="j-stipend" required value="${esc(v.stipend)}" placeholder="৳8,000/mo or Unpaid"></div>
        <div><label>Duration</label><input id="j-dur" required value="${esc(v.duration)}" placeholder="3 months"></div>
        <div><label>Application deadline</label><input id="j-dead" type="date" required value="${esc(v.deadline)}" min="${todayStr()}"></div></div>
      <label>Required skills</label>${chipPicker('j-skills', SKILLS, v.skills)}
      <label>Description</label><textarea id="j-desc" rows="5" required placeholder="Responsibilities, requirements, what the intern will learn…">${esc(v.description)}</textarea>
      <button class="btn">${j ? 'Save & resubmit for review' : 'Submit for review'}</button>
    </form></div></div></section>`;
}

function submitPost(e, jobId) {
  e.preventDefault();
  const u = me();
  if (!requireVerifiedEmail(u)) return;
  const skills = pickedChips('j-skills');
  if (!skills.length) { toast('Please select at least one required skill.', 'warn'); return; }
  if ($('#j-dead').value < todayStr()) { toast('Deadline must be today or later.', 'warn'); return; }
  const fields = {
    title: $('#j-title').value.trim(), type: $('#j-type').value, category: $('#j-cat').value,
    location: $('#j-loc').value, stipend: $('#j-stipend').value.trim(), duration: $('#j-dur').value.trim(),
    deadline: $('#j-dead').value, skills, description: $('#j-desc').value.trim()
  };
  let job = jobId ? jobById(jobId) : null;
  if (job && job.employerId !== u.id) return;
  if (job) Object.assign(job, fields, { status: 'pending' });
  else { job = { id: uid('j'), employerId: u.id, ...fields, status: 'pending', createdAt: Date.now() }; db.jobs.push(job); }
  db.users.filter((a) => a.role === 'admin').forEach((a) => notify(a.id, `${jobId ? 'Updated post' : 'New post'} "${job.title}" by ${u.name} needs approval.`, '#/admin'));
  save();
  toast(jobId ? 'Changes saved. The post is back in review.' : 'Post submitted! It will go live after admin approval.');
  go('#/dashboard');
}

function setJobStatus(jobId, status) {
  const u = me();
  const j = jobById(jobId);
  if (!u || !j || !(u.role === 'admin' || u.id === j.employerId)) return;
  if (u.role === 'employer' && !['closed', 'approved'].includes(status)) return; // employers may only close/reopen
  if (u.role === 'employer' && status === 'approved' && (j.status !== 'closed' || isExpired(j))) { toast('Edit the post (new deadline) to reopen it.', 'warn'); return; }
  if (u.role === 'admin' && status === 'approved' && !userById(j.employerId).verified) { toast('Verify this employer before approving their posts.', 'warn'); return; }
  j.status = status;
  if (status === 'rejected') db.reports.filter((r) => r.jobId === j.id && r.status === 'open').forEach((r) => { r.status = 'actioned'; });
  if (status === 'approved') {
    notify(j.employerId, `Your post "${j.title}" is now live.`, `#/job/${j.id}`);
    // Notify students whose profile matches the new post.
    db.users.filter((s) => s.role === 'student' && !s.suspended).forEach((s) => {
      const m = matchScore(s, j);
      if (m >= MATCH_THRESHOLD) notify(s.id, `New match: "${j.title}" at ${userById(j.employerId).name} (${m}% match).`, `#/job/${j.id}`);
    });
  } else if (status === 'rejected') {
    notify(j.employerId, `Your post "${j.title}" was not approved. Please review our posting guidelines.`, '#/dashboard');
  }
  save();
  toast(`Post ${status}.`);
  render();
}

function pageApplicants(jobId) {
  const u = requireRole('employer', 'admin'); if (!u) return '';
  const j = jobById(jobId);
  if (!j || (u.role === 'employer' && j.employerId !== u.id)) return `<section class="page"><div class="container"><div class="empty">Not found.</div></div></section>`;
  const apps = db.applications.filter((a) => a.jobId === j.id).sort((a, b) => b.createdAt - a.createdAt);
  return `<section class="page"><div class="container">
    <a href="#/dashboard" class="muted small">← Dashboard</a>
    <h1>Applicants — ${esc(j.title)}</h1>
    <p class="muted">${apps.length} application${apps.length === 1 ? '' : 's'}</p>
    ${apps.map((a) => {
      const s = userById(a.studentId);
      const m = matchScore(s, j);
      const reviewed = db.reviews.some((r) => r.applicationId === a.id && r.fromId === u.id);
      const sr = avgRating(s.id);
      return `<div class="card applicant">
        <div class="app-head"><div class="logo" style="background:${logoColor(s.id)}">${esc(s.name[0])}</div>
          <div><h3>${esc(s.name)} ${sr ? `<span class="stars small">★ ${sr.avg}</span>` : ''}</h3><p class="muted small">${esc(s.profile.university)} · ${esc(s.profile.department)} ${esc(s.profile.year)}</p></div>
          <span class="match ${m >= 70 ? 'hi' : m >= MATCH_THRESHOLD ? 'mid' : 'lo'}">${m}% match</span>
          <span class="status s-${a.status.toLowerCase()}">${a.status}</span></div>
        <div class="tags">${s.profile.skills.map((k) => `<span class="${j.skills.includes(k) ? 'hit' : ''}">${esc(k)}</span>`).join('')}</div>
        ${a.cover ? `<p class="cover">“${esc(a.cover)}”</p>` : ''}
        <div class="actions">
          <button class="btn ghost sm" onclick="viewCv('${s.id}')">📄 View CV</button>
          ${a.status === 'Applied' ? `<button class="btn ghost sm" onclick="setAppStatus('${a.id}','Shortlisted')">Shortlist</button>` : ''}
          ${['Applied', 'Shortlisted'].includes(a.status) ? `<button class="btn sm" onclick="setAppStatus('${a.id}','Accepted')">Accept</button>
            <button class="btn danger sm" onclick="setAppStatus('${a.id}','Rejected')">Reject</button>` : ''}
          ${a.status === 'Accepted' && u.role === 'employer' && !reviewed ? `<button class="btn ghost sm" onclick="openReview('${a.id}','${s.id}')">⭐ Rate student</button>` : ''}
          ${reviewed ? '<span class="muted small">✔ You rated this student</span>' : ''}
        </div></div>`;
    }).join('') || '<div class="empty">No applications yet.</div>'}
  </div></section>`;
}

function setAppStatus(appId, status) {
  const a = db.applications.find((x) => x.id === appId);
  const j = a && jobById(a.jobId);
  if (!j || j.employerId !== me()?.id) return;
  a.status = status;
  notify(a.studentId, `Your application for "${j.title}" was ${status.toLowerCase()}.`, '#/applications');
  save();
  toast(`Application ${status.toLowerCase()}. The student has been notified.`);
  render();
}

function pageApplications() {
  const u = requireRole('student'); if (!u) return '';
  const apps = db.applications.filter((a) => a.studentId === u.id).sort((a, b) => b.createdAt - a.createdAt);
  const steps = ['Applied', 'Shortlisted', 'Accepted'];
  return `<section class="page"><div class="container">
    <h1>My Applications</h1>
    ${apps.map((a) => {
      const j = jobById(a.jobId); const emp = userById(j.employerId);
      const idx = a.status === 'Rejected' ? -1 : steps.indexOf(a.status);
      const reviewed = db.reviews.some((r) => r.applicationId === a.id && r.fromId === u.id);
      return `<div class="card applicant">
        <div class="app-head"><div class="logo" style="background:${logoColor(emp.id)}">${esc(emp.name[0])}</div>
          <div><h3><a href="#/job/${j.id}">${esc(j.title)}</a></h3><p class="muted small">${esc(emp.name)} · Applied ${fmtDate(a.createdAt)}</p></div>
          <span class="status s-${a.status.toLowerCase()}">${a.status}</span></div>
        ${a.status === 'Rejected'
          ? '<p class="muted small">Unfortunately the employer did not move forward this time. Keep applying!</p>'
          : `<div class="tracker">${steps.map((s, i) => `<div class="${i <= idx ? 'done' : ''}"><span>${i + 1}</span>${s}</div>`).join('')}</div>`}
        <div class="actions">
          ${['Applied', 'Shortlisted'].includes(a.status) ? `<button class="btn ghost sm" onclick="withdrawApp('${a.id}')">Withdraw</button>` : ''}
          ${a.status === 'Accepted' && !reviewed ? `<button class="btn sm" onclick="openReview('${a.id}','${emp.id}')">⭐ Rate employer</button>` : ''}
          ${reviewed ? '<span class="muted small">✔ You rated this employer</span>' : ''}
        </div></div>`;
    }).join('') || '<div class="empty">You have not applied yet. <a href="#/browse">Browse opportunities</a></div>'}
  </div></section>`;
}

function withdrawApp(appId) {
  if (!confirm('Withdraw this application?')) return;
  const a = db.applications.find((x) => x.id === appId);
  if (!a || a.studentId !== me()?.id) return;
  const j = jobById(a.jobId);
  db.applications = db.applications.filter((x) => x.id !== appId);
  notify(j.employerId, `${me().name} withdrew their application for "${j.title}".`, `#/applicants/${j.id}`);
  save(); toast('Application withdrawn.'); render();
}

function openReview(appId, toId) {
  const target = userById(toId);
  const m = document.createElement('div');
  m.className = 'modal';
  m.innerHTML = `<div class="card modal-card"><h2>Rate ${esc(target.name)}</h2>
    <div class="star-pick" id="star-pick">${[1, 2, 3, 4, 5].map((n) => `<button type="button" data-n="${n}">★</button>`).join('')}</div>
    <textarea id="rv-comment" rows="3" placeholder="Share your experience (optional)"></textarea>
    <div class="actions"><button class="btn ghost" id="rv-cancel">Cancel</button><button class="btn" id="rv-save">Submit rating</button></div></div>`;
  document.body.appendChild(m);
  let chosen = 0;
  m.querySelectorAll('#star-pick button').forEach((b) => b.onclick = () => {
    chosen = +b.dataset.n;
    m.querySelectorAll('#star-pick button').forEach((x) => x.classList.toggle('on', +x.dataset.n <= chosen));
  });
  m.querySelector('#rv-cancel').onclick = () => m.remove();
  m.querySelector('#rv-save').onclick = () => {
    if (!chosen) { toast('Please choose 1–5 stars.', 'warn'); return; }
    const u = me();
    db.reviews.push({ id: uid('r'), fromId: u.id, toId, applicationId: appId, stars: chosen, comment: m.querySelector('#rv-comment').value.trim(), createdAt: Date.now() });
    notify(toId, `${u.name} rated you ${chosen}★.`, '#/profile');
    save(); m.remove(); toast('Thanks for your rating!'); render();
  };
}

function pageNotifications() {
  const u = requireRole(); if (!u) return '';
  const list = db.notifications.filter((n) => n.userId === u.id).sort((a, b) => b.createdAt - a.createdAt);
  const html = `<section class="page"><div class="container narrow">
    <h1>Notifications</h1>
    ${list.map((n) => `<a class="card notif ${n.read ? '' : 'unread'}" href="${n.link}"><span>${esc(n.text)}</span><small class="muted">${fmtDate(n.createdAt)}</small></a>`).join('') || '<div class="empty">No notifications yet.</div>'}
  </div></section>`;
  list.forEach((n) => { n.read = true; });
  save();
  return html;
}

function reportJob(jobId) {
  const u = me();
  if (!u) { toast('Please log in to report a post.', 'warn'); go('#/login'); return; }
  if (db.reports.some((r) => r.jobId === jobId && r.reporterId === u.id && r.status === 'open')) { toast('You already reported this post.', 'warn'); return; }
  const m = document.createElement('div');
  m.className = 'modal';
  m.innerHTML = `<div class="card modal-card"><h2>Report this post</h2>
    <label>Reason</label><select id="rp-reason"><option>Asks for money / application fee</option><option>Fake or misleading company</option><option>Inappropriate content</option><option>Spam / duplicate</option><option>Other</option></select>
    <label>Details (optional)</label><textarea id="rp-note" rows="3"></textarea>
    <div class="actions"><button class="btn ghost" id="rp-cancel">Cancel</button><button class="btn danger" id="rp-send">Send report</button></div></div>`;
  document.body.appendChild(m);
  m.querySelector('#rp-cancel').onclick = () => m.remove();
  m.querySelector('#rp-send').onclick = () => {
    db.reports.unshift({ id: uid('rp'), jobId, reporterId: u.id, reason: m.querySelector('#rp-reason').value, note: m.querySelector('#rp-note').value.trim(), status: 'open', createdAt: Date.now() });
    db.users.filter((a) => a.role === 'admin').forEach((a) => notify(a.id, `A post was reported: "${jobById(jobId).title}".`, '#/admin'));
    save(); m.remove(); toast('Thanks. Our admin team will review this post.');
  };
}
function resolveReport(id, action) {
  const r = db.reports.find((x) => x.id === id);
  if (!r) return;
  if (action === 'remove') { setJobStatus(r.jobId, 'rejected'); return; }
  r.status = 'dismissed'; save(); toast('Report dismissed.'); render();
}

function pageCompany(id) {
  const emp = userById(id);
  if (!emp || emp.role !== 'employer') return `<section class="page"><div class="container"><div class="empty">Company not found.</div></div></section>`;
  const rating = avgRating(emp.id);
  const jobs = liveJobs().filter((j) => j.employerId === emp.id);
  return `<section class="page"><div class="container">
    <div class="card"><div class="job-top big"><div class="logo" style="background:${logoColor(emp.id)}">${esc(emp.name[0])}</div>
      <div><h1>${esc(emp.name)}</h1><p class="muted">${emp.verified ? '<span class="vbadge">✔ Verified employer</span>' : '<span class="pill warn">Unverified</span>'}
        · 📍 ${esc(emp.profile.location)} ${emp.profile.website ? `· ${esc(emp.profile.website)}` : ''}
        ${rating ? `· <span class="stars">★ ${rating.avg}</span> (${rating.count})` : ''}</p></div></div>
      <p>${esc(emp.profile.about || '')}</p></div>
    <h2>Open positions (${jobs.length})</h2>
    <div class="grid3">${jobs.map(jobCard).join('') || '<div class="empty">No open positions right now.</div>'}</div>
    <h2>Student reviews</h2><div class="card">${reviewsList(emp.id)}</div>
  </div></section>`;
}

const bars = (rows) => {
  const max = Math.max(1, ...rows.map((r) => r[1]));
  return `<div class="bars">${rows.map(([label, n]) => `<div class="bar-row"><span>${esc(label)}</span><div class="bar"><i style="width:${(n / max) * 100}%"></i></div><b>${n}</b></div>`).join('')}</div>`;
};

function pageAdmin() {
  const u = requireRole('admin'); if (!u) return '';
  const pendingEmp = db.users.filter((x) => x.role === 'employer' && !x.verified);
  const pendingJobs = db.jobs.filter((j) => j.status === 'pending');
  const openReports = db.reports.filter((r) => r.status === 'open');
  return `<section class="page"><div class="container">
    <h1>Admin Panel</h1>
    <div class="grid4">${statBox(db.users.filter((x) => x.role === 'student').length, 'Students')}${statBox(db.users.filter((x) => x.role === 'employer').length, 'Employers')}
      ${statBox(liveJobs().length, 'Live posts')}${statBox(db.applications.length, 'Applications')}</div>

    <h2>Platform analytics</h2>
    <div class="grid3 analytics">
      <div class="card"><h3>Applications by status</h3>${bars(['Applied', 'Shortlisted', 'Accepted', 'Rejected'].map((st) => [st, db.applications.filter((a) => a.status === st).length]))}</div>
      <div class="card"><h3>Live posts by category</h3>${bars(CATEGORIES.map((c) => [c, liveJobs().filter((j) => j.category === c).length]))}</div>
      <div class="card"><h3>Users &amp; activity</h3>${bars([['Students', db.users.filter((x) => x.role === 'student').length], ['Employers', db.users.filter((x) => x.role === 'employer').length], ['Reviews', db.reviews.length], ['Messages sent', db.outbox.length]])}</div>
    </div>

    <h2>Reported posts <span class="pill warn">${openReports.length}</span></h2>
    <div class="card table-wrap"><table><thead><tr><th>Post</th><th>Reason</th><th>Reported by</th><th></th></tr></thead><tbody>
    ${openReports.map((r) => `<tr><td><a href="#/job/${r.jobId}">${esc(jobById(r.jobId)?.title || 'Deleted post')}</a></td><td>${esc(r.reason)}${r.note ? `<br><small class="muted">${esc(r.note)}</small>` : ''}</td><td>${esc(userById(r.reporterId)?.name || '')}</td>
      <td class="actions"><button class="btn danger sm" onclick="resolveReport('${r.id}','remove')">Remove post</button><button class="btn ghost sm" onclick="resolveReport('${r.id}','dismiss')">Dismiss</button></td></tr>`).join('') || '<tr><td colspan="4" class="muted">No open reports.</td></tr>'}
    </tbody></table></div>

    <h2>Employer verification <span class="pill warn">${pendingEmp.length}</span></h2>
    <div class="card table-wrap"><table><thead><tr><th>Company</th><th>Email</th><th>Website</th><th></th></tr></thead><tbody>
    ${pendingEmp.map((e) => `<tr><td>${esc(e.name)}</td><td>${esc(e.email)}</td><td>${esc(e.profile.website) || '<span class="muted">Not provided</span>'}</td>
      <td class="actions"><button class="btn sm" onclick="verifyEmployer('${e.id}')">Verify</button></td></tr>`).join('') || '<tr><td colspan="4" class="muted">No pending employers.</td></tr>'}
    </tbody></table></div>

    <h2>Posts awaiting approval <span class="pill warn">${pendingJobs.length}</span></h2>
    <div class="card table-wrap"><table><thead><tr><th>Title</th><th>Employer</th><th>Category</th><th></th></tr></thead><tbody>
    ${pendingJobs.map((j) => `<tr><td><a href="#/job/${j.id}">${esc(j.title)}</a></td><td>${esc(userById(j.employerId).name)} ${userById(j.employerId).verified ? '✔' : '<span class="pill warn">unverified</span>'}</td><td>${esc(j.category)}</td>
      <td class="actions"><button class="btn sm" onclick="setJobStatus('${j.id}','approved')">Approve</button><button class="btn danger sm" onclick="setJobStatus('${j.id}','rejected')">Reject</button></td></tr>`).join('') || '<tr><td colspan="4" class="muted">No pending posts.</td></tr>'}
    </tbody></table></div>

    <h2>All posts</h2>
    <div class="card table-wrap"><table><thead><tr><th>Title</th><th>Employer</th><th>Status</th><th>Deadline</th><th></th></tr></thead><tbody>
    ${db.jobs.slice().sort((a, b) => b.createdAt - a.createdAt).map((j) => `<tr><td><a href="#/job/${j.id}">${esc(j.title)}</a></td><td>${esc(userById(j.employerId).name)}</td><td><span class="pill p-${j.status}">${j.status}</span></td><td>${esc(j.deadline)}</td>
      <td class="actions">${j.status === 'approved' ? `<button class="btn danger sm" onclick="setJobStatus('${j.id}','rejected')">Take down</button>` : ''}</td></tr>`).join('')}
    </tbody></table></div>

    <h2>All users</h2>
    <div class="card table-wrap"><table><thead><tr><th>Name</th><th>Email</th><th>Role</th><th>Status</th><th></th></tr></thead><tbody>
    ${db.users.filter((x) => x.role !== 'admin').map((x) => `<tr><td>${esc(x.name)}</td><td>${esc(x.email)}</td><td>${x.role}</td>
      <td>${x.suspended ? '<span class="pill p-rejected">suspended</span>' : x.verified ? '<span class="pill p-approved">active</span>' : '<span class="pill warn">unverified</span>'}</td>
      <td class="actions"><button class="btn ghost sm" onclick="toggleSuspend('${x.id}')">${x.suspended ? 'Reactivate' : 'Suspend'}</button></td></tr>`).join('')}
    </tbody></table></div>
  </div></section>`;
}

function verifyEmployer(id) {
  const e = userById(id);
  e.verified = true;
  notify(e.id, 'Your company has been verified. Your posts can now go live.', '#/dashboard');
  save(); toast(`${e.name} verified.`); render();
}
function toggleSuspend(id) {
  const x = userById(id);
  x.suspended = !x.suspended;
  save(); toast(`${x.name} ${x.suspended ? 'suspended' : 'reactivated'}.`); render();
}

// ---------- router ----------
function render() {
  const [path, query] = (location.hash.slice(1) || '/').split('?');
  const params = new URLSearchParams(query || '');
  const parts = path.split('/').filter(Boolean);
  let html;
  switch (parts[0]) {
    case undefined: html = pageHome(); break;
    case 'browse':
      if (!canBrowse()) { go('#/dashboard'); return; }
      html = pageBrowse(params); break;
    case 'job': html = pageJob(parts[1]); break;
    case 'login': html = pageLogin(); break;
    case 'signup': html = pageSignup(params); break;
    case 'profile': html = pageProfile(); break;
    case 'dashboard': html = pageDashboard(); break;
    case 'post': html = pagePost(); break;
    case 'edit': html = pagePost(parts[1]); break;
    case 'company': html = pageCompany(parts[1]); break;
    case 'forgot': html = pageForgot(); break;
    case 'reset': html = pageReset(parts[1]); break;
    case 'verify': html = pageVerify(parts[1]); break;
    case 'outbox': html = pageOutbox(); break;
    case 'applicants': html = pageApplicants(parts[1]); break;
    case 'applications': html = pageApplications(); break;
    case 'notifications': html = pageNotifications(); break;
    case 'admin': html = pageAdmin(); break;
    default: html = '<section class="page"><div class="container"><div class="empty">Page not found. <a href="#/">Go home</a></div></div></section>';
  }
  if (html === '') return; // a redirect already happened
  $('#app').innerHTML = navbar() + `<main>${html}</main>` + footer();
  if (parts[0] === 'browse') applyFilters();
  window.scrollTo(0, 0);
}

window.addEventListener('hashchange', render);
window.addEventListener('DOMContentLoaded', render);
