import 'package:material_ui/material_ui.dart';

import 'api.dart';

void main() => runApp(SoaasApp(api: ApiClient()));

const _brand = Color(0xFF1F4E79);

const Map<String, Color> statusColors = {
  'available': Color(0xFF2E7D32),
  'reserved': Color(0xFFB26A00),
  'approved': Color(0xFF1565C0),
};

String txt(dynamic value) => value == null ? '' : value.toString();

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class SoaasApp extends StatelessWidget {
  const SoaasApp({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SOAAS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _brand, useMaterial3: true),
      home: RootPage(api: api),
    );
  }
}

/// Switches between the login page and the dashboard.
class RootPage extends StatefulWidget {
  const RootPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  String? _loginMessage;

  void _signedIn() => setState(() => _loginMessage = null);

  void _signedOut(String message) {
    widget.api.clearSession();
    setState(() => _loginMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.api.signedIn) {
      return LoginPage(
          api: widget.api, onSignedIn: _signedIn, message: _loginMessage);
    }
    return DashboardPage(api: widget.api, onSignedOut: _signedOut);
  }
}

// ---------------------------------------------------------------------------
// Login
// ---------------------------------------------------------------------------
class LoginPage extends StatefulWidget {
  const LoginPage(
      {super.key, required this.api, required this.onSignedIn, this.message});

  final ApiClient api;
  final VoidCallback onSignedIn;
  final String? message;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _idCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _busy = false;
  String? _status;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _status = widget.message;
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final id = _idCtrl.text.trim();
    final pw = _pwCtrl.text;
    if (id.isEmpty || pw.isEmpty) {
      setState(() {
        _status = 'ID number and password are required';
        _error = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Signing in...';
      _error = false;
    });
    try {
      await widget.api.login(id, pw);
      _pwCtrl.clear();
      widget.onSignedIn();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = 'Login rejected: $e';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.event_available, size: 48, color: _brand),
                    const SizedBox(height: 8),
                    Text('Student Organization Activity Approval System',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 20),
                    TextField(
                      key: const Key('idField'),
                      controller: _idCtrl,
                      decoration: const InputDecoration(
                          labelText: 'ID number', border: OutlineInputBorder()),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('passwordField'),
                      controller: _pwCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Password', border: OutlineInputBorder()),
                      onSubmitted: (_) => _login(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('loginButton'),
                      onPressed: _busy ? null : _login,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Log in'),
                      ),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_status != null) ...[
                      const SizedBox(height: 12),
                      Text('Status: $_status',
                          key: const Key('loginStatus'),
                          style: TextStyle(
                              color: _error ? Colors.red.shade700 : null)),
                    ],
                    const SizedBox(height: 12),
                    Text('API: ${widget.api.baseUrl}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------
class DashboardPage extends StatefulWidget {
  const DashboardPage(
      {super.key, required this.api, required this.onSignedOut});

  final ApiClient api;
  final void Function(String message) onSignedOut;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _busy = false;
  String _status = 'Loading...';
  bool _error = false;
  String _filter = 'all';
  bool _mineOnly = false;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _activities = [];
  List<Map<String, dynamic>> _orgs = [];
  List<Map<String, dynamic>> _students = [];

  UserInfo get _user => widget.api.user!;
  bool get _isAdmin => _user.isAdmin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _setStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _error = error;
    });
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> data, String key) =>
      List<Map<String, dynamic>>.from(data[key] as List);

  Future<void> _load({bool quiet = false}) async {
    setState(() => _busy = true);
    try {
      final query = <String>[
        if (_filter != 'all') 'status=$_filter',
        if (_mineOnly) 'mine=1',
      ];
      final results = await Future.wait([
        widget.api.get('/summary'),
        widget.api
            .get('/activities${query.isEmpty ? '' : '?${query.join('&')}'}'),
        widget.api.get('/organizations'),
        if (_isAdmin) widget.api.get('/students'),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0];
        _activities = _list(results[1], 'activities');
        _orgs = _list(results[2], 'organizations');
        if (_isAdmin) _students = _list(results[3], 'students');
      });
      if (!quiet) _setStatus('Data loaded (authorized session)');
    } on ApiException catch (e) {
      if (e.status == 401) {
        widget.onSignedOut('Session expired. Please log in again.');
        return;
      }
      _setStatus('Could not load data: $e', error: true);
    } catch (e) {
      _setStatus('Could not reach the API: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Runs one API action, shows the result and refreshes the data.
  Future<bool> _run(
      String label, Future<Map<String, dynamic>> Function() action) async {
    setState(() => _busy = true);
    try {
      final res = await action();
      _setStatus(_describe(label, res));
      await _load(quiet: true);
      return true;
    } on ApiException catch (e) {
      if (e.status == 401) {
        widget.onSignedOut('Session expired. Please log in again.');
        return false;
      }
      _setStatus('$label failed: $e', error: true);
    } catch (e) {
      _setStatus('$label failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  String _describe(String label, Map<String, dynamic> res) {
    if (res.containsKey('event_type')) {
      return '$label: ${res['event_type']}; attempts ${res['attempts']}; '
          'result ${res['result']}; recovered ${res['recovered']}';
    }
    if (res.containsKey('released')) {
      return '$label: ${res['released']} expired reservation(s) released';
    }
    final a = res['activity'];
    if (a is Map<String, dynamic>) {
      final who = txt(a['assigned_student']);
      return '$label: #${a['activity_id']} ${a['title']} is now ${a['status']}'
          '${who.isEmpty ? '' : ' (assigned: $who, v${a['proposal_version']})'}';
    }
    return '$label: done';
  }

  Future<void> _logout() async {
    try {
      await widget.api.logout();
    } catch (_) {
      // Token is cleared locally even if the server is unreachable.
    }
    widget.onSignedOut('Logged out');
  }

  // ---- dialogs ------------------------------------------------------------
  Future<String?> _textDialog(String title, String label,
      {String initial = '', bool mustFill = false, int maxLength = 255}) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctrl,
            maxLength: maxLength,
            maxLines: 3,
            decoration: InputDecoration(labelText: label),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton(
            onPressed: () {
              if (mustFill && ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, ctrl.text.trim());
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _reserve(Map<String, dynamic> a) async {
    int? orgId = _user.orgId;
    final purposeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Reserve: ${a['title']}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Organization'),
                DropdownButton<int>(
                  isExpanded: true,
                  value: _orgs.any((o) => o['org_id'] == orgId) ? orgId : null,
                  hint: const Text('Select organization'),
                  items: [
                    for (final o in _orgs)
                      DropdownMenuItem<int>(
                        value: o['org_id'] as int,
                        child: Text('${o['acronym']} - ${o['org_name']}',
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setD(() => orgId = v),
                ),
                TextField(
                  key: const Key('purposeField'),
                  controller: purposeCtrl,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Purpose of the activity'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Close')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Reserve')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final purpose = purposeCtrl.text.trim();
    if (orgId == null || purpose.isEmpty) {
      _setStatus('Organization and purpose are required', error: true);
      return;
    }
    await _run(
        'Reserve',
        () => widget.api.post('/reserve', {
              'activity_id': a['activity_id'],
              'org_id': orgId,
              'purpose': purpose,
            }));
  }

  Future<void> _assign(Map<String, dynamic> a) async {
    int? studentId = a['assigned_student_id'] as int?;
    String status = 'reserved';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Assign student: ${a['title']}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Student'),
                DropdownButton<int>(
                  isExpanded: true,
                  value: _students.any((s) => s['user_id'] == studentId)
                      ? studentId
                      : null,
                  hint: const Text('Select student'),
                  items: [
                    for (final s in _students)
                      DropdownMenuItem<int>(
                        value: s['user_id'] as int,
                        child: Text('${s['full_name']} (${s['id_number']})',
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setD(() => studentId = v),
                ),
                const SizedBox(height: 8),
                const Text('Set status to'),
                DropdownButton<String>(
                  isExpanded: true,
                  value: status,
                  items: const [
                    DropdownMenuItem(
                        value: 'reserved',
                        child: Text('Reserved (needs approval)')),
                    DropdownMenuItem(value: 'approved', child: Text('Approved')),
                  ],
                  onChanged: (v) => setD(() => status = v ?? 'reserved'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Close')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Assign')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (studentId == null) {
      _setStatus('Select a student to assign', error: true);
      return;
    }
    await _run(
        'Assign',
        () => widget.api.post('/assign', {
              'activity_id': a['activity_id'],
              'student_id': studentId,
              'status': status,
            }));
  }

  Future<void> _setDeadline(Map<String, dynamic> a) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Approval deadline',
    );
    if (picked == null) return;
    await _run(
        'Set deadline',
        () => widget.api.post('/deadline',
            {'activity_id': a['activity_id'], 'approval_deadline': ymd(picked)}));
  }

  Future<void> _showEvents() async {
    try {
      final data = await widget.api.get('/events');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => EventsPage(events: _list(data, 'events'))));
    } catch (e) {
      _setStatus('Could not load events: $e', error: true);
    }
  }

  // ---- build ----------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _brand,
        foregroundColor: Colors.white,
        title: const Text('Activity Approval System',
            overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Event log',
            icon: const Icon(Icons.receipt_long),
            onPressed: _busy ? null : _showEvents,
          ),
          IconButton(
            key: const Key('refreshButton'),
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : () => _load(),
          ),
          IconButton(
            key: const Key('logoutButton'),
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(minHeight: 4))
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 8),
                    _summaryChips(),
                    const SizedBox(height: 8),
                    _filters(),
                    if (_isAdmin) ...[
                      const SizedBox(height: 8),
                      NewActivityForm(onSubmit: (body) => _run('Create activity',
                          () => widget.api.post('/activities', body))),
                    ],
                    const SizedBox(height: 8),
                    if (_activities.isEmpty && !_busy)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No activities found for this filter.',
                              key: Key('emptyState'),
                              textAlign: TextAlign.center),
                        ),
                      ),
                    for (final a in _activities) _activityCard(a),
                    const SizedBox(height: 12),
                    Text(
                      'Reminders are simulated and recorded in the event log; '
                      'no real email or SMS is sent.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Signed in as ${_user.fullName} (${_user.role})',
                key: const Key('signedInText'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Status: $_status',
                key: const Key('statusText'),
                style: TextStyle(
                    color: _error ? Colors.red.shade700 : Colors.green.shade800)),
          ],
        ),
      ),
    );
  }

  Widget _summaryChips() {
    Widget chip(String label, dynamic value, Color color) => Chip(
          avatar: CircleAvatar(
              backgroundColor: color,
              child: Text(txt(value ?? 0),
                  style: const TextStyle(color: Colors.white, fontSize: 11))),
          label: Text(label),
        );
    final mine = _summary['mine'];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        chip('Total', _summary['total'], Colors.blueGrey),
        chip('Available', _summary['available'], statusColors['available']!),
        chip('Reserved', _summary['reserved'], statusColors['reserved']!),
        chip('Approved', _summary['approved'], statusColors['approved']!),
        chip('Overdue', _summary['overdue'], Colors.deepOrange),
        chip('Manual review', _summary['manual_review'], Colors.red),
        if (mine is Map)
          chip('Mine', (mine['reserved'] ?? 0) + (mine['approved'] ?? 0),
              Colors.purple),
      ],
    );
  }

  Widget _filters() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final f in const ['all', 'available', 'reserved', 'approved'])
          ChoiceChip(
            label: Text(f[0].toUpperCase() + f.substring(1)),
            selected: _filter == f,
            onSelected: (_) {
              setState(() => _filter = f);
              _load(quiet: true);
            },
          ),
        if (!_isAdmin)
          FilterChip(
            label: const Text('My reservations'),
            selected: _mineOnly,
            onSelected: (v) {
              setState(() => _mineOnly = v);
              _load(quiet: true);
            },
          ),
        if (_isAdmin)
          OutlinedButton.icon(
            icon: const Icon(Icons.auto_mode),
            label: const Text('Release expired'),
            onPressed: _busy
                ? null
                : () => _run('Release expired',
                    () => widget.api.post('/automation/release-expired')),
          ),
      ],
    );
  }

  Widget _activityCard(Map<String, dynamic> a) {
    final status = txt(a['status']);
    final color = statusColors[status] ?? Colors.grey;
    final mine = a['assigned_student_id'] == _user.userId;
    final id = a['activity_id'];
    final details = <String>[
      '${a['venue']}  |  ${a['activity_date']}  ${a['start_time']}-${a['end_time']}',
      if (txt(a['assigned_student']).isNotEmpty)
        'Assigned student: ${a['assigned_student']}'
            '${txt(a['assigned_student_id_number']).isEmpty ? '' : ' (${a['assigned_student_id_number']})'}'
            '${txt(a['org_acronym']).isEmpty ? '' : ' - ${a['org_acronym']}'}',
      if (status != 'available') 'Proposal version: v${a['proposal_version']}',
      if (txt(a['approval_deadline']).isNotEmpty)
        'Approval deadline: ${a['approval_deadline']}',
      if (txt(a['approved_by']).isNotEmpty)
        'Approved by ${a['approved_by']} on ${a['approved_at']}',
      if (txt(a['purpose']).isNotEmpty) 'Purpose: ${a['purpose']}',
      if (txt(a['remarks']).isNotEmpty) 'Remarks: ${a['remarks']}',
    ];

    final actions = <Widget>[];
    void add(String label, VoidCallback onTap, {bool danger = false}) {
      actions.add(OutlinedButton(
        key: Key('${label.toLowerCase().replaceAll(' ', '_')}_$id'),
        style: danger
            ? OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700)
            : null,
        onPressed: _busy ? null : onTap,
        child: Text(label),
      ));
    }

    if (_isAdmin) {
      if (status == 'reserved') {
        add('Approve', () async {
          final remarks = await _textDialog('Approve #$id', 'Remarks (optional)');
          if (remarks == null) return;
          await _run('Approve', () => widget.api.post('/approve', {
                'activity_id': id,
                if (remarks.isNotEmpty) 'remarks': remarks,
              }));
        });
        add('Reject', () async {
          final remarks = await _textDialog('Reject #$id', 'Reason');
          if (remarks == null) return;
          await _run('Reject', () => widget.api.post('/reject', {
                'activity_id': id,
                if (remarks.isNotEmpty) 'remarks': remarks,
              }));
        }, danger: true);
        add('Set deadline', () => _setDeadline(a));
        actions.add(PopupMenuButton<String>(
          tooltip: 'Run simulated reminder',
          onSelected: (mode) => _run('Reminder ($mode)', () => widget.api
              .post('/automation/run', {'activity_id': id, 'mode': mode})),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'normal', child: Text('Normal reminder')),
            PopupMenuItem(value: 'transient', child: Text('Transient failure test')),
            PopupMenuItem(value: 'permanent', child: Text('Permanent failure test')),
          ],
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.notifications_active, size: 18),
              SizedBox(width: 4),
              Text('Run reminder'),
            ]),
          ),
        ));
      }
      if (status == 'approved') {
        add('Revoke', () => _run('Revoke',
            () => widget.api.post('/revoke', {'activity_id': id})), danger: true);
      }
      add('Assign student', () => _assign(a));
    } else {
      if (status == 'available') add('Reserve', () => _reserve(a));
      if (status == 'reserved' && mine) {
        add('Revise', () async {
          final purpose = await _textDialog('Revise proposal #$id', 'Updated purpose',
              initial: txt(a['purpose']), mustFill: true, maxLength: 500);
          if (purpose == null || purpose.isEmpty) return;
          await _run('Revise', () => widget.api
              .post('/revise', {'activity_id': id, 'purpose': purpose}));
        });
        add('Cancel reservation', () => _run('Cancel',
            () => widget.api.post('/cancel', {'activity_id': id})), danger: true);
      }
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('#$id  ${a['title']}',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(20)),
                  child: Text(status.toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final line in details)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(line),
              ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Admin: new activity slot
// ---------------------------------------------------------------------------
class NewActivityForm extends StatefulWidget {
  const NewActivityForm({super.key, required this.onSubmit});

  final Future<bool> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<NewActivityForm> createState() => _NewActivityFormState();
}

class _NewActivityFormState extends State<NewActivityForm> {
  final _title = TextEditingController();
  final _venue = TextEditingController();
  final _desc = TextEditingController();
  final _date = TextEditingController();
  final _start = TextEditingController(text: '08:00');
  final _end = TextEditingController(text: '12:00');
  String? _error;
  static final _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  @override
  void dispose() {
    for (final c in [_title, _venue, _desc, _date, _start, _end]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) _date.text = ymd(picked);
  }

  Future<void> _submit() async {
    final error = _title.text.trim().isEmpty || _venue.text.trim().isEmpty || _date.text.isEmpty
        ? 'Title, venue and date are required'
        : !_timePattern.hasMatch(_start.text.trim()) || !_timePattern.hasMatch(_end.text.trim())
            ? 'Times must use HH:MM (24-hour)'
            : _end.text.trim().compareTo(_start.text.trim()) <= 0
                ? 'End time must be later than start time'
                : null;
    setState(() => _error = error);
    if (error != null) return;
    final saved = await widget.onSubmit({
      'title': _title.text.trim(),
      'venue': _venue.text.trim(),
      if (_desc.text.trim().isNotEmpty) 'description': _desc.text.trim(),
      'activity_date': _date.text,
      'start_time': _start.text.trim(),
      'end_time': _end.text.trim(),
    });
    if (saved) {
      _title.clear();
      _desc.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label,
            {double width = 220, VoidCallback? onTap, int? maxLength}) =>
        SizedBox(
          width: width,
          child: TextField(
            controller: c,
            readOnly: onTap != null,
            onTap: onTap,
            maxLength: maxLength,
            decoration: InputDecoration(labelText: label, isDense: true, counterText: ''),
          ),
        );
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.add_circle_outline),
        title: const Text('New activity slot (starts as Available)'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              field(_title, 'Activity title', width: 300, maxLength: 150),
              field(_venue, 'Venue', maxLength: 120),
              field(_date, 'Date (tap to pick)', width: 160, onTap: _pickDate),
              field(_start, 'Start HH:MM', width: 110),
              field(_end, 'End HH:MM', width: 110),
              field(_desc, 'Description (optional)', width: 400, maxLength: 1000),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Colors.red.shade700)),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Add activity'),
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Event log
// ---------------------------------------------------------------------------
class EventsPage extends StatelessWidget {
  const EventsPage({super.key, required this.events});

  final List<Map<String, dynamic>> events;

  @override
  Widget build(BuildContext context) {
    Color tone(String status) => switch (status) {
          'success' => Colors.green.shade700,
          'failed' => Colors.red.shade700,
          'open' => Colors.deepOrange,
          _ => Colors.grey,
        };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _brand,
        foregroundColor: Colors.white,
        title: const Text('Event log'),
      ),
      body: events.isEmpty
          ? const Center(child: Text('No events recorded yet.'))
          : ListView.separated(
              itemCount: events.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final e = events[i];
                final status = txt(e['status']);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: tone(status),
                    child: Text(txt(e['attempt']),
                        style: const TextStyle(color: Colors.white)),
                  ),
                  title: Text('#${e['event_id']}  ${e['event_type']}  -  $status'),
                  subtitle: Text(
                      'Activity #${txt(e['activity_id'])} ${txt(e['title'])}\n'
                      '${txt(e['detail'])}\n${txt(e['created_at'])}  by ${txt(e['actor'])}'),
                  isThreeLine: true,
                );
              },
            ),
    );
  }
}
