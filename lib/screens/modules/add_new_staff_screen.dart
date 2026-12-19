import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

class AddNewStaffScreen extends StatefulWidget {
  final int? employeeId;

  const AddNewStaffScreen({super.key, this.employeeId});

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
  final TextEditingController statusDateController = TextEditingController();
  final TextEditingController statusRemarksController = TextEditingController();
  static const List<String> employeeStatuses = [
    'Active',
    'On Leave',
    'Probation',
    'Suspended',
    'Blocked',
    'Deactivated',
    'Resigned',
    'Terminated',
  ];
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _loadOwner();
  }

  Future<void> _loadOwner() async {
    final prefs = await SharedPreferences.getInstance();
    final currentOwnerId = prefs.getInt('owner_session_id');
    if (!mounted) return;
    setState(() => ownerId = currentOwnerId);
    if (currentOwnerId == null || employeeId == null) return;

    try {
      final row = await AppDatabase.instance.getStaffEmployeeProfile(
        currentOwnerId,
        employeeId!,
      );
      if (!mounted) return;
      if (row == null) {
        _message('Staff record could not be found.');
        return;
      }
      final profile = Map<String, dynamic>.from(
        jsonDecode(row['profile_json'] as String) as Map,
      );
      final savedDocuments = profile['documents'];
      setState(() {
        values
          ..clear()
          ..addEntries(profile.entries
              .where((entry) => entry.value is! Map && entry.value is! List)
              .map((entry) => MapEntry(entry.key, (entry.value ?? '').toString())));
        for (final entry in extraControllers.entries) {
          entry.value.text = (profile[entry.key] ?? '').toString();
        }
        photoPath = (profile['photo_path'] ?? row['photo_path'])?.toString();
        if (savedDocuments is Map) {
          for (final category in documents.keys) {
            final paths = savedDocuments[category];
            documents[category] = paths is List
                ? paths.map((path) => path.toString()).toList()
                : <String>[];
          }
        }
        employeeStatus = (row['status'] ?? profile['Employee Status'] ?? 'Active')
            .toString();
        statusDateController.text =
            (profile['Employee Effective Date'] ?? '').toString();
        statusRemarksController.text =
            (profile['Employee Status Remarks'] ?? '').toString();
      });
    } catch (e) {
      if (mounted) _message('Could not load staff profile: $e');
    }
  }

  @override
  void dispose() {
    for (final controller in extraControllers.values) {
      controller.dispose();
    }
    statusDateController.dispose();
    statusRemarksController.dispose();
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

    var saveDetails = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
                      _smartField(field, controllers[field]!),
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
                            saveDetails = true;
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

    if (saveDetails && mounted) {
      setState(() {
        for (final field in fields) {
          values[field] = controllers[field]?.text.trim() ?? "";
        }
      });
    }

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
      padding: const EdgeInsets.only(bottom: 15),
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
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFDCE8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFDCE8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: sky, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const Map<String, List<String>> fieldOptions = {
    'Gender': ['Male', 'Female', 'Other'],
    'Marital Status': ['Single', 'Married', 'Divorced', 'Widowed'],
    'Salary Type': ['Monthly', 'Weekly', 'Daily', 'Hourly', 'Commission'],
    'Payment Method': ['Cash', 'Bank Transfer', 'Cheque', 'Mobile Wallet'],
    'Employment Type': [
      'Full-time',
      'Part-time',
      'Contract',
      'Temporary',
      'Internship'
    ],
    'Shift': ['Morning', 'Evening', 'Night', 'Rotational', 'Flexible'],
  };

  Widget _smartField(String label, TextEditingController controller) {
    final options = fieldOptions[label];
    if (options != null) {
      final selected =
          options.contains(controller.text) ? controller.text : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: selected,
              isExpanded: true,
              decoration: InputDecoration(
                hintText: 'Select $label',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: sky, width: 1.4)),
              ),
              items: options
                  .map((value) =>
                      DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) {
                if (value != null) controller.text = value;
              },
            ),
          ],
        ),
      );
    }

    const dateFields = [
      'Date of Birth',
      'Salary Start Date',
      'Joining Date',
      'Effective Date'
    ];
    if (dateFields.contains(label)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: controller,
              readOnly: true,
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.tryParse(controller.text) ?? now,
                  firstDate: DateTime(1950),
                  lastDate: DateTime(now.year + 20),
                  builder: (context, child) => Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                          primary: sky,
                          onPrimary: Colors.white,
                          surface: Colors.white,
                          onSurface: ink),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) {
                  controller.text =
                      '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                }
              },
              decoration: InputDecoration(
                hintText: 'Select $label',
                suffixIcon:
                    const Icon(Icons.calendar_month_rounded, color: sky),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: sky, width: 1.4)),
              ),
            ),
          ],
        ),
      );
    }

    TextInputType? keyboard;
    if (label.contains('Phone') ||
        label.contains('Mobile') ||
        label.contains('Number') ||
        label == 'CNIC Number') {
      keyboard = TextInputType.phone;
    } else if (label == 'Email Address') {
      keyboard = TextInputType.emailAddress;
    } else if (label == 'Basic Salary') {
      keyboard = const TextInputType.numberWithOptions(decimal: true);
    }
    return _field(label, controller, keyboard: keyboard);
  }

  Widget _sectionCard(String title) {
    final complete = _sectionComplete(title);
    final colors = <Color>[
      const Color(0xFFE4F4FF),
      const Color(0xFFFFF0E5),
      const Color(0xFFE9F8EF),
      const Color(0xFFF2ECFF),
      const Color(0xFFFFEEF2),
      const Color(0xFFFFF6DF),
    ];
    final iconColors = <Color>[
      const Color(0xFF269BD2),
      const Color(0xFFE69548),
      const Color(0xFF35A66D),
      const Color(0xFF8B72D5),
      const Color(0xFFD96F91),
      const Color(0xFFC59A35),
    ];
    final index = sections.keys.toList().indexOf(title);
    final colorIndex = index < 0 ? 0 : index % colors.length;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _openSection(title),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE2EDF4)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 41,
                height: 41,
                decoration: BoxDecoration(
                  color: colors[colorIndex],
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  sectionIcons[title],
                  color: iconColors[colorIndex],
                  size: 21,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    complete
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: complete
                        ? const Color(0xFF22A06B)
                        : const Color(0xFF9AAAB7),
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    complete ? "Completed" : "Open",
                    style: TextStyle(
                      color: complete
                          ? const Color(0xFF22A06B)
                          : const Color(0xFF8293A2),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDocumentPopup(String title) async {
    final files = documents.putIfAbsent(title, () => <String>[]);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, sheetSetState) => Container(
          height: MediaQuery.of(context).size.height * 0.65,
          decoration: const BoxDecoration(
            color: background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 15, 12, 12),
                child: Row(children: [
                  Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                          color: pale, borderRadius: BorderRadius.circular(13)),
                      child:
                          const Icon(Icons.description_outlined, color: sky)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              color: ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w700))),
                  IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded)),
                ]),
              ),
              const Divider(height: 1),
              Expanded(
                  child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE7EEF3))),
                    child: Column(children: [
                      const Icon(Icons.cloud_upload_outlined,
                          color: sky, size: 34),
                      const SizedBox(height: 8),
                      const Text('Upload Document',
                          style: TextStyle(
                              color: ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await _pickDocuments(title);
                          sheetSetState(() {});
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Choose File'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: sky,
                            foregroundColor: Colors.white,
                            elevation: 0),
                      ),
                      const SizedBox(height: 5),
                      const Text('PDF, JPG, JPEG, PNG',
                          style: TextStyle(
                              color: Color(0xFF8293A2), fontSize: 11)),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  for (int i = 0; i < files.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: const Color(0xFFE7EEF3))),
                      child: Row(children: [
                        const Icon(Icons.attach_file_rounded,
                            color: sky, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(files[i].split('/').last,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    const TextStyle(color: ink, fontSize: 11))),
                        IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() => files.removeAt(i));
                              sheetSetState(() {});
                            },
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Color(0xFFDC6262), size: 19)),
                      ]),
                    ),
                ],
              )),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF647789),
                              side: const BorderSide(color: Color(0xFFD7E3EC)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Close'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: sky,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Done'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _documentCard(String title) {
    final files = documents.putIfAbsent(title, () => <String>[]);
    final count = files.length;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => _openDocumentPopup(title),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFE2EDF4)),
          ),
          child: Row(children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: pale,
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  const Icon(Icons.description_outlined, color: sky, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    count == 0
                        ? "Upload document"
                        : "$count file${count == 1 ? "" : "s"} added",
                    style: TextStyle(
                      color: count == 0
                          ? const Color(0xFF8293A2)
                          : const Color(0xFF168BC5),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF9AAAB7), size: 18),
          ]),
        ),
      ),
    );
  }

  Future<void> _openPhotoPopup() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) => Container(
          height: MediaQuery.of(context).size.height * 0.48,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: const BoxDecoration(
            color: const Color(0xFFF4F9FD),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(children: [
            Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFD5E1EA),
                    borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 22),
            CircleAvatar(
              radius: 52,
              backgroundColor: pale,
              backgroundImage:
                  photoPath == null ? null : FileImage(File(photoPath!)),
              child: photoPath == null
                  ? const Icon(Icons.person_rounded, color: sky, size: 52)
                  : null,
            ),
            const SizedBox(height: 12),
            const Text('Staff Profile Photo',
                style: TextStyle(
                    color: ink, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            const Text('Choose a clear staff profile picture',
                style: TextStyle(color: Color(0xFF8293A2), fontSize: 12)),
            const Spacer(),
            SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _pickPhoto();
                    refresh(() {});
                  },
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('Choose Photo'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: sky,
                      foregroundColor: Colors.white,
                      elevation: 0),
                )),
            const SizedBox(height: 9),
            SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Done'),
                )),
          ]),
        ),
      ),
    );
  }

  Future<void> _openAdditionalInformation() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.78,
          decoration: const BoxDecoration(
              color: const Color(0xFFF4F9FD),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(children: [
            const SizedBox(height: 10),
            Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFD5E1EA),
                    borderRadius: BorderRadius.circular(10))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 12, 12),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: sky, size: 25),
                const SizedBox(width: 10),
                const Expanded(
                    child: Text('Additional Information',
                        style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700))),
                IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
                child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                for (final entry in extraControllers.entries)
                  _smartField(entry.key, entry.value),
              ],
            )),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: const BorderSide(color: Color(0xFFD7E3EC)),
                        minimumSize: const Size.fromHeight(46),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sky,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      child: const Text('Save Details'),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _openEmployeeStatus() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.78,
          decoration: const BoxDecoration(
              color: const Color(0xFFF4F9FD),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(children: [
            const SizedBox(height: 10),
            Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFD5E1EA),
                    borderRadius: BorderRadius.circular(10))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 12, 12),
              child: Row(children: [
                const Icon(Icons.badge_outlined, color: sky, size: 25),
                const SizedBox(width: 10),
                const Expanded(
                    child: Text('Employee Status',
                        style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700))),
                IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
                child: StatefulBuilder(
              builder: (context, refresh) => ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text('SELECT EMPLOYEE STATUS',
                      style: TextStyle(
                          color: Color(0xFF72879A),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final status in employeeStatuses)
                      ChoiceChip(
                        label: Text(status),
                        selected: employeeStatus == status,
                        selectedColor: pale,
                        labelStyle: TextStyle(
                            color: employeeStatus == status
                                ? const Color(0xFF168BC5)
                                : ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                        side: BorderSide(
                            color: employeeStatus == status
                                ? sky
                                : const Color(0xFFE2EAF0)),
                        onSelected: (_) =>
                            refresh(() => employeeStatus = status),
                      ),
                  ]),
                  const SizedBox(height: 20),
                  _smartField('Effective Date', statusDateController),
                  _field('Remarks', statusRemarksController, maxLines: 3),
                ],
              ),
            )),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: const BorderSide(color: Color(0xFFD7E3EC)),
                        minimumSize: const Size.fromHeight(46),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sky,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      child: const Text('Save Details'),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _actionCard(
      String title, IconData icon, String subtitle, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE7EEF3))),
          child: Row(children: [
            Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: pale, borderRadius: BorderRadius.circular(11)),
                child: Icon(icon, color: sky, size: 20)),
            const SizedBox(width: 11),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          color: Color(0xFF8293A2), fontSize: 10)),
                ])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF8DA0AF)),
          ]),
        ),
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
      'Employee Effective Date': statusDateController.text.trim(),
      'Employee Status Remarks': statusRemarksController.text.trim(),
    };

    try {
      if (widget.employeeId == null) {
        await AppDatabase.instance.createStaffEmployeeProfile(
          ownerId: ownerId!,
          profile: profile,
        );
      } else {
        final updated = await AppDatabase.instance.updateStaffEmployeeProfile(
          ownerId: ownerId!,
          employeeId: widget.employeeId!,
          profile: profile,
        );
        if (updated != 1) {
          throw StateError('Staff record was not updated.');
        }
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        _message('Could not save staff profile: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedSections = sections.keys.where(_sectionComplete).length;
    final completedItems = completedSections + (photoPath != null ? 1 : 0);
    final completion = ((completedItems / 7) * 100).round();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text(widget.employeeId == null ? "Add New Staff" : "Edit Staff",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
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
              border: Border.all(color: const Color(0xFFE2EDF4)),
            ),
            child: Row(children: [
              InkWell(
                onTap: _openPhotoPopup,
                borderRadius: BorderRadius.circular(40),
                child: Stack(children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: pale,
                    backgroundImage:
                        photoPath == null ? null : FileImage(File(photoPath!)),
                    child: photoPath == null
                        ? const Icon(Icons.person_rounded, color: sky, size: 35)
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                          color: sky, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded,
                          color: Colors.white, size: 13),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Staff Profile",
                        style: TextStyle(
                            color: ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text("Add a clear staff profile picture",
                        style:
                            TextStyle(color: Color(0xFF8293A2), fontSize: 11)),
                  ],
                ),
              ),
              TextButton(
                  onPressed: _openPhotoPopup, child: const Text("Upload")),
            ]),
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2EDF4)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                  child: Text("Profile Completion",
                      style: TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
                Text("$completedItems/7",
                    style: const TextStyle(
                        color: Color(0xFF168BC5),
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
                const SizedBox(width: 7),
                Text("$completion%",
                    style: const TextStyle(
                        color: Color(0xFF8293A2), fontSize: 10)),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: completedItems / 7,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFEAF0F5),
                  valueColor: const AlwaysStoppedAnimation<Color>(sky),
                ),
              ),
              const SizedBox(height: 7),
              Text("$completedSections of 6 information sections completed",
                  style:
                      const TextStyle(color: Color(0xFF8293A2), fontSize: 10)),
            ]),
          ),
          const SizedBox(height: 16),
          const Text("STAFF INFORMATION",
              style: TextStyle(
                color: Color(0xFF72879A),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              )),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.05,
            children: [
              for (final section in sections.keys) _sectionCard(section),
            ],
          ),
          const SizedBox(height: 13),
          _heading("Staff Documents"),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 2.05,
            children: [
              for (final category in documents.keys) _documentCard(category),
            ],
          ),
          const SizedBox(height: 13),
          _heading("Additional Information & Employee Status"),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE2EDF4)),
            ),
            child: Column(children: [
              _actionCard(
                "Additional Information",
                Icons.info_outline_rounded,
                "${extraControllers.length} information fields",
                _openAdditionalInformation,
              ),
              const SizedBox(height: 8),
              _actionCard(
                "Employee Status",
                Icons.badge_outlined,
                "$employeeStatus  •  Tap to view status options",
                _openEmployeeStatus,
              ),
            ]),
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
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_rounded, size: 19),
              label: Text(saving ? "Saving..." : (widget.employeeId == null ? "Save New Staff" : "Save Changes")),
              style: ElevatedButton.styleFrom(
                backgroundColor: sky,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                textStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Cancel"),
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
