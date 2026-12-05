import 'package:flutter/material.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../database/app_database.dart';

class ExpenseManagementScreen extends StatefulWidget {
  const ExpenseManagementScreen({super.key});

  @override
  State<ExpenseManagementScreen> createState() =>
      _ExpenseManagementScreenState();
}

class _ExpenseManagementScreenState extends State<ExpenseManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _pageScrollController = ScrollController();
  final ScrollController _historyScrollController = ScrollController();
  final _newExpenseSectionKey = GlobalKey();

  final expenseNameController = TextEditingController();
  final amountController = TextEditingController();
  final paidController = TextEditingController();
  final referenceController = TextEditingController();
  final descriptionController = TextEditingController();

  DateTime expenseDate = DateTime.now();
  String selectedCategory = 'Office Expenses';
  String paymentMethod = 'Cash';
  String paymentStatus = 'Paid';
  String frequency = 'One Time';
  String selectedSection = 'New Expense';

  final List<String> mainCategories = [
    'Office Expenses',
    'Shop Expenses',
    'Employee Expenses',
    'Transport',
    'Marketing',
    'Other Expenses',
  ];

  List<String> get categoryOptions => mainCategories;

  static const List<String> paymentMethods = [
    'Cash',
    'Bank',
    'Raast',
    'JazzCash',
    'Easypaisa',
    'Card',
    'Cheque',
    'Online'
  ];
  static const List<String> paymentStatuses = ['Paid', 'Unpaid', 'Partial'];
  static const List<String> frequencies = [
    'One Time',
    'Daily',
    'Weekly',
    'Bi-Weekly',
    'Monthly',
    'Quarterly',
    'Half-Yearly',
    'Yearly'
  ];

  final List<Map<String, dynamic>> history = [];
  final List<Map<String, dynamic>> allExpenses = [];
  final historySearchController = TextEditingController();
  int? editingExpenseId;
  bool isLoadingHistory = false;
  String? attachmentPath;

  double get amount => double.tryParse(amountController.text) ?? 0;
  double get paid => double.tryParse(paidController.text) ?? 0;
  double get remaining => (amount - paid).clamp(0, double.infinity).toDouble();

  @override
  void initState() {
    super.initState();
    loadExpenseHistory();
    loadExpenseCategories();
  }

  Future<void> loadExpenseHistory({String query = ''}) async {
    if (mounted) setState(() => isLoadingHistory = true);
    try {
      final allRecords = await AppDatabase.instance.getExpenses();
      final records = query.trim().isEmpty
          ? allRecords
          : await AppDatabase.instance.getExpenses(query: query);

      if (!mounted) return;
      setState(() {
        allExpenses
          ..clear()
          ..addAll(allRecords);
        history
          ..clear()
          ..addAll(records);
        isLoadingHistory = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingHistory = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Expense history load failed: $e')),
      );
    }
  }

  @override
  void dispose() {
    expenseNameController.dispose();
    amountController.dispose();
    paidController.dispose();
    referenceController.dispose();
    descriptionController.dispose();
    historySearchController.dispose();
    _pageScrollController.dispose();
    _historyScrollController.dispose();
    super.dispose();
  }

  Future<void> loadExpenseCategories() async {
    try {
      final records =
          await AppDatabase.instance.getModuleRecords('expense_category');
      final deletedRecords = await AppDatabase.instance
          .getModuleRecords('expense_category_deleted');
      final deletedNames = deletedRecords
          .map((record) => (record['title'] ?? '').toString().toLowerCase())
          .toSet();
      if (!mounted) return;
      setState(() {
        mainCategories
            .removeWhere((item) => deletedNames.contains(item.toLowerCase()));
        for (final record in records) {
          final name = (record['title'] ?? '').toString().trim();
          if (name.isNotEmpty &&
              !deletedNames.contains(name.toLowerCase()) &&
              !mainCategories
                  .any((item) => item.toLowerCase() == name.toLowerCase())) {
            mainCategories.add(name);
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Expense categories load failed: $e')),
      );
    }
  }

  Future<void> addExpenseCategory(String name) async {
    final value = name.trim();
    if (value.isEmpty) return;
    try {
      final deletedRecords = await AppDatabase.instance
          .getModuleRecords('expense_category_deleted');
      for (final record in deletedRecords) {
        if ((record['title'] ?? '').toString().toLowerCase() ==
            value.toLowerCase()) {
          final id = record['id'];
          if (id is int) await AppDatabase.instance.deleteModuleRecord(id);
        }
      }
      final existing = mainCategories
          .where((item) => item.toLowerCase() == value.toLowerCase());
      if (existing.isNotEmpty) {
        if (mounted) setState(() => selectedCategory = existing.first);
        return;
      }
      await AppDatabase.instance.saveModuleRecord(
        moduleKey: 'expense_category',
        title: value,
        formData: {'category': value},
      );
      if (!mounted) return;
      setState(() {
        mainCategories.add(value);
        selectedCategory = value;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Category save failed: $e')),
      );
    }
  }

  Future<void> deleteExpenseCategory(String name) async {
    try {
      final records =
          await AppDatabase.instance.getModuleRecords('expense_category');
      for (final record in records) {
        if ((record['title'] ?? '').toString().toLowerCase() ==
            name.toLowerCase()) {
          final id = record['id'];
          if (id is int) await AppDatabase.instance.deleteModuleRecord(id);
        }
      }
      final deletedRecords = await AppDatabase.instance
          .getModuleRecords('expense_category_deleted');
      final alreadyDeleted = deletedRecords.any((record) =>
          (record['title'] ?? '').toString().toLowerCase() ==
          name.toLowerCase());
      if (!alreadyDeleted) {
        await AppDatabase.instance.saveModuleRecord(
          moduleKey: 'expense_category_deleted',
          title: name,
          formData: {'category': name},
          status: 'Deleted',
        );
      }
      if (!mounted) return;
      setState(() {
        mainCategories
            .removeWhere((item) => item.toLowerCase() == name.toLowerCase());
        if (selectedCategory.toLowerCase() == name.toLowerCase()) {
          selectedCategory = categoryOptions.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Category delete failed: $e')),
      );
    }
  }

  Future<void> chooseCategory() async {
    final searchController = TextEditingController();
    final customController = TextEditingController();
    const presets = ['Rent', 'Fuel', 'Food', 'Electricity'];

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        String query = '';

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = categoryOptions
                .where(
                    (item) => item.toLowerCase().contains(query.toLowerCase()))
                .toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.82,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Select Expense Category',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close,
                                  color: Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: searchController,
                          onChanged: (v) => setSheetState(() => query = v),
                          decoration: InputDecoration(
                            hintText:
                                'Search categories or type custom expense…',
                            prefixIcon: const Icon(Icons.search),
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: Color(0xFF9CA3AF)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Quick 1-Tap Expense Presets',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: presets.map((preset) {
                            return ActionChip(
                              label: Text(preset),
                              backgroundColor: const Color(0xFFF3F4F6),
                              side: const BorderSide(color: Color(0xFFD1D5DB)),
                              onPressed: () async {
                                if (categoryOptions.any((e) =>
                                    e.toLowerCase() == preset.toLowerCase())) {
                                  Navigator.pop(sheetContext, preset);
                                } else {
                                  await addExpenseCategory(preset);
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext, preset);
                                  }
                                }
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Standard Categories',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Flexible(
                        child: filtered.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: Text('No categories found'),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = filtered[index];
                                  final active = selectedCategory == item;
                                  return ListTile(
                                    dense: true,
                                    title: Text(item),
                                    trailing: Icon(
                                      active
                                          ? Icons.check_circle
                                          : Icons.chevron_right,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    onTap: () =>
                                        Navigator.pop(sheetContext, item),
                                  );
                                },
                              ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: TextField(
                          controller: customController,
                          decoration: InputDecoration(
                            labelText: 'Custom Expense Name',
                            hintText: 'Enter new category name',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(sheetContext),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4B5563),
                                  side: const BorderSide(
                                      color: Color(0xFFD1D5DB)),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  final value = customController.text.trim();
                                  if (value.isEmpty) return;
                                  await addExpenseCategory(value);
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext, value);
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE5E7EB),
                                  foregroundColor: const Color(0xFF374151),
                                  elevation: 0,
                                ),
                                child: const Text('Save & Select'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => selectedCategory = selected);
    }
  }

  Widget choiceButtons({
    required String label,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
    required Map<String, Color> colors,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fieldLabel(label),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: options.map((option) {
            final active = selected == option;
            const color = Color(0xFFE5E7EB);
            return InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => onSelected(option),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? color : Colors.white,
                  borderRadius: BorderRadius.circular(9),
                  border:
                      Border.all(color: active ? color : Colors.grey.shade300),
                ),
                child: Text(option,
                    style: TextStyle(
                        color: Colors.black87,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => expenseDate = picked);
  }

  Widget fieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (required) const Text(' *', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget textField(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    bool required = false,
    bool positiveNumber = false,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fieldLabel(label, required: required),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLines: maxLines,
          onChanged: onChanged,
          validator: (value) {
            if (required && (value == null || value.trim().isEmpty)) {
              return 'Required field';
            }
            if (positiveNumber) {
              final parsed = double.tryParse((value ?? '').trim());
              if (parsed == null || !parsed.isFinite || parsed <= 0) {
                return 'Enter an amount greater than zero';
              }
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint ?? 'Enter $label',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget formCard({required String title, required Widget child}) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6B7280),
                )),
            const SizedBox(height: 7),
            child,
          ],
        ),
      ),
    );
  }

  Future<void> pickExpenseAttachment() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose Photo'),
            onTap: () => Navigator.pop(context, 'photo'),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Choose PDF'),
            onTap: () => Navigator.pop(context, 'pdf'),
          ),
        ]),
      ),
    );

    if (choice == null || !mounted) return;

    try {
      String? path;
      if (choice == 'photo') {
        final image = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 90,
        );
        path = image?.path;
      } else {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );
        path = result?.files.single.path;
      }

      if (path != null && mounted) {
        final sourceFile = File(path);
        if (!await sourceFile.exists()) {
          throw Exception('Selected attachment file not found.');
        }

        final appDirectory = await getApplicationDocumentsDirectory();
        final attachmentDirectory =
            Directory('${appDirectory.path}/ExpenseAttachments');
        await attachmentDirectory.create(recursive: true);

        final originalName = sourceFile.uri.pathSegments.isNotEmpty
            ? sourceFile.uri.pathSegments.last
            : 'attachment';
        final uniqueName =
            '${DateTime.now().microsecondsSinceEpoch}_$originalName';
        final permanentFile = await sourceFile.copy(
          '${attachmentDirectory.path}/$uniqueName',
        );

        if (!mounted) return;
        setState(() => attachmentPath = permanentFile.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attachment select nahi hui: $e')),
      );
    }
  }

  void resetForm() {
    _formKey.currentState?.reset();
    expenseNameController.clear();
    amountController.clear();
    paidController.clear();
    referenceController.clear();
    descriptionController.clear();
    setState(() {
      expenseDate = DateTime.now();
      selectedCategory = categoryOptions.first;
      paymentMethod = 'Cash';
      paymentStatus = 'Paid';
      frequency = 'One Time';
      editingExpenseId = null;
      attachmentPath = null;
    });
  }

  Future<void> generateExpenseReceipt(int id) async {
    final doc = pw.Document();
    final dateText = DateFormat('dd MMM yyyy').format(expenseDate);
    final receiptNo = 'EXP-$id';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                'EXPENSE RECEIPT',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 22),
            pw.Text('Receipt Number: $receiptNo'),
            pw.Text('Date: $dateText'),
            pw.Divider(),
            pw.Text('Expense: ${expenseNameController.text.trim()}'),
            pw.Text('Category: $selectedCategory'),
            if (referenceController.text.trim().isNotEmpty)
              pw.Text(
                  'Transaction ID / Reference: ${referenceController.text.trim()}'),
            pw.Text('Payment Method: $paymentMethod'),
            pw.Text('Payment Status: $paymentStatus'),
            pw.Text('Frequency: $frequency'),
            pw.SizedBox(height: 12),
            pw.Text(
              'Total Amount: Rs. ${amount.toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
                'Paid Amount: Rs. ${paidAmountForReceipt().toStringAsFixed(2)}'),
            pw.Text(
                'Remaining: Rs. ${remainingForReceipt().toStringAsFixed(2)}'),
            if (descriptionController.text.trim().isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text('Notes: ${descriptionController.text.trim()}'),
            ],
            pw.Spacer(),
            pw.Divider(),
            pw.Center(child: pw.Text('Computer-generated expense receipt')),
          ],
        ),
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final receiptDir = Directory('${directory.path}/ExpenseReceipts');
    await receiptDir.create(recursive: true);
    final file = File('${receiptDir.path}/$receiptNo.pdf');
    await file.writeAsBytes(await doc.save());
  }

  double paidAmountForReceipt() {
    if (paymentStatus == 'Paid') return amount;
    if (paymentStatus == 'Unpaid') return 0;
    return paid;
  }

  double remainingForReceipt() =>
      (amount - paidAmountForReceipt()).clamp(0, double.infinity).toDouble();

  Future<void> saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    if (paymentStatus == 'Partial' && (paid <= 0 || paid > amount)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid paid amount.')),
      );
      return;
    }

    final paidAmount = paymentStatus == 'Paid'
        ? amount
        : paymentStatus == 'Unpaid'
            ? 0.0
            : paid;
    final dateValue = DateFormat('yyyy-MM-dd').format(expenseDate);
    final wasEditing = editingExpenseId != null;

    try {
      if (!wasEditing) {
        final newExpenseId = await AppDatabase.instance.saveExpense(
          category: selectedCategory,
          title: expenseNameController.text.trim(),
          amount: amount,
          expenseDate: dateValue,
          description: descriptionController.text,
          paymentMethod: paymentMethod,
          referenceNumber: referenceController.text,
          paymentStatus: paymentStatus,
          paidAmount: paidAmount,
          frequency: frequency,
          attachmentPath: attachmentPath,
        );
        await generateExpenseReceipt(newExpenseId);
      } else {
        await AppDatabase.instance.updateExpense(
          id: editingExpenseId!,
          category: selectedCategory,
          title: expenseNameController.text.trim(),
          amount: amount,
          expenseDate: dateValue,
          description: descriptionController.text,
          paymentMethod: paymentMethod,
          referenceNumber: referenceController.text,
          paymentStatus: paymentStatus,
          paidAmount: paidAmount,
          frequency: frequency,
          attachmentPath: attachmentPath,
        );
        await generateExpenseReceipt(editingExpenseId!);
      }

      await loadExpenseHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(wasEditing
                ? 'Expense updated successfully.'
                : 'Expense saved successfully.')),
      );
      resetForm();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save expense: $e')),
      );
    }
  }

  void editExpense(Map<String, dynamic> record) {
    final id = record['id'] as int?;
    if (id == null) return;
    final category =
        (record['category'] ?? record['main_category'] ?? 'Other Expenses')
            .toString();
    if (!mainCategories
        .any((item) => item.toLowerCase() == category.toLowerCase())) {
      mainCategories.add(category);
    }

    setState(() {
      editingExpenseId = id;
      selectedCategory = category;
      expenseNameController.text =
          (record['title'] ?? record['expense_type'] ?? '').toString();
      amountController.text = (record['amount'] ?? 0).toString();
      paidController.text = (record['paid_amount'] ?? 0).toString();
      referenceController.text = (record['reference_number'] ?? '').toString();
      descriptionController.text = (record['description'] ?? '').toString();
      paymentMethod = (record['payment_method'] ?? 'Cash').toString();
      paymentStatus = (record['payment_status'] ?? 'Unpaid').toString();
      frequency = (record['frequency'] ?? 'One Time').toString();
      attachmentPath = record['attachment_path']?.toString();
      final parsedDate =
          DateTime.tryParse((record['expense_date'] ?? '').toString());
      expenseDate = parsedDate ?? DateTime.now();
      selectedSection = 'New Expense';
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = _newExpenseSectionKey.currentContext;
      if (targetContext != null) {
        Scrollable.ensureVisible(targetContext,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
            alignment: 0);
      }
    });
  }

  double _expensePaidValue(Map<String, dynamic> record) {
    final total = (record['amount'] as num?)?.toDouble() ?? 0;
    final status = (record['payment_status'] ?? 'Unpaid').toString();
    if (status == 'Paid') return total;
    if (status == 'Unpaid') return 0;
    final value = (record['paid_amount'] as num?)?.toDouble() ?? 0;
    return value.clamp(0, total).toDouble();
  }

  Widget _summaryTile(String title, double value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD1D5DB)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF6B7280), size: 19),
            const SizedBox(height: 7),
            Text(title,
                style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
            const SizedBox(height: 4),
            Text('Rs. ${value.toStringAsFixed(0)}',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  Widget _summaryCountTile(String title, int count, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD1D5DB)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF6B7280), size: 19),
            const SizedBox(height: 7),
            Text(title,
                style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
            const SizedBox(height: 4),
            Text('$count',
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  Widget expenseSummaryCards() {
    final total = allExpenses.fold<double>(
        0, (sum, r) => sum + ((r['amount'] as num?)?.toDouble() ?? 0));
    final paidTotal =
        allExpenses.fold<double>(0, (sum, r) => sum + _expensePaidValue(r));
    final unpaidTotal =
        (total - paidTotal).clamp(0, double.infinity).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Expense Summary',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
        ),
        Row(
          children: [
            _summaryTile(
                'Total Expenses', total, Icons.account_balance_wallet_outlined),
            const SizedBox(width: 8),
            _summaryTile('Paid Amount', paidTotal, Icons.check_circle_outline),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _summaryTile(
                'Unpaid Amount', unpaidTotal, Icons.pending_actions_outlined),
            const SizedBox(width: 8),
            _summaryCountTile('Total Records', allExpenses.length,
                Icons.receipt_long_outlined),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Future<void> _showExpenseReport(String type) async {
    try {
      final records = await AppDatabase.instance.getExpenses();
      if (!mounted) return;

      setState(() {
        allExpenses
          ..clear()
          ..addAll(records);
      });

      final now = DateTime.now();
      var filtered = records;

      if (type == 'Daily' || type == 'Monthly' || type == 'Yearly') {
        filtered = records.where((r) {
          final d = DateTime.tryParse(
            (r['expense_date'] ?? '').toString(),
          );
          if (d == null || d.year != now.year) return false;
          if (type == 'Yearly') return true;
          if (d.month != now.month) return false;
          if (type == 'Monthly') return true;
          return d.day == now.day;
        }).toList();
      }

      final grouped = <String, double>{};
      final counts = <String, int>{};

      if (type == 'Category Wise' || type == 'Payment Status') {
        for (final r in filtered) {
          final key = type == 'Category Wise'
              ? (r['category'] ?? 'Uncategorized').toString()
              : (r['payment_status'] ?? 'Unpaid').toString();
          grouped[key] =
              (grouped[key] ?? 0) + ((r['amount'] as num?)?.toDouble() ?? 0);
          counts[key] = (counts[key] ?? 0) + 1;
        }
      }

      final total = filtered.fold<double>(
        0,
        (sum, r) => sum + ((r['amount'] as num?)?.toDouble() ?? 0),
      );

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text('$type Expense Report'),
          content: SizedBox(
            width: double.maxFinite,
            height: 390,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Records: ${filtered.length}'),
                      const SizedBox(height: 4),
                      Text(
                        'Total Amount: Rs. ${total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: type == 'Category Wise' || type == 'Payment Status'
                      ? grouped.isEmpty
                          ? const Center(child: Text('No report records found'))
                          : ListView(
                              children: grouped.entries.map((entry) {
                                return ListTile(
                                  dense: true,
                                  title: Text(entry.key),
                                  subtitle:
                                      Text('${counts[entry.key]} records'),
                                  trailing: Text(
                                    'Rs. ${entry.value.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              }).toList(),
                            )
                      : filtered.isEmpty
                          ? const Center(child: Text('No report records found'))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final r = filtered[index];
                                final title =
                                    (r['title'] ?? r['category'] ?? 'Expense')
                                        .toString();
                                final date =
                                    (r['expense_date'] ?? '').toString();
                                final category =
                                    (r['category'] ?? '').toString();
                                final value =
                                    (r['amount'] as num?)?.toDouble() ?? 0;
                                return ListTile(
                                  dense: true,
                                  title: Text(title),
                                  subtitle: Text('$date • $category'),
                                  trailing: Text(
                                    'Rs. ${value.toStringAsFixed(2)}',
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Close',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report load failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 55,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('OmniBizCRM', style: TextStyle(fontSize: 15)),
            Text('Expense Management',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal)),
          ],
        ),
      ),
      body: ListView(
        controller: _pageScrollController,
        padding: const EdgeInsets.all(10),
        children: [
          expenseSummaryCards(),
          if (selectedSection == 'New Expense') ...[
            Form(
              key: _formKey,
              child: Column(
                key: _newExpenseSectionKey,
                children: [
                  formCard(
                    title: editingExpenseId == null
                        ? 'Add Expense'
                        : 'Edit Expense',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        textField('Expense Name', expenseNameController,
                            hint: 'Enter expense name', required: true),
                        const SizedBox(height: 7),
                        fieldLabel('Category', required: true),
                        InkWell(
                          onTap: chooseCategory,
                          borderRadius: BorderRadius.circular(10),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              hintText: 'Select Category',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              suffixIcon: const Icon(Icons.keyboard_arrow_down),
                            ),
                            child: Text(selectedCategory),
                          ),
                        ),
                        const SizedBox(height: 7),
                        textField('Amount (Rs.)', amountController,
                            hint: 'Enter expense amount',
                            keyboard: const TextInputType.numberWithOptions(
                                decimal: true),
                            required: true,
                            positiveNumber: true,
                            onChanged: (_) => setState(() {})),
                        const SizedBox(height: 7),
                        fieldLabel('Expense Date'),
                        InkWell(
                          onTap: chooseDate,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              suffixIcon:
                                  const Icon(Icons.calendar_month, size: 20),
                            ),
                            child: Text(
                                DateFormat('dd MMM yyyy').format(expenseDate)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        choiceButtons(
                          label: 'Payment Method',
                          options: paymentMethods,
                          selected: paymentMethod,
                          onSelected: (v) => setState(() {
                            paymentMethod = v;
                          }),
                          colors: const {
                            'Cash': Color(0xFFE5E7EB),
                            'Bank': Color(0xFFE5E7EB),
                            'Raast': Color(0xFFE5E7EB),
                            'JazzCash': Color(0xFFE5E7EB),
                            'Easypaisa': Color(0xFFE5E7EB),
                            'Card': Color(0xFFE5E7EB),
                            'Cheque': Color(0xFFE5E7EB),
                            'Online': Color(0xFFE5E7EB),
                          },
                        ),
                        const SizedBox(height: 8),
                        choiceButtons(
                          label: 'Payment Status',
                          options: paymentStatuses,
                          selected: paymentStatus,
                          onSelected: (v) => setState(() {
                            paymentStatus = v;
                            if (v != 'Partial') paidController.clear();
                          }),
                          colors: const {
                            'Paid': Color(0xFFE5E7EB),
                            'Unpaid': Color(0xFFE5E7EB),
                            'Partial': Color(0xFFE5E7EB),
                          },
                        ),
                        if (paymentStatus == 'Partial') ...[
                          const SizedBox(height: 7),
                          textField('Amount Paid (Rs.)', paidController,
                              hint: 'Enter paid amount',
                              keyboard: const TextInputType.numberWithOptions(
                                  decimal: true),
                              required: true,
                              onChanged: (_) => setState(() {})),
                          const SizedBox(height: 7),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                                'Remaining Amount: Rs. ${remaining.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                        const SizedBox(height: 8),
                        choiceButtons(
                          label: 'Frequency',
                          options: frequencies,
                          selected: frequency,
                          onSelected: (v) => setState(() => frequency = v),
                          colors: const {
                            'One Time': Color(0xFFE5E7EB),
                            'Daily': Color(0xFFE5E7EB),
                            'Weekly': Color(0xFFE5E7EB),
                            'Bi-Weekly': Color(0xFFE5E7EB),
                            'Monthly': Color(0xFFE5E7EB),
                            'Quarterly': Color(0xFFE5E7EB),
                            'Half-Yearly': Color(0xFFE5E7EB),
                            'Yearly': Color(0xFFE5E7EB),
                          },
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          child: paymentMethod == 'Cash'
                              ? const SizedBox.shrink()
                              : Column(
                                  children: [
                                    const SizedBox(height: 7),
                                    textField(
                                      'Transaction ID / Reference Number',
                                      referenceController,
                                      hint:
                                          'Enter transaction ID or reference number',
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 7),
                        textField('Notes', descriptionController,
                            hint: 'Enter notes...', maxLines: 3),
                        const SizedBox(height: 7),
                        fieldLabel('Receipt Attachment'),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: pickExpenseAttachment,
                            icon: const Icon(Icons.cloud_upload_outlined,
                                size: 18),
                            label: const Text(
                                'Upload Receipt - Image or PDF - Choose File'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 42),
                              foregroundColor: const Color(0xFF6B7280),
                              side: const BorderSide(color: Color(0xFF6B7280)),
                            ),
                          ),
                        ),
                        if (attachmentPath != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(children: [
                              const Icon(Icons.attach_file,
                                  color: Color(0xFF6B7280), size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(attachmentPath!.split('/').last,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12))),
                              IconButton(
                                tooltip: 'Remove attachment',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    setState(() => attachmentPath = null),
                                icon: const Icon(Icons.close,
                                    color: Color(0xFF6B7280), size: 18),
                              ),
                            ]),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: resetForm,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                foregroundColor: const Color(0xFF6B7280),
                                side:
                                    const BorderSide(color: Color(0xFF6B7280)),
                              ),
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: saveExpense,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                backgroundColor: const Color(0xFF6B7280),
                                foregroundColor: Colors.white,
                              ),
                              child: Text(editingExpenseId == null
                                  ? 'Save Expense'
                                  : 'Update Expense'),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            historySection(),
          ] else if (selectedSection == 'Expense History') ...[
            historySection(),
          ] else if (selectedSection == 'Expense Reports') ...[
            formCard(
              title: 'Expense Reports',
              child: Column(
                children: [
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.today, color: Color(0xFF6B7280)),
                    title: const Text('Daily Expense Report'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExpenseReport('Daily'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.calendar_month,
                        color: Color(0xFF6B7280)),
                    title: const Text('Monthly Expense Report'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExpenseReport('Monthly'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading:
                        const Icon(Icons.date_range, color: Color(0xFF6B7280)),
                    title: const Text('Yearly Expense Report'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExpenseReport('Yearly'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading:
                        const Icon(Icons.category, color: Color(0xFF6B7280)),
                    title: const Text('Category Wise Report'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExpenseReport('Category Wise'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading:
                        const Icon(Icons.payments, color: Color(0xFF6B7280)),
                    title: const Text('Paid / Unpaid / Partial Report'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExpenseReport('Payment Status'),
                  ),
                ],
              ),
            ),
          ] else ...[
            formCard(
              title: 'Manage Categories',
              child: Column(
                children: [
                  ...categoryOptions.map((category) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.category_outlined,
                            color: Color(0xFF6B7280)),
                        title: Text(category),
                        trailing: IconButton(
                          tooltip: 'Delete category',
                          icon: const Icon(Icons.delete_outline,
                              color: Color(0xFF6B7280)),
                          onPressed: categoryOptions.length <= 1
                              ? null
                              : () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      title: const Text('Delete Category?'),
                                      content: Text(
                                          'Delete "$category" from this category list?'),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(
                                                dialogContext, false),
                                            child: const Text('Cancel')),
                                        ElevatedButton(
                                            onPressed: () => Navigator.pop(
                                                dialogContext, true),
                                            child: const Text('Delete')),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true)
                                    await deleteExpenseCategory(category);
                                },
                        ),
                      )),
                  const Divider(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4B5563),
                        side: const BorderSide(color: Color(0xFFD1D5DB)),
                      ),
                      onPressed: () async {
                        final controller = TextEditingController();
                        final value = await showDialog<String>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Add Expense Category'),
                            content: TextField(
                              controller: controller,
                              autofocus: true,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText: 'Enter category name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE5E7EB),
                                  foregroundColor: const Color(0xFF374151),
                                  elevation: 0,
                                ),
                                onPressed: () {
                                  final text = controller.text.trim();
                                  if (text.isNotEmpty) {
                                    Navigator.pop(dialogContext, text);
                                  }
                                },
                                child: const Text('Save Category'),
                              ),
                            ],
                          ),
                        );

                        if (value != null && value.trim().isNotEmpty) {
                          final normalized = value.trim();
                          final duplicate = categoryOptions.any(
                            (item) =>
                                item.toLowerCase() == normalized.toLowerCase(),
                          );

                          if (duplicate) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('This category already exists.'),
                              ),
                            );
                          } else {
                            await addExpenseCategory(normalized);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Category "$normalized" saved.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Category'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 4, 7, 4),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2))
            ],
          ),
          child: Row(children: [
            _bottomMenuItem('New Expense', Icons.add_circle_outline),
            _bottomMenuItem('Expense Reports', Icons.bar_chart),
            _bottomMenuItem('Expense History', Icons.history),
            _bottomMenuItem('Manage Categories', Icons.category_outlined),
          ]),
        ),
      ),
    );
  }

  Widget _bottomMenuItem(String title, IconData icon) {
    final active = selectedSection == title;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => setState(() => selectedSection = title),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF6B7280) : Colors.white,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon,
                size: 19,
                color: active ? Colors.white : const Color(0xFF6B7280)),
            const SizedBox(height: 3),
            Text(title,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 9,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : Colors.black87)),
          ]),
        ),
      ),
    );
  }

  Future<File?> _expenseReceiptFile(Map<String, dynamic> record) async {
    final id = record['id'];
    if (id == null) return null;
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/ExpenseReceipts/EXP-$id.pdf');
    return await file.exists() ? file : null;
  }

  void viewExpense(Map<String, dynamic> record) {
    final id = record['id'];
    final title =
        (record['title'] ?? record['expense_type'] ?? 'Expense').toString();
    final category =
        (record['category'] ?? record['main_category'] ?? '—').toString();
    final date = DateTime.tryParse((record['expense_date'] ?? '').toString());
    final dateText =
        date == null ? '—' : DateFormat('dd MMM yyyy').format(date);
    final reference = (record['reference_number'] ?? '').toString();
    final method = (record['payment_method'] ?? '—').toString();
    final status = (record['payment_status'] ?? 'Unpaid').toString();
    final frequencyValue = (record['frequency'] ?? '—').toString();
    final total = (record['amount'] as num?)?.toDouble() ?? 0;
    final paidValue = (record['paid_amount'] as num?)?.toDouble() ?? 0;
    final remainingValue = (total - paidValue).clamp(0, double.infinity);
    final notes = (record['description'] ?? '').toString();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Expense Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _viewDetailRow('Receipt No.', id == null ? '—' : 'EXP-$id'),
              _viewDetailRow('Expense Name', title),
              _viewDetailRow('Category', category),
              _viewDetailRow('Date', dateText),
              if (reference.isNotEmpty)
                _viewDetailRow('Transaction ID / Reference', reference),
              _viewDetailRow('Payment Method', method),
              _viewDetailRow('Payment Status', status),
              _viewDetailRow('Frequency', frequencyValue),
              const Divider(height: 22),
              _viewDetailRow(
                'Total Amount',
                'Rs. ${total.toStringAsFixed(2)}',
                bold: true,
              ),
              _viewDetailRow(
                'Paid Amount',
                'Rs. ${paidValue.toStringAsFixed(2)}',
              ),
              _viewDetailRow(
                'Remaining',
                'Rs. ${remainingValue.toStringAsFixed(2)}',
              ),
              if (notes.isNotEmpty) ...[
                const Divider(height: 22),
                const Text(
                  'Notes',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(notes),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final file = await _expenseReceiptFile(record);
              if (!dialogContext.mounted) return;
              if (file == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Receipt PDF is not available yet.'),
                  ),
                );
                return;
              }
              await Printing.layoutPdf(
                onLayout: (_) async => file.readAsBytes(),
              );
            },
            child: const Text('View Receipt PDF'),
          ),
          TextButton(
            onPressed: () async {
              final file = await _expenseReceiptFile(record);
              if (!dialogContext.mounted) return;
              if (file == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Receipt PDF is not available yet.'),
                  ),
                );
                return;
              }
              await Share.shareXFiles(
                [XFile(file.path)],
                text: 'Expense Receipt EXP-$id',
              );
            },
            child: const Text('Share'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _viewDetailRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> deleteExpenseRecord(Map<String, dynamic> record) async {
    final id = record['id'] as int?;
    if (id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: const Text('This expense record will be deleted. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFE5E7EB)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await AppDatabase.instance.deleteExpense(id);
      await loadExpenseHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete expense: $e')),
      );
    }
  }

  Widget historySection() {
    return formCard(
      title: 'Expense History',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: historySearchController,
            onChanged: (value) => loadExpenseHistory(query: value),
            decoration: InputDecoration(
              hintText: 'Search expense history...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isLoadingHistory)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 25),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.receipt_long, size: 42, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('No expense records found'),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: history.length.clamp(0, 4) * 110.0,
              child: NotificationListener<OverscrollNotification>(
                onNotification: (notification) {
                  if (!_pageScrollController.hasClients) return false;
                  final position = _pageScrollController.position;
                  final target = (position.pixels + notification.overscroll)
                      .clamp(
                        position.minScrollExtent,
                        position.maxScrollExtent,
                      )
                      .toDouble();
                  if (target != position.pixels) {
                    _pageScrollController.jumpTo(target);
                  }
                  return false;
                },
                child: ListView.builder(
                  controller: _historyScrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  itemExtent: 110,
                  itemCount: history.length,
                itemBuilder: (context, index) {
                  final record = history[index];
                  final date = DateTime.tryParse(
                    (record['expense_date'] ?? '').toString(),
                  );
                  final dateText = date == null
                      ? (record['expense_date'] ?? '').toString()
                      : DateFormat('dd MMM yyyy').format(date);
                  final categoryText =
                      (record['category'] ?? record['main_category'] ?? '')
                          .toString();
                  final title =
                      (record['title'] ?? record['expense_type'] ?? 'Expense')
                          .toString();
                  final status =
                      (record['payment_status'] ?? 'Unpaid').toString();
                  final value = (record['amount'] as num?)?.toDouble() ?? 0;

                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 0),
                      minVerticalPadding: 3,
                      title: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '$dateText • $categoryText',
                      ),
                      isThreeLine: false,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Rs. ${value.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(status, style: const TextStyle(fontSize: 11)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'View',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 30,
                                ),
                                onPressed: () => viewExpense(record),
                                icon: const Icon(Icons.visibility_outlined,
                                    size: 17),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 30,
                                ),
                                onPressed: () => editExpense(record),
                                icon: const Icon(Icons.edit,
                                    size: 17, color: Color(0xFF218838)),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 30,
                                ),
                                onPressed: () => deleteExpenseRecord(record),
                                icon: const Icon(Icons.delete_outline,
                                    size: 17, color: Color(0xFF6B7280)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
