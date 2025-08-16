import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ISPRApp());

// ---------- THEME ----------
const kISPRGreen = Color(0xFF155E2D);
const kISPRDark = Color(0xFF0F3F22);
const kISPRYellow = Color(0xFFF2C94C);
final kCardBorder = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(14),
  side: const BorderSide(color: kISPRYellow, width: 1.2),
);

ThemeData buildTheme() {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: kISPRGreen, brightness: Brightness.light),
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: kISPRGreen,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xFFF6F9F7),
      indicatorColor: kISPRYellow,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: kISPRDark)),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontWeight: FontWeight.w700, color: kISPRDark),
      ),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: const Color(0xFF17371F),
      displayColor: const Color(0xFF17371F),
    ),
  );
}

class ISPRApp extends StatelessWidget {
  const ISPRApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "ISPR Internship",
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const LandingPage(),
    );
  }
}

// ---------- MODELS & STORAGE ----------
class Candidate {
  final String id; // CNIC
  final String name;
  final String email;
  final String phone;
  final String cnic;
  final String university;
  final String degree;
  final double cgpa;
  final int semester;
  final bool approved; // selected
  final String? username; // given on approval
  final String? password;
  final bool hadPreviousSelection; // block re-registration

  Candidate({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.cnic,
    required this.university,
    required this.degree,
    required this.cgpa,
    required this.semester,
    this.approved = false,
    this.username,
    this.password,
    this.hadPreviousSelection = false,
  });

  Candidate copyWith({
    bool? approved,
    String? username,
    String? password,
    bool? hadPreviousSelection,
  }) =>
      Candidate(
        id: id,
        name: name,
        email: email,
        phone: phone,
        cnic: cnic,
        university: university,
        degree: degree,
        cgpa: cgpa,
        semester: semester,
        approved: approved ?? this.approved,
        username: username ?? this.username,
        password: password ?? this.password,
        hadPreviousSelection: hadPreviousSelection ?? this.hadPreviousSelection,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'cnic': cnic,
    'university': university,
    'degree': degree,
    'cgpa': cgpa,
    'semester': semester,
    'approved': approved,
    'username': username,
    'password': password,
    'hadPreviousSelection': hadPreviousSelection,
  };

  static Candidate fromJson(Map<String, dynamic> j) => Candidate(
    id: j['id'],
    name: j['name'],
    email: j['email'],
    phone: j['phone'],
    cnic: j['cnic'],
    university: j['university'],
    degree: j['degree'],
    cgpa: (j['cgpa'] as num).toDouble(),
    semester: j['semester'],
    approved: j['approved'] ?? false,
    username: j['username'],
    password: j['password'],
    hadPreviousSelection: j['hadPreviousSelection'] ?? false,
  );
}

class AttendanceEntry {
  final String date; // yyyy-mm-dd
  final bool present;
  AttendanceEntry(this.date, this.present);
  Map<String, dynamic> toJson() => {'date': date, 'present': present};
  static AttendanceEntry fromJson(Map<String, dynamic> j) =>
      AttendanceEntry(j['date'], j['present']);
}

class AttendanceRequest {
  final String username;
  final String date; // yyyy-mm-dd
  AttendanceRequest(this.username, this.date);
  Map<String, dynamic> toJson() => {'username': username, 'date': date};
  static AttendanceRequest fromJson(Map<String, dynamic> j) =>
      AttendanceRequest(j['username'], j['date']);
}

class LocalDB {
  static const _kCandidates = 'candidates';
  static const _kCurrentUser = 'current_user';
  static const _kAttendancePrefix = 'attendance_';
  static const _kAttendanceReqs = 'attendance_requests';
  static const _kAssignmentsPrefix = 'assignments_'; // student submissions
  static const _kAssignmentTasks = 'assignment_tasks'; // admin tasks (titles/links)
  static const _kSessions = 'sessions';
  static const _kVisits = 'visits';

  final SharedPreferences sp;
  LocalDB(this.sp);

  // ----- Candidates -----
  List<Candidate> getCandidates() {
    final raw = sp.getStringList(_kCandidates) ?? [];
    return raw.map((e) => Candidate.fromJson(jsonDecode(e))).toList();
  }

  Future<void> saveCandidates(List<Candidate> list) async {
    final raw = list.map((e) => jsonEncode(e.toJson())).toList();
    await sp.setStringList(_kCandidates, raw);
  }

  Future<void> addCandidate(Candidate c) async {
    final list = getCandidates();
    list.add(c);
    await saveCandidates(list);
  }

  Candidate? findByEmailOrCnic(String email, String cnic) {
    for (final c in getCandidates()) {
      if (c.email == email || c.cnic == cnic) return c;
    }
    return null;
  }

  // ----- Current user -----
  Future<void> setCurrentUser(String? username) async {
    if (username == null) {
      await sp.remove(_kCurrentUser);
      return;
    }
    await sp.setString(_kCurrentUser, username);
  }

  String? get currentUser => sp.getString(_kCurrentUser);

  // ----- Attendance (approved) -----
  List<AttendanceEntry> getAttendance(String username) {
    final raw = sp.getStringList('$_kAttendancePrefix$username') ?? [];
    return raw.map((e) => AttendanceEntry.fromJson(jsonDecode(e))).toList();
  }

  Future<void> saveAttendance(String username, List<AttendanceEntry> items) async {
    final raw = items.map((e) => jsonEncode(e.toJson())).toList();
    await sp.setStringList('$_kAttendancePrefix$username', raw);
  }

  // ----- Attendance Requests (pending) -----
  List<AttendanceRequest> getAttendanceRequests() {
    final raw = sp.getStringList(_kAttendanceReqs) ?? [];
    return raw.map((e) => AttendanceRequest.fromJson(jsonDecode(e))).toList();
  }

  Future<void> addAttendanceRequest(String username, String date) async {
    final reqs = getAttendanceRequests();
    // avoid duplicates
    if (!reqs.any((r) => r.username == username && r.date == date)) {
      reqs.add(AttendanceRequest(username, date));
      await sp.setStringList(_kAttendanceReqs, reqs.map((e) => jsonEncode(e.toJson())).toList());
    }
  }

  Future<void> removeAttendanceRequest(String username, String date) async {
    final reqs = getAttendanceRequests()
      ..removeWhere((r) => r.username == username && r.date == date);
    await sp.setStringList(_kAttendanceReqs, reqs.map((e) => jsonEncode(e.toJson())).toList());
  }

  // ----- Assignment Tasks (admin) -----
  List<String> getAssignmentTasks() => sp.getStringList(_kAssignmentTasks) ?? [];
  Future<void> addAssignmentTask(String task) async {
    final list = getAssignmentTasks()..add(task);
    await sp.setStringList(_kAssignmentTasks, list);
  }

  // ----- Student Assignment Submissions -----
  List<String> getSubmittedAssignments(String username) =>
      sp.getStringList('$_kAssignmentsPrefix$username') ?? [];

  Future<void> submitAssignment(String username, String urlOrNote) async {
    final list = getSubmittedAssignments(username);
    list.add(urlOrNote);
    await sp.setStringList('$_kAssignmentsPrefix$username', list);
  }

  // ----- Program schedule -----
  List<String> getSessions() => sp.getStringList(_kSessions) ?? [];
  List<String> getVisits() => sp.getStringList(_kVisits) ?? [];
  Future<void> addSession(String s) async {
    final list = getSessions()..add(s);
    await sp.setStringList(_kSessions, list);
  }

  Future<void> addVisit(String v) async {
    final list = getVisits()..add(v);
    await sp.setStringList(_kVisits, list);
  }
}

// ---------- LANDING ----------
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});
  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  SharedPreferences? _sp;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((v) => setState(() => _sp = v));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ISPR Internship Hub"),
        actions: [
          TextButton.icon(
            onPressed: () => _openLogin(context),
            icon: const Icon(Icons.login, color: Colors.white, size: 16),
            label: const Text("Login", style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => _openRegistration(context),
            icon: const Icon(Icons.app_registration, color: Colors.white, size: 16),
            label: const Text("Register", style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _sp == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: EdgeInsets.zero,
        children: [
          // Hero
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [kISPRGreen, kISPRDark],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 36),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Center(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Join ISPR's",
                        style: TextStyle(
                            color: Colors.white.withOpacity(.95),
                            fontWeight: FontWeight.w700,
                            fontSize: 36)),
                    const SizedBox(height: 6),
                    const Text("Elite Internship",
                        style: TextStyle(
                            color: kISPRYellow,
                            fontWeight: FontWeight.w900,
                            fontSize: 38)),
                    const SizedBox(height: 6),
                    const Text("Program",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 36)),
                    const SizedBox(height: 14),
                    Text(
                      "Embark on a prestigious journey with ISPR.\n"
                          "Build your career in strategic communications, media relations, and national interests.",
                      style: TextStyle(color: Colors.white.withOpacity(.9), height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.white, foregroundColor: kISPRGreen),
                          onPressed: () => _openRegistration(context),
                          icon: const Icon(Icons.arrow_right_alt),
                          label: const Text("Apply Now"),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: kISPRYellow, width: 1.5),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ContactPagePublic()),
                          ),
                          child: const Text("Contact"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Highlights
          Container(
            color: kISPRGreen.withOpacity(.06),
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Center(
                child: Column(
                  children: const [
                    _HighlightCard(
                      icon: Icons.groups_2,
                      title: "500+ Alumni",
                      subtitle: "Successful graduates in ",
                    ),
                    SizedBox(height: 14),
                    _HighlightCard(
                      icon: Icons.emoji_events,
                      title: "Excellence Award",
                      subtitle: "Top-rated and Largest internship program in Pakistan",
                    ),
                    SizedBox(height: 14),
                    _HighlightCard(
                      icon: Icons.trending_up,
                      title: "95% Success Rate",
                      subtitle: "Job placement after internship completion",
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Why choose
          const SizedBox(height: 14),
          const _SectionHeader(title: "Why Choose ISPR Internship?"),
          const _WhyGrid(),

          // Eligibility
          const SizedBox(height: 24),
          const _SectionHeader(title: "Eligibility Requirements"),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Card(
                shape: kCardBorder,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: kISPRGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.centerLeft,
                        child: const Text("Application Requirements",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 12),
                      const _ReqRow("Pakistani citizen with valid CNIC"),
                      const _ReqRow("Enrolled in relevant degree program"),
                      const _ReqRow("Minimum CGPA of 3.0 or equivalent"),
                      const _ReqRow("Strong communication skills in Urdu and English"),
                      const _ReqRow("Previous media/communication experience preferred"),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _openRegistration(context),
                              style: FilledButton.styleFrom(backgroundColor: kISPRGreen),
                              child: const Text("Apply"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: () => _openLogin(context),
                            child: const Text("Already Applied? Login"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Footer
          const SizedBox(height: 28),
          Container(
            color: kISPRGreen,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: _FooterCol(
                      title: "ISPR Internship Hub",
                      lines: [
                        "Empowering the next generation of defense communication professionals in Pakistan."
                      ],
                    )),
                Expanded(
                    child: _FooterCol(
                      title: "Quick Links",
                      lines: ["Internship Programs", "About ISPR", "Contact Us"],
                    )),
                Expanded(
                    child: _FooterCol(
                      title: "Contact Information",
                      lines: [
                        "Inter Services Public Relations",
                        "Rawalpindi, Pakistan",
                        "Email: internships@ispr.gov.pk"
                      ],
                    )),
              ],
            ),
          ),
          Container(
            color: kISPRDark,
            padding: const EdgeInsets.all(10),
            alignment: Alignment.center,
            child: const Text("© 2025 ISPR. All rights reserved.", style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
      floatingActionButton: _sp == null
          ? null
          : FloatingActionButton.extended(
        backgroundColor: kISPRYellow,
        foregroundColor: kISPRGreen,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLogin())),
        icon: const Icon(Icons.admin_panel_settings),
        label: const Text("Admin"),
      ),
    );
  }

  void _openRegistration(BuildContext context) {
    if (_sp == null) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => RegistrationForm(sp: _sp!)));
  }

  void _openLogin(BuildContext context) {
    if (_sp == null) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => LoginPage(sp: _sp!)));
  }
}

class _HighlightCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _HighlightCard({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Card(
      shape: kCardBorder,
      elevation: 0,
      child: ListTile(
        leading: CircleAvatar(backgroundColor: kISPRGreen.withOpacity(.1), child: Icon(icon, color: kISPRGreen)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kISPRGreen)),
          const SizedBox(height: 6),
          Text("Experience premier defense communication training", style: TextStyle(color: Colors.black.withOpacity(.6))),
        ],
      ),
    );
  }
}

class _WhyGrid extends StatelessWidget {
  const _WhyGrid();
  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.groups, "Elite Network", "Connect with Pakistan's defense communication professionals"),
      (Icons.event_note, "Structured Program", "12-week comprehensive internship with mentorship"),
      (Icons.description, "Real Projects", "Work on actual ISPR campaigns and strategic communications"),
      (Icons.track_changes, "Career Growth", "Direct pathway to defense sector career opportunities"),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: items
            .map((e) => SizedBox(
          width: 500,
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14), side: BorderSide(color: kISPRGreen.withOpacity(.2))),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: kISPRGreen.withOpacity(.1), child: Icon(e.$1, color: kISPRGreen)),
              title: Text(e.$2, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(e.$3),
            ),
          ),
        ))
            .toList(),
      ),
    );
  }
}

class _ReqRow extends StatelessWidget {
  final String text;
  const _ReqRow(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Row(children: [
        const Icon(Icons.check_circle, color: kISPRGreen),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ]),
    );
  }
}

class _FooterCol extends StatelessWidget {
  final String title;
  final List<String> lines;
  const _FooterCol({required this.title, required this.lines});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: kISPRYellow, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ...lines.map((e) => Text(e, style: const TextStyle(color: Colors.white))),
      ]),
    );
  }
}

// ---------- REGISTRATION ----------
class RegistrationForm extends StatefulWidget {
  final SharedPreferences sp;
  const RegistrationForm({super.key, required this.sp});
  @override
  State<RegistrationForm> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends State<RegistrationForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _cnic = TextEditingController();
  final _university = TextEditingController();
  final _degree = TextEditingController();
  final _cgpa = TextEditingController();
  final _semester = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);

    return Scaffold(
      appBar: AppBar(title: const Text("ISPR Registration")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          shape: kCardBorder,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Candidate Details", style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _f(_name, "Full Name", (v) => v!.isEmpty ? "Required" : null),
                  Row(children: [
                    Expanded(child: _f(_email, "Email", (v) => (v!.contains("@")) ? null : "Invalid email")),
                    const SizedBox(width: 10),
                    Expanded(child: _f(_phone, "Phone", (v) => v!.length >= 10 ? null : "Invalid phone")),
                  ]),
                  _f(_cnic, "CNIC (13 digits)", (v) => v!.length == 13 ? null : "Enter 13 digits"),
                  Row(children: [
                    Expanded(child: _f(_university, "University", (v) => v!.isEmpty ? "Required" : null)),
                    const SizedBox(width: 10),
                    Expanded(child: _f(_degree, "Degree", (v) => v!.isEmpty ? "Required" : null)),
                  ]),
                  Row(children: [
                    Expanded(
                        child: _f(_cgpa, "CGPA (e.g., 3.2)", (v) {
                          final d = double.tryParse(v ?? "");
                          return (d != null && d >= 0 && d <= 4.0) ? null : "0.0 - 4.0";
                        }, keyboard: TextInputType.number)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _f(_semester, "Semester", (v) {
                          final i = int.tryParse(v ?? "");
                          return (i != null && i > 0 && i <= 16) ? null : "1 - 16";
                        }, keyboard: TextInputType.number)),
                  ]),
                  const SizedBox(height: 8),
                  if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submitting
                          ? null
                          : () async {
                        if (!_form.currentState!.validate()) return;
                        setState(() {
                          _submitting = true;
                          _error = null;
                        });

                        // Repeat-registration check
                        final existing =
                        db.findByEmailOrCnic(_email.text.trim(), _cnic.text.trim());
                        if (existing != null && (existing.approved || existing.hadPreviousSelection)) {
                          setState(() {
                            _submitting = false;
                            _error =
                            "You were selected in a previous internship; re-registration is not allowed.";
                          });
                          return;
                        }

                        final cand = Candidate(
                          id: _cnic.text.trim(),
                          name: _name.text.trim(),
                          email: _email.text.trim(),
                          phone: _phone.text.trim(),
                          cnic: _cnic.text.trim(),
                          university: _university.text.trim(),
                          degree: _degree.text.trim(),
                          cgpa: double.parse(_cgpa.text.trim()),
                          semester: int.parse(_semester.text.trim()),
                          hadPreviousSelection: existing?.hadPreviousSelection ?? false,
                        );
                        await db.addCandidate(cand);

                        if (mounted) {
                          Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ApplicationReceived()));
                        }
                      },
                      style: FilledButton.styleFrom(backgroundColor: kISPRGreen),
                      child: _submitting
                          ? const SizedBox(
                          height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text("Submit Application"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _f(TextEditingController c, String label, String? Function(String?) v,
      {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        decoration: const InputDecoration(labelText: "", border: OutlineInputBorder()).copyWith(labelText: label),
        validator: v,
      ),
    );
  }
}

class ApplicationReceived extends StatelessWidget {
  const ApplicationReceived({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Application Received")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: kISPRGreen, size: 56),
              const SizedBox(height: 12),
              const Text("Thank you! Your application is submitted.",
                  textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 6),
              Text("You will be notified here once an admin approves your application.",
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.black.withOpacity(.7))),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                child: const Text("Go Home"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- LOGIN ----------
class LoginPage extends StatefulWidget {
  final SharedPreferences sp;
  const LoginPage({super.key, required this.sp});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final u = TextEditingController();
  final p = TextEditingController();
  String? err;

  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final candidates = db.getCandidates();
    final approved = {
      for (var c in candidates.where((c) => c.approved && c.username != null)) c.username!: c.password!
    };

    return Scaffold(
      appBar: AppBar(title: const Text("Candidate Login")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 0,
              shape: kCardBorder,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: u,
                      decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Username")),
                  const SizedBox(height: 10),
                  TextField(
                      controller: p,
                      obscureText: true,
                      decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Password")),
                  if (err != null) ...[
                    const SizedBox(height: 8),
                    Text(err!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kISPRGreen),
                    onPressed: () async {
                      if (approved[u.text.trim()] == p.text.trim()) {
                        await db.setCurrentUser(u.text.trim());
                        if (mounted) {
                          Navigator.pushReplacement(
                              context, MaterialPageRoute(builder: (_) => CandidateHome(sp: widget.sp)));
                        }
                      } else {
                        setState(() => err = "Invalid credentials or not approved yet.");
                      }
                    },
                    child: const Text("Login"),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- CANDIDATE DASHBOARD ----------
class CandidateHome extends StatefulWidget {
  final SharedPreferences sp;
  const CandidateHome({super.key, required this.sp});
  @override
  State<CandidateHome> createState() => _CandidateHomeState();
}

class _CandidateHomeState extends State<CandidateHome> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final username = db.currentUser ?? "";
    final pages = [
      AttendancePage(sp: widget.sp, username: username),
      SessionsPage(sp: widget.sp),
      VisitsPage(sp: widget.sp),
      AssignmentsPage(sp: widget.sp, username: username),
      ProgressPage(sp: widget.sp, username: username),
      ProfilePage(sp: widget.sp, username: username),
      const ContactPagePublic(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text("ISPR Internship")),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.how_to_reg), label: ""),
          NavigationDestination(icon: Icon(Icons.event_note), label: ""),
          NavigationDestination(icon: Icon(Icons.place), label: ""),
          NavigationDestination(icon: Icon(Icons.assignment), label: ""),
          NavigationDestination(icon: Icon(Icons.trending_up), label: ""),
          NavigationDestination(icon: Icon(Icons.person), label: ""),
          NavigationDestination(icon: Icon(Icons.support_agent), label: ""),
        ],
      ),
    );
  }
}

class AttendancePage extends StatefulWidget {
  final SharedPreferences sp;
  final String username;
  const AttendancePage({super.key, required this.sp, required this.username});
  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final today = DateTime.now();
    final key = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";
    final approved = db.getAttendance(widget.username);
    final hasApprovedToday = approved.any((e) => e.date == key && e.present);

    final pending = db.getAttendanceRequests();
    final isPendingToday =
    pending.any((r) => r.username == widget.username && r.date == key);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Card(
            shape: kCardBorder,
            child: ListTile(
              title: Text("Today's attendance ($key)"),
              subtitle: Text(
                hasApprovedToday
                    ? "Approved • Present"
                    : (isPendingToday ? "Pending admin approval" : "Not requested"),
              ),
              trailing: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kISPRGreen),
                onPressed: (hasApprovedToday || isPendingToday)
                    ? null
                    : () async {
                  await db.addAttendanceRequest(widget.username, key);
                  setState(() {});
                },
                child: Text(hasApprovedToday
                    ? "Marked"
                    : (isPendingToday ? "Pending" : "Request")),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: approved.reversed
                  .map(
                    (e) => Card(
                  child: ListTile(
                    leading:
                    const Icon(Icons.check_circle, color: Colors.green),
                    title: Text(e.date),
                    subtitle: const Text("Present (approved)"),
                  ),
                ),
              )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class SessionsPage extends StatefulWidget {
  final SharedPreferences sp;
  const SessionsPage({super.key, required this.sp});
  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final items = db.getSessions();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: items.isEmpty
          ? [const Center(child: Text("No sessions scheduled yet."))]
          : items.map((e) => Card(child: ListTile(leading: const Icon(Icons.event_note), title: Text(e)))).toList(),
    );
  }
}

class VisitsPage extends StatelessWidget {
  final SharedPreferences sp;
  const VisitsPage({super.key, required this.sp});
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(sp);
    final items = db.getVisits();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: items.isEmpty
          ? [const Center(child: Text("No visits scheduled yet."))]
          : items.map((e) => Card(child: ListTile(leading: const Icon(Icons.place), title: Text(e)))).toList(),
    );
  }
}

class AssignmentsPage extends StatefulWidget {
  final SharedPreferences sp;
  final String username;
  const AssignmentsPage({super.key, required this.sp, required this.username});
  @override
  State<AssignmentsPage> createState() => _AssignmentsPageState();
}

class _AssignmentsPageState extends State<AssignmentsPage> {
  final input = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final submitted = db.getSubmittedAssignments(widget.username);
    final tasks = db.getAssignmentTasks();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Tasks from Admin
          Card(
            shape: kCardBorder,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Assignment Tasks", style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (tasks.isEmpty)
                  const Text("No tasks posted yet.")
                else
                  ...tasks.map((t) => ListTile(leading: const Icon(Icons.task), title: Text(t))),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          // Student submission box
          Card(
            shape: kCardBorder,
            child: ListTile(
              title: const Text("Submit Assignment (paste URL or notes)"),
              subtitle: TextField(
                controller: input,
                decoration: const InputDecoration(hintText: "Drive link / GitHub / notes"),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.send, color: kISPRGreen),
                onPressed: () async {
                  if (input.text.trim().isEmpty) return;
                  await db.submitAssignment(widget.username, input.text.trim());
                  input.clear();
                  setState(() {});
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: submitted.reversed
                  .map((e) => Card(child: ListTile(leading: const Icon(Icons.assignment_turned_in), title: Text(e))))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ProgressPage extends StatelessWidget {
  final SharedPreferences sp;
  final String username;
  const ProgressPage({super.key, required this.sp, required this.username});
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(sp);
    final attendance = db.getAttendance(username).where((e) => e.present).length;
    final submissions = db.getSubmittedAssignments(username).length;
    return Center(
      child: Card(
        shape: kCardBorder,
        margin: const EdgeInsets.all(18),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("Progress Overview", style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _metric("Present Days", attendance.toString()),
            _metric("Assignments Submitted", submissions.toString()),
          ]),
        ),
      ),
    );
  }

  Widget _metric(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
      Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
    ]),
  );
}

class ProfilePage extends StatelessWidget {
  final SharedPreferences sp;
  final String username;
  const ProfilePage({super.key, required this.sp, required this.username});
  @override
  Widget build(BuildContext context) {
    final db = LocalDB(sp);
    final cand = db.getCandidates().firstWhere(
            (c) => c.username == username,
        orElse: () => Candidate(
          id: 'N/A',
          name: 'N/A',
          email: '',
          phone: '',
          cnic: '',
          university: '',
          degree: '',
          cgpa: 0,
          semester: 0,
        ));
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text("Welcome, ${cand.name}", style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 6),
        Text("Email: ${cand.email}"),
        Text("CNIC: ${cand.cnic}"),
        Text("University: ${cand.university}"),
        Text("Degree: ${cand.degree}, CGPA: ${cand.cgpa}"),
        const Spacer(),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () async {
            await db.setCurrentUser(null);
            if (context.mounted) {
              Navigator.popUntil(context, (r) => r.isFirst);
            }
          },
          child: const Text("Logout"),
        ),
      ]),
    );
  }
}

// ---------- CONTACT (public/student) ----------
class ContactPagePublic extends StatelessWidget {
  const ContactPagePublic({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Card(
          child: ListTile(
            leading: Icon(Icons.email),
            title: Text("internships@ispr.gov.pk"),
            subtitle: Text("Official internship contact"),
          ),
        ),
        SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.phone),
            title: Text("+92-51-111-XXX-XXX"),
            subtitle: Text("Working hours: 9:00–17:00 (Mon–Fri)"),
          ),
        ),
        SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.location_on),
            title: Text("ISPR HQ, Rawalpindi, Pakistan"),
            subtitle: Text("Postal code 46000"),
          ),
        ),
      ],
    );
  }
}

// ---------- ADMIN LOGIN ----------
class AdminLogin extends StatefulWidget {
  const AdminLogin({super.key});
  @override
  State<AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<AdminLogin> {
  final u = TextEditingController();
  final p = TextEditingController();
  String? err;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Admin Login")),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            shape: kCardBorder,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: u, decoration: const InputDecoration(labelText: "Username", border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(
                  controller: p,
                  decoration: const InputDecoration(labelText: "Password", border: OutlineInputBorder()),
                  obscureText: true,
                ),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(err!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kISPRGreen),
                  onPressed: () async {
                    if (u.text.trim() == 'admin' && p.text.trim() == 'admin123') {
                      final sp = await SharedPreferences.getInstance();
                      if (mounted) {
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminPanel(sp: sp)));
                      }
                    } else {
                      setState(() => err = "Invalid admin credentials.");
                    }
                  },
                  child: const Text("Login"),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- ADMIN PANEL ----------
class AdminPanel extends StatefulWidget {
  final SharedPreferences sp;
  const AdminPanel({super.key, required this.sp});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  final sessionCtl = TextEditingController();
  final visitCtl = TextEditingController();
  final taskCtl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final db = LocalDB(widget.sp);
    final candidates = db.getCandidates();
    final pending = candidates.where((c) => !c.approved).toList();
    final approved = candidates.where((c) => c.approved).toList();
    final attReqs = db.getAttendanceRequests();

    return Scaffold(
      appBar: AppBar(title: const Text("Admin Panel")),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Pending Applications
          const Text("Pending Applications", style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (pending.isEmpty)
            const Card(child: ListTile(title: Text("No pending applications.")))
          else
            ...pending.map((c) => Card(
              child: ListTile(
                title: Text("${c.name} • ${c.university}"),
                subtitle: Text("${c.email} • ${c.cnic}"),
                trailing: Wrap(spacing: 8, children: [
                  OutlinedButton(
                    onPressed: () async {
                      final uname = "ispr${c.cnic.substring(0, 5)}";
                      final pwd = "ISPR@${c.cnic.substring(c.cnic.length - 4)}";
                      final updated = c.copyWith(
                        approved: true,
                        username: uname,
                        password: pwd,
                        hadPreviousSelection: true,
                      );
                      final list = db.getCandidates().map((x) => x.id == c.id ? updated : x).toList();
                      await db.saveCandidates(list);
                      if (mounted) setState(() {});
                      if (context.mounted) {
                        showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text("Candidate Approved"),
                              content: Text("Credentials:\nUsername: $uname\nPassword: $pwd"),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))
                              ],
                            ));
                      }
                    },
                    child: const Text("Approve"),
                  ),
                  TextButton(
                    onPressed: () async {
                      final list = db.getCandidates().where((x) => x.id != c.id).toList();
                      await db.saveCandidates(list);
                      if (mounted) setState(() {});
                    },
                    child: const Text("Decline", style: TextStyle(color: Colors.red)),
                  ),
                ]),
              ),
            )),
          const SizedBox(height: 16),

          // Approved list
          const Text("Approved Candidates", style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (approved.isEmpty)
            const Card(child: ListTile(title: Text("None yet.")))
          else
            ...approved.map((c) => Card(child: ListTile(title: Text("${c.name} • ${c.username}"), subtitle: const Text("Selected")))),

          const SizedBox(height: 16),

          // Attendance approvals
          const Text("Attendance Approvals", style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (attReqs.isEmpty)
            const Card(child: ListTile(title: Text("No pending attendance requests.")))
          else
            ...attReqs.map((r) => Card(
              child: ListTile(
                leading: const Icon(Icons.how_to_reg),
                title: Text("${r.username}"),
                subtitle: Text("Date: ${r.date}"),
                trailing: Wrap(spacing: 8, children: [
                  FilledButton(
                    onPressed: () async {
                      // approve → add to attendance then remove request
                      final items = db.getAttendance(r.username);
                      if (!items.any((e) => e.date == r.date)) {
                        items.add(AttendanceEntry(r.date, true));
                        await db.saveAttendance(r.username, items);
                      }
                      await db.removeAttendanceRequest(r.username, r.date);
                      if (mounted) setState(() {});
                    },
                    child: const Text("Approve"),
                  ),
                  TextButton(
                    onPressed: () async {
                      // reject → just remove request
                      await db.removeAttendanceRequest(r.username, r.date);
                      if (mounted) setState(() {});
                    },
                    child: const Text("Reject", style: TextStyle(color: Colors.red)),
                  ),
                ]),
              ),
            )),

          const SizedBox(height: 16),

          // Program Management
          const Text("Program Management", style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            shape: kCardBorder,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: sessionCtl,
                          decoration: const InputDecoration(
                              labelText: "Add Session (e.g., 10 Aug — Media Ethics)",
                              border: OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  FilledButton(
                      onPressed: () async {
                        if (sessionCtl.text.trim().isEmpty) return;
                        await db.addSession(sessionCtl.text.trim());
                        sessionCtl.clear();
                        setState(() {});
                      },
                      child: const Text("Add"))
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: visitCtl,
                          decoration: const InputDecoration(
                              labelText: "Add Visit (e.g., 15 Aug — PTV Visit)",
                              border: OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  FilledButton(
                      onPressed: () async {
                        if (visitCtl.text.trim().isEmpty) return;
                        await db.addVisit(visitCtl.text.trim());
                        visitCtl.clear();
                        setState(() {});
                      },
                      child: const Text("Add"))
                ]),
              ]),
            ),
          ),

          const SizedBox(height: 16),

          // Assignment Tasks (admin)
          const Text("Assignment Tasks", style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            shape: kCardBorder,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: taskCtl,
                      decoration: const InputDecoration(
                        labelText: "New Task (title or link)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      if (taskCtl.text.trim().isEmpty) return;
                      await db.addAssignmentTask(taskCtl.text.trim());
                      taskCtl.clear();
                      setState(() {});
                    },
                    child: const Text("Post Task"),
                  ),
                ]),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: db.getAssignmentTasks().map((t) => ListTile(leading: const Icon(Icons.task), title: Text(t))).toList(),
                  ),
                )
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
