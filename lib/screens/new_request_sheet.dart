import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class NewRequestSheet extends StatefulWidget {
  const NewRequestSheet({super.key});

  @override
  State<NewRequestSheet> createState() => _NewRequestSheetState();
}

class _NewRequestSheetState extends State<NewRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  String _requestType = 'hackathon';
  late DateTime _start;
  late DateTime _end;
  final _reasonCtrl = TextEditingController();
  final _letterUrlCtrl = TextEditingController();
  Uint8List? _pickedBytes;
  String _pickedFilename = '';
  String _pickedMime = 'image/jpeg';
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, now.day + 1, 9, 0);
    _end = DateTime(now.year, now.month, now.day + 1, 17, 0);
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _letterUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLetterImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1600,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 650 * 1024) {
        if (!mounted) return;
        setState(() => _error =
            'Selected image is larger than 650 KB even after compression. Try cropping or taking a clearer closer photo.');
        return;
      }
      final lower = file.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedFilename = file.name.isNotEmpty ? file.name : 'letter.jpg';
        _pickedMime = mime;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not pick image: $e');
    }
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final combined =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _start = combined;
        if (!_end.isAfter(_start)) {
          _end = _start.add(const Duration(hours: 4));
        }
      } else {
        _end = combined;
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_end.isAfter(_start)) {
      setState(() => _error = 'End date & time must be after start date & time.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final api = context.read<AuthController>().api;
      String letterUrl = _letterUrlCtrl.text.trim();
      if (_pickedBytes != null) {
        letterUrl = await api.uploadLetterImage(
          bytes: _pickedBytes!,
          contentType: _pickedMime,
          filename: _pickedFilename,
        );
      }
      final created = await api.createRequest(
        requestType: _requestType,
        startDateTime: _start,
        endDateTime: _end,
        reason: _reasonCtrl.text,
        letterImageUrl: letterUrl,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInternship = _requestType == 'internship';
    final df = DateFormat('EEE, MMM d, yyyy · h:mm a');
    final diff = _end.difference(_start);
    final durationText = diff.isNegative
        ? 'Invalid range'
        : diff.inDays >= 1
            ? '${diff.inDays} day(s) ${diff.inHours % 24} hr(s)'
            : '${diff.inHours} hr(s) ${diff.inMinutes % 60} min(s)';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'New Permission Request',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Submit attendance permission details for digital approval.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Request Type',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kRequestTypes.map((type) {
                    final selected = _requestType == type;
                    final isInt = type == 'internship';
                    return ChoiceChip(
                      label: Text(requestTypeLabel(type)),
                      selected: selected,
                      selectedColor: isInt
                          ? AppTheme.internshipBg
                          : const Color(0xFFDBEAFE),
                      labelStyle: TextStyle(
                        color: selected
                            ? (isInt ? AppTheme.internship : AppTheme.primary)
                            : AppTheme.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => setState(() => _requestType = type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        isInternship ? AppTheme.internshipBg : AppTheme.infoBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isInternship
                              ? AppTheme.internship
                              : AppTheme.info)
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isInternship
                            ? Icons.account_balance_rounded
                            : Icons.route_rounded,
                        size: 18,
                        color: isInternship
                            ? AppTheme.internship
                            : AppTheme.info,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isInternship
                              ? 'Internship route: Faculty → HOD → Principal'
                              : 'Standard route: Faculty → HOD',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isInternship
                                ? AppTheme.internship
                                : AppTheme.info,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DateTile(
                  label: 'Start Date & Time',
                  value: df.format(_start),
                  onTap: () => _pickDateTime(isStart: true),
                ),
                const SizedBox(height: 10),
                _DateTile(
                  label: 'End Date & Time',
                  value: df.format(_end),
                  onTap: () => _pickDateTime(isStart: false),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Duration: $durationText',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonCtrl,
                  maxLines: 3,
                  maxLength: 1500,
                  decoration: const InputDecoration(
                    labelText: 'Reason & Event Details',
                    hintText:
                        'Describe the event, venue, company/internship role, or reason for leave...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 5) {
                      return 'Please enter at least 5 characters explaining the reason.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Written Permission Letter (Optional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _pickLetterImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _pickLetterImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                if (_pickedBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        Container(
                          height: 160,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppTheme.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Image.memory(
                            _pickedBytes!,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Remove photo',
                              onPressed: () => setState(() {
                                _pickedBytes = null;
                                _pickedFilename = '';
                              }),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ready to upload: $_pickedFilename (${(_pickedBytes!.length / 1024).toStringAsFixed(0)} KB)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.approved,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextFormField(
                  controller: _letterUrlCtrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Or paste Letter Image URL (Optional)',
                    hintText: 'https://.../permission-letter.jpg',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                  validator: (v) {
                    if (_pickedBytes != null) return null;
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return null;
                    if (!text.startsWith('https://') &&
                        !text.startsWith('http://')) {
                      return 'Enter a valid http:// or https:// image URL.';
                    }
                    return null;
                  },
                ),
                if (_pickedBytes == null &&
                    (_letterUrlCtrl.text.trim().startsWith('https://') ||
                        _letterUrlCtrl.text
                            .trim()
                            .startsWith('http://'))) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        border: Border.all(color: AppTheme.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.network(
                        _letterUrlCtrl.text.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Preview unavailable — check that the link points directly to an image.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  ErrorBanner(message: _error!),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _submitting ? 'Submitting...' : 'Submit Permission Request',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_rounded,
                size: 20, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_outlined,
                size: 18, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}
