import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

class AddNewStaffScreen extends StatefulWidget {
  const AddNewStaffScreen({super.key});

  @override
  State<AddNewStaffScreen> createState() => _AddNewStaffScreenState();
}

class _AddNewStaffScreenState extends State<AddNewStaffScreen> {
  static const Color sky = Color(0xFF38BDF8);
  static const Color ink = Color(0xFF203047);
  static const Color pale = Color(0xFFEAF6FD);
  static const Color background = Color(0xFFF5F9FC);

  static const Map<String, List<String>> sections = {
    'Personal Details': [
      'Full Name',
      'Father / Husband Name',
      'Date of Birth',
      'Gender',
      'CNIC Number',
      'Marital Status',
      'Nationality',
    ],
    'Contact Details': [
      'Mobile Number',
      'WhatsApp Number',
      'Email Address',
      'Current Address',
      'Permanent Address',
      'City',
    ],
    'Salary Details': [
      'Salary Type',
      'Basic Salary',
      'Allowances',
      'Other Benefits',
      'Payment Method',
      'Salary Start Date',
    ],
    'Bank Information': [
      'Bank Name',
      'Account Title',
      'Account Number',
      'IBAN',
      'Branch Name',
    ],
    'Emergency Contact': [
      'Emergency Contact Name',
      'Relationship',
      'Emergency Mobile Number',
      'Emergency Address',
    ],
    'Job Information': [
      'Designation',
      'Department',
      'Joining Date',
      'Employment Type',
      'Work Location',
      'Reporting Manager',
      'Working Hours',
      'Shift',
    ],
  };

  static const Map<String, IconData> sectionIcons = {
    'Personal Details': Icons.person_outline_rounded,
    'Contact Details': Icons.contact_phone_outlined,
    'Salary Details': Icons.payments_outlined,
    'Bank Information': Icons.account_balance_outlined,
    'Emergency Contact': Icons.emergency_outlined,
    'Job Information': Icons.work_outline_rounded,
  };

  final Map<String, String> values = {};
  final Map<String, List<String>> documents = {
    'CNIC Front': [],
    'CNIC Back': [],
    'Education': [],
    'Experience': [],
    'Appointment Letter': [],
    'Other Documents': [],
  };

  final Map<String, TextEditingController> extraControllers = {
    'Skills': TextEditingController(),
    'Previous Employer': TextEditingController(),
    'Previous Job Title': TextEditingController(),
    'Reference Person': TextEditingController(),
    'Reference Phone': TextEditingController(),
    'Notes': TextEditingController(),
  };

  int? ownerId;
  String? photoPath;
  String employeeStatus = 'Active';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _loadOwner();
  }

  Future<void> _loadOwner() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => ownerId = prefs.getInt('owner_session_id'));
  }

  @override
  void dispose() {
    for (final controller in extraControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _sectionComplete(String section) {
    final fields = sections[section]!;
    if (section == 'Personal Details') {
      return (values['Full Name'] ?? '').trim().isNotEmpty;
    }
    return fields.any((field) => (values[field] ?? '').trim().isNotEmpty);
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() => photoPath = image.path);
      }
    } catch (e) {
      _message('Could not select picture: $e');
    }
  }

  Future<void> _pickDocuments(String category) async {
    try {
      final result = await FilePicker.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (result == null || !mounted) return;

      final paths = result.files
          .where((file) => file.path != null)
          .map((file) => file.path!)
          .toList();

      setState(() {
        documents[category]!.addAll(paths);
      });
    } catch (e) {
      _message('Could not select documents: $e');
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openSection(String section) async {
    final fields = sections[section]!;
    final controllers = <String, TextEditingController>{
      for (final field in fields)
        field: TextEditingController(text: values[field] ?? ''),
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.84,
              decoration: const BoxDecoration(
                color: background,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 15, 12, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: pale,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(sectionIcons[section], color: sky),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            section,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                      children: [
                        for (final field in fields)
                          _field(field, controllers[field]!),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ink,
                                minimumSize: const Size(0, 46),
                                side: const BorderSide(
                                  color: Color(0xFFD5E2EA),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Close'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  for (final field in fields) {
                                    values[field] =
                                        controllers[field]!.text.trim();
                                  }
                                });
                                Navigator.pop(sheetContext);
                              },
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Save Details'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: sky,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 46),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboard ??
                (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
            decoration: InputDecoration(
              hintText: 'Enter $label',
              hintStyle: const TextStyle(
                color: Color(0xFF9AA9B8),
                fontSize: 12,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2EAF0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFE2EAF0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: sky, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(String title) {
    final complete = _sectionComplete(title);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openSection(title),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EEF3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: pale,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(sectionIcons[title], color: sky, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (complete)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF22A06B),
                    size: 21,
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF8DA0AF),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _documentCard(String title) {
    final files = documents[title]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE7EEF3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                color: sky,
                size: 21,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _pickDocuments(title),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF168BC5),
                  textStyle: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          for (int i = 0; i < files.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.attach_file_rounded,
                    size: 14,
                    color: Color(0xFF7B8D9C),
                  ),
                  Expanded(
                    child: Text(
                      files[i].split('/').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: ink),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => files.removeAt(i)),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFFDC6262),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _saveEmployee() async {
    if (ownerId == null) {
      _message('Owner session not found. Please login again.');
      return;
    }
    if ((values['Full Name'] ?? '').trim().isEmpty) {
      _message('Please enter Full Name in Personal Details.');
      return;
    }
    if (saving) return;

    setState(() => saving = true);

    final profile = <String, dynamic>{
      ...values,
      for (final entry in extraControllers.entries)
        entry.key: entry.value.text.trim(),
      'photo_path': photoPath,
      'documents': documents,
      'Employee Status': employeeStatus,
    };

    try {
      await AppDatabase.instance.createStaffEmployeeProfile(
        ownerId: ownerId!,
        profile: profile,
      );
      if (!mounted) return;
      _message('Staff profile saved successfully.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        _message('Could not save staff profile: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Add New Staff',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EEF3)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: _pickPhoto,
                  borderRadius: BorderRadius.circular(40),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: pale,
                        backgroundImage: photoPath == null
                            ? null
                            : FileImage(File(photoPath!)),
                        child: photoPath == null
                            ? const Icon(
                                Icons.person_rounded,
                                color: sky,
                                size: 35,
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: sky,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Staff Profile',
                        style: TextStyle(
                          color: ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Upload staff picture',
                        style: TextStyle(
                          color: Color(0xFF8293A2),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickPhoto,
                  child: const Text('Upload'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'STAFF INFORMATION',
            style: TextStyle(
              color: Color(0xFF72879A),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 9),
          for (final section in sections.keys) _sectionCard(section),
          const SizedBox(height: 9),
          _heading('Staff Documents'),
          const SizedBox(height: 9),
          for (final category in documents.keys) _documentCard(category),
          const SizedBox(height: 10),
          _heading('Additional Information'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EEF3)),
            ),
            child: Column(
              children: [
                for (final entry in extraControllers.entries)
                  _field(
                    entry.key,
                    entry.value,
                    maxLines: entry.key == 'Notes' ? 3 : 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _heading('Employee Status'),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2EAF0)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: employeeStatus,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'On Leave', child: Text('On Leave')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => employeeStatus = value);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 49,
            child: ElevatedButton.icon(
              onPressed: saving ? null : _saveEmployee,
              icon: saving
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded, size: 19),
              label: Text(saving ? 'Saving...' : 'Save New Staff'),
              style: ElevatedButton.styleFrom(
                backgroundColor: sky,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 45,
            child: OutlinedButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: ink,
                side: const BorderSide(color: Color(0xFFD7E3EB)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: ink,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
