import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import 'employee_provider.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});
  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  int _segment = 0;
  String _category = 'CUTI_TAHUNAN';
  DateTime? _start;
  DateTime? _end;
  final _reason = TextEditingController();
  PlatformFile? _attachment;
  bool _submitting = false;
  bool _loadingHistory = false;
  List<dynamic> _history = [];

  static const categories = {'IZIN':'Izin','SAKIT':'Sakit','CUTI_TAHUNAN':'Cuti tahunan','CUTI_KHUSUS':'Cuti khusus'};

  @override
  void initState() {
    super.initState();
    _reason.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmployeeProvider>().loadDashboard();
    });
  }
  @override
  void dispose() { _reason.dispose(); super.dispose(); }

  int get workdays {
    if (_start == null || _end == null || _end!.isBefore(_start!)) return 0;
    var count = 0;
    for (var day = _start!; !day.isAfter(_end!); day = day.add(const Duration(days: 1))) {
      if (day.weekday != DateTime.saturday && day.weekday != DateTime.sunday) count++;
    }
    return count;
  }

  bool get valid => _start != null && _end != null && workdays > 0 && _reason.text.trim().length >= 10 && (_category != 'SAKIT' || _attachment != null);

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? (_start ?? DateTime.now()) : (_end ?? _start ?? DateTime.now());
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), helpText: isStart ? 'Pilih tanggal mulai' : 'Pilih tanggal selesai');
    if (picked == null) return;
    setState(() { if (isStart) { _start = picked; if (_end != null && _end!.isBefore(picked)) _end = picked; } else { _end = picked; } });
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf','jpg','jpeg','png']);
    if (files.isEmpty) return;
    final file = files.first;
    final size = await file.length();
    if (size != null && size > 5 * 1024 * 1024) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ukuran lampiran maksimal 5 MB.')));
      return;
    }
    setState(() => _attachment = file);
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final data = await context.read<EmployeeProvider>().getLeaveRequests();
      if (mounted) setState(() { _history = data; _loadingHistory = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _submit() async {
    if (!valid) return;
    setState(() => _submitting = true);
    final result = await context.read<EmployeeProvider>().submitLeave(category: _category, startDate: _start!, endDate: _end!, reason: _reason.text.trim(), attachmentPath: _attachment?.path, attachmentName: _attachment?.name);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result['errorCode'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] as String? ?? 'Pengajuan gagal dikirim.')));
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => LeaveSuccessScreen(data: result)));
  }

  String _date(DateTime? date) => date == null ? 'Pilih tanggal' : DateFormat('d MMM yyyy', 'id_ID').format(date);
  String _apiDate(dynamic value) { final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal(); return date == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(date); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bgCanvas,
    appBar: AppBar(title: const Text('Pengajuan izin / cuti')),
    body: SafeArea(child: Column(children: [
      Container(margin: const EdgeInsets.fromLTRB(16, 12, 16, 8), padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.input)), child: Row(children: [_SegmentButton('Buat pengajuan', Icons.add_circle_outline, _segment == 0, () => setState(() => _segment = 0)), _SegmentButton('Riwayat pengajuan', Icons.history, _segment == 1, () { setState(() => _segment = 1); _loadHistory(); })])),
      Expanded(child: _segment == 0 ? _buildForm() : _buildHistory()),
    ])),
  );

  Widget _buildForm() => ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 24), children: [
    const _SectionTitle('Kategori izin & cuti', 'Wajib'),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: categories.entries.map((entry) { final selected = _category == entry.key; return ChoiceChip(label: Text(entry.value), selected: selected, selectedColor: AppColors.primaryAction, labelStyle: TextStyle(color: selected ? AppColors.surfaceWhite : AppColors.textPrimary, fontWeight: FontWeight.w700), onSelected: (_) => setState(() { _category = entry.key; if (entry.key != 'SAKIT') _attachment = null; })); }).toList()),
    const SizedBox(height: 18),
    const _SectionTitle('Periode pelaksanaan', 'Wajib'),
    const SizedBox(height: 8),
    Row(children: [Expanded(child: _DateField('Mulai', _date(_start), () => _pickDate(true))), const SizedBox(width: 10), Expanded(child: _DateField('Berakhir', _date(_end), () => _pickDate(false)))]),
    const SizedBox(height: 10),
    Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: AppColors.statusSuccessSurface, borderRadius: BorderRadius.circular(10)), child: Row(children: [const Icon(Icons.calendar_month_outlined, color: AppColors.primaryAction), const SizedBox(width: 8), const Text('Kalkulasi durasi kerja:', style: TextStyle(color: AppColors.textSecondary)), const Spacer(), Text('$workdays Hari Kerja', style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w800))])),
    const SizedBox(height: 18),
    const _SectionTitle('Alasan / keperluan', 'Min. 10 karakter'),
    const SizedBox(height: 8),
    TextField(controller: _reason, maxLines: 4, maxLength: 500, decoration: const InputDecoration(hintText: 'Tuliskan alasan pengajuan secara jelas dan detail...', counterText: '')),
    Align(alignment: Alignment.centerRight, child: Text('${_reason.text.length} / 500')),
    const SizedBox(height: 10),
    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.infoSurface, borderRadius: BorderRadius.circular(AppRadius.card)), child: const Row(children: [Icon(Icons.info_outline, color: AppColors.primaryAction), SizedBox(width: 8), Expanded(child: Text('Lampiran wajib untuk kategori Sakit. Format PDF, JPG, atau PNG maksimal 5 MB.', style: TextStyle(fontSize: 12, height: 1.4)))])),
    const SizedBox(height: 16),
    Row(children: [const Expanded(child: Text('Dokumen pendukung', style: TextStyle(fontWeight: FontWeight.w800))), if (_category == 'SAKIT') const Text('Wajib', style: TextStyle(color: AppColors.statusDanger, fontSize: 11, fontWeight: FontWeight.w700))]),
    const SizedBox(height: 8),
    InkWell(onTap: _pickFile, child: Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: _attachment == null ? const Column(children: [Icon(Icons.cloud_upload_outlined, size: 36, color: AppColors.primaryAction), SizedBox(height: 8), Text('Unggah berkas pendukung', style: TextStyle(fontWeight: FontWeight.w700)), Text('PDF, JPG, atau PNG', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))]) : Row(children: [const Icon(Icons.description_outlined, color: AppColors.primaryAction), const SizedBox(width: 8), Expanded(child: Text(_attachment!.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))), IconButton(onPressed: () => setState(() => _attachment = null), icon: const Icon(Icons.close, color: AppColors.statusDanger))]))),
    const SizedBox(height: 16),
    Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card)), child: Row(children: [const Icon(Icons.beach_access_outlined, color: AppColors.primaryAction), const SizedBox(width: 10), const Expanded(child: Text('Sisa cuti tahunan', style: TextStyle(fontWeight: FontWeight.w700))), Text('${context.watch<EmployeeProvider>().dashboard?.profile['annualLeaveQuota'] ?? 0} hari', style: const TextStyle(color: AppColors.primaryAction, fontSize: 16, fontWeight: FontWeight.w800))])),
    const SizedBox(height: 16),
    RawanPrimaryButton(label: 'Kirim pengajuan', loading: _submitting, onPressed: valid ? _submit : null),
  ]);

  Widget _buildHistory() {
    if (_loadingHistory) return const Center(child: CircularProgressIndicator(color: AppColors.primaryAction));
    if (_history.isEmpty) return const Center(child: Text('Belum ada pengajuan.', style: TextStyle(color: AppColors.textSecondary)));
    return RefreshIndicator(onRefresh: _loadHistory, child: ListView(padding: const EdgeInsets.all(16), children: _history.map((item) { final data = item as Map<String,dynamic>; final status = data['status'] as String?; final label = status == 'APPROVED' ? 'Disetujui' : status == 'REJECTED' ? 'Ditolak' : 'Menunggu'; return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(categories[data['category']] ?? data['category'].toString(), style: const TextStyle(fontWeight: FontWeight.w800))), RawanStatusBadge(label: label)]), const SizedBox(height: 8), Text('${_apiDate(data['startDate'])} – ${_apiDate(data['endDate'])}', style: const TextStyle(color: AppColors.textSecondary)), if (status == 'REJECTED' && data['rejectionReason'] != null) Container(width: double.infinity, margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.statusDangerSurface, borderRadius: BorderRadius.circular(10)), child: Text('Alasan: ${data['rejectionReason']}', style: const TextStyle(color: AppColors.statusDanger, fontSize: 12)))])); }).toList()));
  }
}

class _SegmentButton extends StatelessWidget { const _SegmentButton(this.label,this.icon,this.selected,this.onTap); final String label; final IconData icon; final bool selected; final VoidCallback onTap; @override Widget build(BuildContext context) => Expanded(child: InkWell(onTap:onTap,child:Container(padding:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(color:selected?AppColors.infoSurface:Colors.transparent,borderRadius:BorderRadius.circular(AppRadius.input)),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:18,color:selected?AppColors.primaryAction:AppColors.textSecondary),const SizedBox(width:6),Flexible(child:Text(label,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:selected?AppColors.primaryAction:AppColors.textSecondary)))])))); }
class _SectionTitle extends StatelessWidget { const _SectionTitle(this.title,this.suffix); final String title; final String suffix; @override Widget build(BuildContext context)=>Row(children:[Expanded(child:Text(title,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w800))),Text(suffix,style:const TextStyle(fontSize:11,color:AppColors.textSecondary))]); }
class _DateField extends StatelessWidget { const _DateField(this.label,this.value,this.onTap); final String label,value; final VoidCallback onTap; @override Widget build(BuildContext context)=>InkWell(onTap:onTap,child:InputDecorator(decoration:const InputDecoration(),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontSize:10,color:AppColors.textSecondary)),const SizedBox(height:4),Row(children:[Expanded(child:Text(value,style:const TextStyle(fontWeight:FontWeight.w700))),const Icon(Icons.calendar_today_outlined,size:18,color:AppColors.primaryAction)])]))); }

class LeaveSuccessScreen extends StatelessWidget {
  const LeaveSuccessScreen({super.key,required this.data}); final Map<String,dynamic> data;
  @override Widget build(BuildContext context) => Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[const Spacer(),Container(width:88,height:88,decoration:const BoxDecoration(color:AppColors.statusSuccessSurface,shape:BoxShape.circle),child:const Icon(Icons.check,size:54,color:AppColors.statusSuccess)),const SizedBox(height:20),const Text('Pengajuan berhasil dikirim',textAlign:TextAlign.center,style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)),const SizedBox(height:8),const Text('Pengajuan Anda menunggu persetujuan HR.',textAlign:TextAlign.center,style:TextStyle(color:AppColors.textSecondary)),const Spacer(),RawanPrimaryButton(label:'Lihat riwayat pengajuan',onPressed:()=>Navigator.pop(context)),const SizedBox(height:10),RawanSecondaryButton(label:'Kembali ke beranda',onPressed:()=>Navigator.popUntil(context,(route)=>route.isFirst))]))));
}
