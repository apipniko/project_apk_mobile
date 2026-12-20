import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../data/hr_provider.dart';

class HrOfficeLocationsScreen extends StatefulWidget {
  const HrOfficeLocationsScreen({super.key});

  @override
  State<HrOfficeLocationsScreen> createState() =>
      _HrOfficeLocationsScreenState();
}

class _HrOfficeLocationsScreenState extends State<HrOfficeLocationsScreen> {
  List<dynamic> _locations = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final locations = await context.read<HrProvider>().getOfficeLocations();
      if (mounted) setState(() => _locations = locations);
    } catch (error) {
      if (mounted) setState(() => _error = _officeLocationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openLocationForm({Map<String, dynamic>? location}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<HrProvider>(),
          child: HrOfficeLocationFormScreen(location: location),
        ),
      ),
    );
    if (result == true) await _load();
  }

  Future<void> _manageEmployees(Map<String, dynamic> location) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<HrProvider>(),
          child: HrOfficeLocationEmployeesScreen(location: location),
        ),
      ),
    );
    if (result == true) await _load();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        Text(
          'Lokasi kantor',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        const Text(
          'Titik dan radius ini digunakan untuk memvalidasi presensi karyawan.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _openLocationForm(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Tambah lokasi'),
          ),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryAction),
            ),
          )
        else if (_error != null)
          _MessageCard(
            message: _error!,
            action: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          )
        else if (_locations.isEmpty)
          const _MessageCard(
            message: 'Belum ada lokasi kantor yang dikonfigurasi.',
          )
        else
          ..._locations.map((item) {
            final location = item as Map<String, dynamic>;
            final count =
                (location['_count'] as Map<String, dynamic>?)?['users'] ?? 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primaryAction,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              location['name']?.toString() ?? '-',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              location['address']?.toString() ?? '-',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit lokasi',
                        onPressed: () => _openLocationForm(location: location),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text('Radius presensi: ${location['radiusMeters'] ?? '-'} m'),
                  const SizedBox(height: 3),
                  Text(
                    'Koordinat: ${location['latitude'] ?? '-'}, ${location['longitude'] ?? '-'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Dipakai oleh $count karyawan. Perubahan berlaku untuk semua karyawan tersebut.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _manageEmployees(location),
                    icon: const Icon(Icons.people_outline),
                    label: const Text('Kelola karyawan'),
                  ),
                ],
              ),
            );
          }),
      ],
    ),
  );
}

class HrOfficeLocationFormScreen extends StatefulWidget {
  const HrOfficeLocationFormScreen({super.key, this.location});

  final Map<String, dynamic>? location;

  @override
  State<HrOfficeLocationFormScreen> createState() =>
      _HrOfficeLocationFormScreenState();
}

class _HrOfficeLocationFormScreenState
    extends State<HrOfficeLocationFormScreen> {
  static const _defaultPoint = LatLng(-6.175392, 106.827153);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _radius;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final location = widget.location;
    _name = TextEditingController(text: location?['name']?.toString() ?? '');
    _address = TextEditingController(
      text: location?['address']?.toString() ?? '',
    );
    _latitude = TextEditingController(
      text: location?['latitude']?.toString() ?? '',
    );
    _longitude = TextEditingController(
      text: location?['longitude']?.toString() ?? '',
    );
    _radius = TextEditingController(
      text: location?['radiusMeters']?.toString() ?? '100',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _radius.dispose();
    super.dispose();
  }

  Future<void> _choosePoint() async {
    final currentPoint = LatLng(
      double.tryParse(_latitude.text) ?? _defaultPoint.latitude,
      double.tryParse(_longitude.text) ?? _defaultPoint.longitude,
    );
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => _OfficeLocationMapPicker(
          initialPoint: currentPoint,
          radiusMeters: int.tryParse(_radius.text) ?? 100,
        ),
      ),
    );
    if (point != null && mounted) {
      setState(() {
        _latitude.text = point.latitude.toStringAsFixed(6);
        _longitude.text = point.longitude.toStringAsFixed(6);
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final provider = context.read<HrProvider>();
      final payload = {
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'latitude': double.parse(_latitude.text.trim()),
        'longitude': double.parse(_longitude.text.trim()),
        'radius_meters': int.parse(_radius.text.trim()),
      };
      final locationId = widget.location?['id']?.toString();
      if (locationId == null) {
        await provider.createOfficeLocation(payload);
      } else {
        await provider.updateOfficeLocation(locationId, payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = _officeLocationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validateLatitude(String? value) {
    final latitude = double.tryParse(value?.trim() ?? '');
    if (latitude == null || latitude < -90 || latitude > 90) {
      return 'Pilih titik kantor yang valid di peta.';
    }
    return null;
  }

  String? _validateLongitude(String? value) {
    final longitude = double.tryParse(value?.trim() ?? '');
    if (longitude == null || longitude < -180 || longitude > 180) {
      return 'Pilih titik kantor yang valid di peta.';
    }
    return null;
  }

  String? _validateRadius(String? value) {
    final radius = int.tryParse(value?.trim() ?? '');
    if (radius == null || radius < 1 || radius > 100000) {
      return 'Radius harus antara 1 dan 100.000 meter.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.location == null ? 'Tambah lokasi kantor' : 'Edit lokasi kantor',
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.infoSurface,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Text(
              widget.location == null
                  ? 'Tentukan titik kantor dan radius presensi. Setelah lokasi disimpan, HR dapat menetapkan karyawan ke lokasi ini.'
                  : 'Perubahan titik atau radius langsung memengaruhi validasi presensi semua karyawan yang memakai lokasi ini.',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nama lokasi kantor'),
            validator: (value) => value == null || value.trim().length < 2
                ? 'Nama lokasi minimal 2 karakter.'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Alamat'),
            validator: (value) => value == null || value.trim().length < 3
                ? 'Alamat minimal 3 karakter.'
                : null,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _choosePoint,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Pilih titik kantor di peta'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _latitude,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Latitude'),
                  validator: _validateLatitude,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _longitude,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Longitude'),
                  validator: _validateLongitude,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _radius,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Radius presensi (meter)',
            ),
            validator: _validateRadius,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.statusDanger),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    widget.location == null
                        ? 'Tambah lokasi'
                        : 'Simpan perubahan',
                  ),
          ),
        ],
      ),
    ),
  );
}

class HrOfficeLocationEmployeesScreen extends StatefulWidget {
  const HrOfficeLocationEmployeesScreen({super.key, required this.location});

  final Map<String, dynamic> location;

  @override
  State<HrOfficeLocationEmployeesScreen> createState() =>
      _HrOfficeLocationEmployeesScreenState();
}

class _HrOfficeLocationEmployeesScreenState
    extends State<HrOfficeLocationEmployeesScreen> {
  List<dynamic> _employees = [];
  Set<String> _selectedIds = {};
  String _search = '';
  String? _error;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final employees = await context.read<HrProvider>().getEmployees();
      final locationId = widget.location['id'].toString();
      final selectedIds = employees
          .where(
            (item) =>
                (item as Map<String, dynamic>)['officeLocationId']
                    ?.toString() ==
                locationId,
          )
          .map((item) => (item as Map<String, dynamic>)['id'].toString())
          .toSet();
      if (mounted) {
        setState(() {
          _employees = employees;
          _selectedIds = selectedIds;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = _officeLocationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final employeeIds = _selectedIds.toList()..sort();
      await context.read<HrProvider>().updateOfficeLocationEmployees(
        widget.location['id'].toString(),
        employeeIds,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = _officeLocationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _matchesSearch(Map<String, dynamic> employee) {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      employee['fullName'],
      employee['employeeCode'],
      employee['department'],
    ].any((value) => value?.toString().toLowerCase().contains(query) ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final visibleEmployees = _employees
        .where((item) => _matchesSearch(item as Map<String, dynamic>))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Karyawan lokasi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.location['name']?.toString() ?? '-',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih karyawan yang ditempatkan di lokasi ini. Karyawan yang dipilih akan berpindah dari lokasi sebelumnya.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (value) => setState(() => _search = value),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari nama, NIP, atau departemen',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_selectedIds.length} karyawan dipilih',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryAction,
                    ),
                  )
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _MessageCard(
                        message: _error!,
                        action: TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi'),
                        ),
                      ),
                    ),
                  )
                : visibleEmployees.isEmpty
                ? Center(
                    child: Text(
                      _employees.isEmpty
                          ? 'Belum ada akun karyawan.'
                          : 'Tidak ada karyawan yang cocok dengan pencarian.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    itemCount: visibleEmployees.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final employee =
                          visibleEmployees[index] as Map<String, dynamic>;
                      final id = employee['id'].toString();
                      final currentLocation =
                          employee['officeLocation'] as Map<String, dynamic>?;
                      final currentLocationId = employee['officeLocationId']
                          ?.toString();
                      final subtitle =
                          currentLocationId == widget.location['id'].toString()
                          ? '${employee['employeeCode'] ?? '-'} • Sudah di lokasi ini'
                          : currentLocation == null
                          ? '${employee['employeeCode'] ?? '-'} • Belum memiliki lokasi'
                          : '${employee['employeeCode'] ?? '-'} • Akan dipindahkan dari ${currentLocation['name'] ?? 'lokasi lain'}';

                      return CheckboxListTile(
                        value: _selectedIds.contains(id),
                        onChanged: _loading || _saving
                            ? null
                            : (selected) => setState(() {
                                if (selected == true) {
                                  _selectedIds.add(id);
                                } else {
                                  _selectedIds.remove(id);
                                }
                              }),
                        title: Text(employee['fullName']?.toString() ?? '-'),
                        subtitle: Text(subtitle),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.primaryAction,
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading || _saving || _error != null
                      ? null
                      : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan karyawan'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfficeLocationMapPicker extends StatefulWidget {
  const _OfficeLocationMapPicker({
    required this.initialPoint,
    required this.radiusMeters,
  });

  final LatLng initialPoint;
  final int radiusMeters;

  @override
  State<_OfficeLocationMapPicker> createState() =>
      _OfficeLocationMapPickerState();
}

class _OfficeLocationMapPickerState extends State<_OfficeLocationMapPicker> {
  late LatLng _point = widget.initialPoint;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pilih titik kantor')),
    body: Column(
      children: [
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              initialCenter: _point,
              initialZoom: 16,
              onTap: (_, point) => setState(() => _point = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.apps_rawan',
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _point,
                    radius: widget.radiusMeters.toDouble(),
                    useRadiusInMeter: true,
                    color: AppColors.primaryAction.withValues(alpha: 0.16),
                    borderColor: AppColors.primaryAction,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _point,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.location_pin,
                      color: AppColors.primaryDark,
                      size: 42,
                    ),
                  ),
                ],
              ),
              SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors',
                showFlutterMapPrefix: false,
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ketuk peta untuk memilih titik tengah area presensi.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_point.latitude.toStringAsFixed(6)}, ${_point.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _point),
                  child: const Text('Gunakan titik ini'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.borderSubtle),
    ),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 8), action!],
      ],
    ),
  );
}

String _officeLocationErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    if (error.response?.statusCode != null) {
      return 'Permintaan gagal (HTTP ${error.response!.statusCode}).';
    }
    return 'Tidak dapat terhubung ke server. Periksa koneksi backend.';
  }
  return 'Gagal memproses lokasi kantor: $error';
}
