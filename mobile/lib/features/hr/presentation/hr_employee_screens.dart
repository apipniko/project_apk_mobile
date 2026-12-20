import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import '../data/hr_provider.dart';

class HrEmployeeScreen extends StatefulWidget {
  const HrEmployeeScreen({super.key});

  @override
  State<HrEmployeeScreen> createState() => _HrEmployeeScreenState();
}

class _HrEmployeeScreenState extends State<HrEmployeeScreen> {
  String _search = '';
  String _status = 'ALL';
  String _department = '';
  List<dynamic> _employees = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await context.read<HrProvider>().getEmployees(search: _search, status: _status, department: _department);
      if (mounted) setState(() => _employees = data);
    } catch (_) {
      if (mounted) setState(() => _employees = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
          Text('Kelola karyawan', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text('${_employees.length} akun', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          RawanPrimaryButton(dark: false, label: '+ Tambah karyawan', onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
              value: context.read<HrProvider>(),
              child: const HrEmployeeFormScreen(),
            )));
            await _load();
          }),
          const SizedBox(height: 12),
          TextField(onChanged: (value) => _search = value, onSubmitted: (value) { _search = value; _load(); }, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari nama atau NIP karyawan')),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [('ALL', 'Semua status'), ('ACTIVE', 'Aktif'), ('INACTIVE', 'Nonaktif'), ('INVITED', 'Diundang')].map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2))).toList(),
              onChanged: (value) { if (value != null) { setState(() => _status = value); _load(); } },
            )),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(initialValue: _department, onChanged: (value) => _department = value, onFieldSubmitted: (value) { _department = value; _load(); }, decoration: const InputDecoration(labelText: 'Divisi'))),
          ]),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)))
          else if (_employees.isEmpty)
            Container(padding: const EdgeInsets.symmetric(vertical: 48), child: Column(children: [
              Container(width: 64, height: 64, decoration: BoxDecoration(color: AppColors.infoSurface, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.person_search_outlined, size: 34, color: AppColors.primaryAction)),
              const SizedBox(height: 14),
              const Text('Karyawan tidak ditemukan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const Text('Tidak ada hasil yang cocok dengan pencarian atau filter.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 14),
              RawanSecondaryButton(label: 'Reset filter', onPressed: () { setState(() { _search = ''; _status = 'ALL'; _department = ''; }); _load(); }),
            ]))
          else
            ..._employees.map((item) {
              final e = item as Map<String, dynamic>;
              final status = e['status']?.toString();
              final badge = status == 'ACTIVE' ? 'Aktif' : status == 'INACTIVE' ? 'Nonaktif' : 'Diundang';
              return InkWell(onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
                  value: context.read<HrProvider>(),
                  child: HrEmployeeDetailScreen(id: e['id'].toString()),
                )));
                await _load();
              }, child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
                CircleAvatar(backgroundColor: AppColors.infoSurface, child: Text(_initials(e['fullName']?.toString() ?? ''), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w900))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)), Text('${e['employeeCode'] ?? '-'} • ${e['department'] ?? '-'}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))])),
                RawanStatusBadge(label: badge),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 18),
              ])));
            }),
        ]),
      );

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    return parts.isEmpty ? 'K' : parts.map((e) => e[0].toUpperCase()).join();
  }
}

class HrEmployeeDetailScreen extends StatefulWidget {
  const HrEmployeeDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<HrEmployeeDetailScreen> createState() => _HrEmployeeDetailScreenState();
}

class _HrEmployeeDetailScreenState extends State<HrEmployeeDetailScreen> {
  Map<String, dynamic>? _employee;
  bool _loading = true;
  String? _error;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<HrProvider>().getEmployeeDetail(widget.id);
      if (mounted) setState(() { _employee = data; _loading = false; });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _loadErrorMessage(error);
          _loading = false;
        });
      }
    }
  }

  String _loadErrorMessage(Object error) {
    if (error is DioException) {
      final responseData = error.response?.data;
      if (responseData is Map && responseData['message'] != null) {
        return responseData['message'].toString();
      }
      final statusCode = error.response?.statusCode;
      if (statusCode != null) {
        return 'Gagal memuat data karyawan (HTTP $statusCode).';
      }
      return 'Tidak dapat terhubung ke server. Periksa koneksi dan backend.';
    }
    return 'Gagal memuat data karyawan: $error';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _toggleStatus() async {
    final employee = _employee!;
    final next = employee['status'] == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    try {
      await context.read<HrProvider>().updateEmployeeStatus(widget.id, next);
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next == 'ACTIVE' ? 'Akun karyawan diaktifkan.' : 'Akun karyawan dinonaktifkan.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)));
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail karyawan')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => _load(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_employee == null) return const Scaffold(body: Center(child: Text('Data karyawan tidak ditemukan')));

    final e = _employee!;
    final shift = e['shift'] as Map<String, dynamic>?;
    final location = e['officeLocation'] as Map<String, dynamic>?;
    final status = e['status']?.toString();
    final statusLabel = status == 'ACTIVE' ? 'Aktif' : status == 'INACTIVE' ? 'Nonaktif' : 'Diundang';

    return Scaffold(appBar: AppBar(title: const Text('Detail karyawan')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
        CircleAvatar(radius: 26, backgroundColor: AppColors.infoSurface, child: Text(_initials(e['fullName']?.toString() ?? ''), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w900))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e['fullName']?.toString() ?? '-', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), Text('${e['position'] ?? '-'} • ${e['department'] ?? '-'}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))])),
        RawanStatusBadge(label: statusLabel),
      ])),
      const SizedBox(height: 12),
      _DetailSection(title: 'Data kepegawaian', children: [
        _Row('NIP', e['employeeCode']),
        _Row('Email kerja', e['email']),
        _Row('Peran akun', 'Karyawan'),
        _Row('Status kerja', statusLabel),
      ]),
      const SizedBox(height: 12),
      _DetailSection(title: 'Jadwal & lokasi', children: [
        _Row('Nama shift', shift?['name']?.toString() ?? '-'),
        _Row('Jam kerja', '${shift?['startTime'] ?? '-'} – ${shift?['endTime'] ?? '-'}'),
        _Row('Lokasi presensi', location?['name']?.toString() ?? '-'),
      ]),
      const SizedBox(height: 12),
      _DetailSection(title: 'Kuota & registrasi wajah', children: [
        _Row('Sisa kuota cuti', '${e['annualLeaveQuota'] ?? 0} hari'),
        _Row('Registrasi wajah', e['faceEmbedding'] == null ? 'Belum terdaftar' : 'Terdaftar'),
      ]),
      const SizedBox(height: 16),
      RawanPrimaryButton(dark: false, label: 'Edit data karyawan', onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
          value: context.read<HrProvider>(),
          child: HrEmployeeFormScreen(employee: e),
        )));
        await _load();
      }),
      const SizedBox(height: 8),
      RawanSecondaryButton(label: status == 'ACTIVE' ? 'Nonaktifkan akun' : 'Aktifkan akun', onPressed: _toggleStatus),
      const SizedBox(height: 20),
    ]));
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    return parts.isEmpty ? 'K' : parts.map((e) => e[0].toUpperCase()).join();
  }
}

class HrEmployeeFormScreen extends StatefulWidget {
  const HrEmployeeFormScreen({super.key, this.employee});
  final Map<String, dynamic>? employee;

  @override
  State<HrEmployeeFormScreen> createState() => _HrEmployeeFormScreenState();
}

class _HrEmployeeFormScreenState extends State<HrEmployeeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _department;
  late final TextEditingController _position;
  late final TextEditingController _quota;
  late final TextEditingController _shift;
  late final TextEditingController _location;
  late final TextEditingController _password;
  String _status = 'ACTIVE';
  bool _sendInvitation = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.employee;
    final shift = e?['shift'] as Map<String, dynamic>?;
    final location = e?['officeLocation'] as Map<String, dynamic>?;
    _code = TextEditingController(text: e?['employeeCode']?.toString() ?? '');
    _name = TextEditingController(text: e?['fullName']?.toString() ?? '');
    _email = TextEditingController(text: e?['email']?.toString() ?? '');
    _department = TextEditingController(text: e?['department']?.toString() ?? '');
    _position = TextEditingController(text: e?['position']?.toString() ?? '');
    _quota = TextEditingController(text: e?['annualLeaveQuota']?.toString() ?? '12');
    _shift = TextEditingController(text: shift?['name']?.toString() ?? 'Reguler - Senin–Jumat');
    _location = TextEditingController(text: location?['name']?.toString() ?? 'Kantor Pusat');
    _password = TextEditingController();
    _status = e?['status']?.toString() == 'INACTIVE' ? 'INACTIVE' : 'ACTIVE';
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _email.dispose();
    _department.dispose();
    _position.dispose();
    _quota.dispose();
    _shift.dispose();
    _location.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.employee == null ? 'Tambah karyawan' : 'Edit data karyawan')), body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.infoSurface, borderRadius: BorderRadius.circular(AppRadius.card)), child: Row(children: [
      const Icon(Icons.info_outline, color: AppColors.primaryAction),
      const SizedBox(width: 10),
      Expanded(child: Text(widget.employee == null ? 'Lengkapi data karyawan baru dan kirim undangan aktivasi.' : 'Perubahan akan langsung tersinkronisasi ke daftar karyawan.', style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
    ])),
    const SizedBox(height: 12),
    _FormSection(title: 'Informasi dasar', children: [
      TextFormField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nama lengkap'), validator: (v) => v == null || v.trim().length < 3 ? 'Nama minimal 3 karakter' : null),
      const SizedBox(height: 10),
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email kerja'), validator: (v) => v == null || !RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(v.trim()) ? 'Format email tidak valid' : null),
    ]),
    const SizedBox(height: 12),
    _FormSection(title: 'Kepegawaian', children: [
      TextFormField(controller: _code, decoration: const InputDecoration(labelText: 'NIP / kode karyawan'), validator: (v) => v == null || v.trim().length < 3 ? 'NIP minimal 3 karakter' : null),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: TextFormField(controller: _position, decoration: const InputDecoration(labelText: 'Jabatan'), validator: (v) => v == null || v.trim().length < 2 ? 'Wajib diisi' : null)),
        const SizedBox(width: 8),
        Expanded(child: TextFormField(controller: _department, decoration: const InputDecoration(labelText: 'Departemen'), validator: (v) => v == null || v.trim().length < 2 ? 'Wajib diisi' : null)),
      ]),
      const SizedBox(height: 10),
      TextFormField(controller: _quota, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kuota cuti tahunan (hari)'), validator: (v) { final n = int.tryParse(v ?? ''); return n == null || n < 0 ? 'Kuota harus angka 0 atau lebih' : null; }),
    ]),
    const SizedBox(height: 12),
    _FormSection(title: 'Jadwal & lokasi kerja', children: [
      TextFormField(controller: _shift, decoration: const InputDecoration(labelText: 'Nama shift'), validator: (v) => v == null || v.trim().isEmpty ? 'Shift wajib diisi' : null),
      const SizedBox(height: 10),
      TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Lokasi kerja'), validator: (v) => v == null || v.trim().isEmpty ? 'Lokasi wajib diisi' : null),
    ]),
    const SizedBox(height: 12),
    _FormSection(title: 'Pengaturan akun', children: [
      DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status karyawan'), items: const [('ACTIVE', 'Aktif'), ('INACTIVE', 'Nonaktif')].map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2))).toList(), onChanged: (v) { if (v != null) setState(() => _status = v); }),
      if (widget.employee == null) ...[
        const SizedBox(height: 10),
        TextFormField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Sandi awal', helperText: 'Gunakan minimal 12 karakter.'), validator: (v) => v != null && v.length >= 12 ? null : 'Sandi minimal 12 karakter'),
        const SizedBox(height: 6),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: _sendInvitation, onChanged: (v) => setState(() => _sendInvitation = v ?? false), title: const Text('Kirim undangan lewat email', style: TextStyle(fontWeight: FontWeight.w700)), subtitle: const Text('Tautan aktivasi berlaku 72 jam.'), controlAffinity: ListTileControlAffinity.leading),
      ],
    ]),
    const SizedBox(height: 16),
    RawanPrimaryButton(dark: false, label: widget.employee == null ? 'Tambah karyawan' : 'Simpan perubahan', loading: _saving, onPressed: _save),
    const SizedBox(height: 8),
    RawanSecondaryButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
  ])));

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final payload = <String, dynamic>{
      'employee_code': _code.text.trim(),
      'full_name': _name.text.trim(),
      'email': _email.text.trim(),
      'department': _department.text.trim(),
      'position': _position.text.trim(),
      'annual_leave_quota': int.parse(_quota.text),
    };

    final shiftId = widget.employee?['shiftId']?.toString();
    final locationId = widget.employee?['officeLocationId']?.toString();
    if (shiftId != null && shiftId.isNotEmpty) payload['shift_id'] = shiftId;
    if (locationId != null && locationId.isNotEmpty) payload['office_location_id'] = locationId;

    try {
      final provider = context.read<HrProvider>();
      if (widget.employee == null) {
        await provider.createEmployee({...payload, 'password': _password.text});
      } else {
        final id = widget.employee!['id'].toString();
        await provider.updateEmployee(id, payload);
        if (_status != widget.employee!['status']?.toString()) {
          await provider.updateEmployeeStatus(id, _status);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.employee == null ? 'Karyawan berhasil ditambahkan.' : 'Perubahan karyawan berhasil disimpan.')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)), const SizedBox(height: 6), ...children]));
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)), const SizedBox(height: 10), ...children]));
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))), const SizedBox(width: 10), Flexible(child: Text(value?.toString() ?? '-', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)))]));
}
