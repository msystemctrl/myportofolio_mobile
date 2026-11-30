import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/app_colors.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _endDateController = TextEditingController();

  String? _category;
  DateTime? _endDate;
  bool _isSubmitting = false;

  static const Map<String, String> _categories = {
    'organization': 'Organization',
    'competition': 'Competition',
    'teaching': 'Teaching',
    'research': 'Research',
    'volunteer': 'Volunteer',
    'internship': 'Internship',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _thumbnailController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    String label, {
    String? hint,
    String? helper,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5.0)),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = picked;
      _endDateController.text = _formatDate(picked);
    });
  }

  void _clearEndDate() {
    setState(() {
      _endDate = null;
      _endDateController.clear();
    });
  }

  // Menolak isian yang kosong atau hanya berisi spasi.
  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label tidak boleh kosong!';
    }
    return null;
  }

  String? _validateThumbnail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Masukkan URL yang valid, diawali http:// atau https://';
    }
    return null;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    setState(() {
      _category = null;
      _endDate = null;
    });
  }

  /// Mengembalikan `true` bila pengguna memilih membuka daftar experience.
  Future<bool?> _showSuccessDialog(Experience created) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pengalaman berhasil ditambahkan!'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Judul: ${created.title}'),
              Text('Kategori: ${created.categoryDisplay}'),
              Text('Selesai: ${created.endedDate ?? 'Masih berlangsung'}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tutup'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lihat Daftar'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    // Dialog dan request hanya jalan jika seluruh input lolos validasi.
    if (!_formKey.currentState!.validate()) return;

    // Guard kedua: pastikan sesi masih ada tepat sebelum mengirim.
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final authState = context.read<AuthState>();
    final apiClient = context.read<ApiClient>();
    final token = authState.token;
    if (token == null) return;

    setState(() {
      _isSubmitting = true;
    });

    final experience = Experience(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category!,
      thumbnail: _thumbnailController.text.trim(),
      endedAt: _endDate == null ? null : _formatDate(_endDate!),
    );

    try {
      final created = await apiClient.createExperience(
        experience,
        token: token,
      );
      if (!mounted) return;

      final viewList = await _showSuccessDialog(created);
      if (!mounted) return;

      _resetForm();

      if (viewList ?? false) {
        // Layar daftar mengambil data baru di initState(), jadi entri yang
        // baru dibuat langsung muncul.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ExperienceListScreen()),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;

      if (e.isUnauthorized) {
        // Token dicabut / kedaluwarsa: hapus sesi lalu minta login ulang.
        await authState.logout();
        if (!mounted) return;
        _showSnackBar('Sesi berakhir. Silakan login kembali.');
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menambahkan experience: ${e.message}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Experience Form'),
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // === Judul ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _titleController,
                  maxLength: 255,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(
                    'Judul Pengalaman',
                    hint: 'Contoh: HR Staff, COMPFEST 18',
                  ),
                  validator: (value) => _validateRequired(value, 'Judul'),
                ),
              ),

              // === Deskripsi ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _descriptionController,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  decoration: _decoration(
                    'Deskripsi',
                    hint: 'Ceritakan pengalamanmu',
                  ),
                  validator: (value) => _validateRequired(value, 'Deskripsi'),
                ),
              ),

              // === Kategori ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: DropdownButtonFormField<String>(
                  decoration: _decoration('Kategori'),
                  hint: const Text('Pilih kategori'),
                  items: _categories.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _category = value;
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Pilih kategori pengalaman!' : null,
                ),
              ),

              // === URL Thumbnail ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _thumbnailController,
                  maxLength: 200,
                  keyboardType: TextInputType.url,
                  decoration: _decoration(
                    'URL Thumbnail (opsional)',
                    hint: 'https://...',
                  ),
                  validator: _validateThumbnail,
                ),
              ),

              // === Tanggal Selesai ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  controller: _endDateController,
                  readOnly: true,
                  onTap: _pickEndDate,
                  decoration: _decoration(
                    'Tanggal Selesai (opsional)',
                    hint: 'Pilih tanggal',
                    helper: 'Kosongkan jika masih berlangsung',
                    suffixIcon: _endDate == null
                        ? const Icon(Icons.calendar_today)
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: 'Hapus tanggal',
                            onPressed: _clearEndDate,
                          ),
                  ),
                ),
              ),

              // === Tombol Simpan ===
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ElevatedButton(
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.all(AppColors.ink),
                  ),
                  onPressed: _isSubmitting ? null : _save,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Simpan',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
