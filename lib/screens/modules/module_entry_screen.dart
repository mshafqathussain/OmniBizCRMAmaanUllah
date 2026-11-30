import 'dart:convert';
import 'package:flutter/material.dart';
import '../../database/app_database.dart';

class ModuleEntryScreen extends StatefulWidget {
  final String moduleName;
  final IconData icon;

  const ModuleEntryScreen({
    super.key,
    required this.moduleName,
    required this.icon,
  });

  @override
  State<ModuleEntryScreen> createState() => _ModuleEntryScreenState();
}

class _ModuleEntryScreenState extends State<ModuleEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> controllers = {};

  int? editingId;
  bool editingDedicatedExpense = false;
  String status = 'Saved';
  bool loading = false;
  List<Map<String, dynamic>> records = [];
  String recordSearch = '';

  List<Map<String, dynamic>> get filteredRecords {
    final q = recordSearch.trim().toLowerCase();
    if (q.isEmpty) return records;
    return records.where((record) {
      return (record['title'] ?? '').toString().toLowerCase().contains(q) ||
          (record['form_data'] ?? '').toString().toLowerCase().contains(q) ||
          (record['status'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  String recordSummary(Map<String, dynamic> record) {
    try {
      final data = Map<String, dynamic>.from(
        jsonDecode(record['form_data']?.toString() ?? '{}') as Map,
      );
      final details = data.entries
          .where((e) => e.value.toString().trim().isNotEmpty)
          .take(3)
          .map((e) => '${e.key}: ${e.value}')
          .join('  •  ');
      final amount = (record['amount'] as num?)?.toDouble() ?? 0;
      final status = record['status']?.toString() ?? 'Saved';
      return 'Rs. ${amount.toStringAsFixed(2)}  •  $status'
          '${details.isEmpty ? '' : '\\n$details'}';
    } catch (_) {
      return record['status']?.toString() ?? 'Saved';
    }
  }

  Future<void> pickDate(String field) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      controllers[field]?.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  static const Map<String, List<String>> moduleFields = {
    'Orders & Quotations': [
      'Order / Quotation Number',
      'Customer Name',
      'Mobile Number',
      'Order Date',
      'Delivery Date',
      'Products / Details',
      'Quantity',
      'Total Amount',
      'Advance Payment',
      'Notes'
    ],
    'Customers': [
      'Customer Name',
      'Mobile Number',
      'WhatsApp Number',
      'Email',
      'Business Name',
      'Address',
      'Opening Balance',
      'Notes'
    ],
    'Khata': [
      'Account Title',
      'Customer / Supplier Name',
      'Mobile Number',
      'Transaction Date',
      'Previous Balance',
      'Amount Received',
      'Credit Amount',
      'Description',
      'Notes'
    ],
    'Baqaya Udhaar': [
      'Customer Name',
      'Mobile Number',
      'Invoice Number',
      'Total Amount',
      'Received Amount',
      'Remaining Amount',
      'Payment Date',
      'Notes'
    ],
    'Jama Raqam & Udhar Dein': [
      'Person / Account Name',
      'Mobile Number',
      'Transaction Type',
      'Transaction Date',
      'Amount',
      'Payment Method',
      'Description'
    ],
    'Expenses': [
      'Expense Title',
      'Category',
      'Expense Date',
      'Amount',
      'Payment Method',
      'Paid To',
      'Reference Number',
      'Description'
    ],
    'Inventory & In Stock': [
      'Product Name',
      'SKU / Barcode',
      'Category',
      'Quantity',
      'Unit',
      'Warehouse',
      'Minimum Stock',
      'Notes'
    ],
    'Warehouse': [
      'Warehouse Name',
      'Warehouse Code',
      'Manager Name',
      'Mobile Number',
      'Address',
      'Capacity',
      'Notes'
    ],
    'Stock Transfer & Adjustment': [
      'Product Name',
      'SKU / Barcode',
      'From Warehouse',
      'To Warehouse',
      'Transfer / Adjustment Type',
      'Quantity',
      'Date',
      'Reason',
      'Notes'
    ],
    'Expiry & Damaged Stock': [
      'Product Name',
      'SKU / Barcode',
      'Batch Number',
      'Expiry Date',
      'Quantity',
      'Damage Type',
      'Estimated Loss',
      'Description'
    ],
    'Purchase & Purchase Return': [
      'Purchase / Return Number',
      'Supplier Name',
      'Mobile Number',
      'Purchase Date',
      'Product Details',
      'Quantity',
      'Total Amount',
      'Paid Amount',
      'Remaining Amount',
      'Notes'
    ],
    'Suppliers': [
      'Supplier Name',
      'Company Name',
      'Mobile Number',
      'WhatsApp Number',
      'Email',
      'Address',
      'Opening Balance',
      'Notes'
    ],
    'Reports & Profit & Loss': [
      'Report Title',
      'Report Type',
      'From Date',
      'To Date',
      'Total Sales',
      'Total Purchases',
      'Total Expenses',
      'Profit / Loss',
      'Notes'
    ],
    'Barcode Generate & Labels': [
      'Product Name',
      'SKU / Barcode',
      'Barcode Type',
      'Label Quantity',
      'Label Size',
      'Notes'
    ],
    'Bills & Printers': [
      'Bill Title',
      'Invoice Number',
      'Customer Name',
      'Bill Date',
      'Total Amount',
      'Printer Name',
      'Notes'
    ],
    'WhatsApp': [
      'Customer Name',
      'Mobile / WhatsApp Number',
      'Message Type',
      'Message',
      'Reference Number',
      'Notes'
    ],
    'Raast & Instant Pay': [
      'Transaction Title',
      'Account Name',
      'Raast ID / IBAN',
      'Mobile Number',
      'Transaction Date',
      'Amount',
      'Transaction Reference',
      'Notes'
    ],
    'Payments': [
      'Payment Title',
      'Person / Company Name',
      'Mobile Number',
      'Payment Type',
      'Payment Method',
      'Date',
      'Amount',
      'Reference Number',
      'Description'
    ],
    'Business & Branches': [
      'Business / Branch Name',
      'Business Type',
      'Owner Name',
      'Mobile Number',
      'Email',
      'Address',
      'City',
      'Tax Number',
      'Notes'
    ],
    'Admin & Staff Management': [
      'Employee Name',
      'Employee ID',
      'Mobile Number',
      'Job Title',
      'Department',
      'Joining Date',
      'Monthly Salary',
      'Address',
      'Notes'
    ],
    'Discounts & Taxes': [
      'Rule / Tax Name',
      'Rule Type',
      'Percentage',
      'Fixed Amount',
      'Start Date',
      'End Date',
      'Description',
      'Status'
    ],
    'Appointments & Reminders': [
      'Title',
      'Customer / Person Name',
      'Mobile Number',
      'Appointment Date',
      'Appointment Time',
      'Location',
      'Reminder Details',
      'Notes'
    ],
    'Customer Loyalty': [
      'Customer Name',
      'Mobile Number',
      'Loyalty Points',
      'Points Earned',
      'Points Redeemed',
      'Reward Details',
      'Expiry Date',
      'Notes'
    ],
    'Accounting & Cashbook': [
      'Transaction Title',
      'Transaction Type',
      'Date',
      'Cash In',
      'Cash Out',
      'Payment Method',
      'Account Name',
      'Description'
    ],
    'Bank & Cash Accounts': [
      'Account Name',
      'Bank Name',
      'Account Type',
      'Account Number / IBAN',
      'Opening Balance',
      'Current Balance',
      'Branch Name',
      'Notes'
    ],
    'Online Store / Website': [
      'Store Name',
      'Website Address',
      'Product / Order',
      'Customer Name',
      'Mobile Number',
      'Order Date',
      'Order Amount',
      'Status',
      'Notes'
    ],
    'Settings': ['Setting Name', 'Setting Value', 'Description'],
    'Security & Permissions': [
      'User Name',
      'Role',
      'Permission Details',
      'Security Setting',
      'Description'
    ],
    'Languages': [
      'Language Name',
      'Language Code',
      'Text Direction',
      'Status',
      'Notes'
    ],
    'Backup & Restore': [
      'Backup Title',
      'Backup Date',
      'Backup Type',
      'File Name',
      'Description'
    ],
    'Packages & Subscription': [
      'Package Name',
      'Subscription Type',
      'Start Date',
      'Expiry Date',
      'Amount',
      'Payment Reference',
      'Notes'
    ],
    'Support': [
      'Complaint / Request Title',
      'Customer Name',
      'Mobile Number',
      'Issue Type',
      'Date',
      'Description',
      'Resolution',
      'Status'
    ],
    'History & Records': [
      'Record Title',
      'Record Type',
      'Reference Number',
      'Record Date',
      'Description',
      'Notes'
    ],
    'Activity History': [
      'Activity Title',
      'User Name',
      'Activity Type',
      'Activity Date',
      'Description'
    ],
    'Customer Notifications': [
      'Notification Title',
      'Customer Name',
      'Mobile Number',
      'Message',
      'Notification Date',
      'Notification Type',
      'Status'
    ],
  };

  List<String> get fields =>
      moduleFields[widget.moduleName] ??
      ['Title', 'Date', 'Description', 'Amount', 'Notes'];

  String get moduleKey => widget.moduleName;

  @override
  void initState() {
    super.initState();
    for (final field in fields) {
      controllers[field] = TextEditingController();
    }
    loadRecords();
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> loadRecords() async {
    setState(() => loading = true);
    try {
      List<Map<String, dynamic>> result;

      if (widget.moduleName == 'Expenses') {
        final dedicated = await AppDatabase.instance.getExpenses();
        final legacy = await AppDatabase.instance.getModuleRecords(moduleKey);

        final expenseRecords = dedicated.map((row) {
          final data = <String, dynamic>{
            'Expense Title': row['title'] ?? row['category'] ?? '',
            'Category': row['category'] ?? '',
            'Expense Date': row['expense_date'] ?? '',
            'Amount': row['amount'] ?? 0,
            'Payment Method': row['payment_method'] ?? '',
            'Paid To': row['paid_to'] ?? '',
            'Reference Number': row['reference_number'] ?? '',
            'Description': row['description'] ?? '',
          };

          return <String, dynamic>{
            'id': row['id'],
            'title': row['title'] ?? row['category'] ?? 'Expense',
            'amount': row['amount'] ?? 0,
            'status': 'Saved',
            'form_data': jsonEncode(data),
            '_storage': 'expenses',
          };
        }).toList();

        final legacyRecords = legacy.map((row) {
          return <String, dynamic>{
            ...row,
            '_storage': 'module_records',
          };
        }).toList();

        result = [...expenseRecords, ...legacyRecords];
      } else {
        result = await AppDatabase.instance.getModuleRecords(moduleKey);
      }

      if (!mounted) return;
      setState(() {
        records = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('Records could not be loaded: $e');
    }
  }

  void clearForm() {
    for (final controller in controllers.values) {
      controller.clear();
    }
    setState(() {
      editingId = null;
      editingDedicatedExpense = false;
      status = 'Saved';
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> saveRecord() async {
    if (!_formKey.currentState!.validate()) return;

    final data = <String, dynamic>{};
    for (final entry in controllers.entries) {
      data[entry.key] = entry.value.text.trim();
    }

    final title = controllers[fields.first]!.text.trim();

    double amount = 0;
    for (final entry in data.entries) {
      final key = entry.key.toLowerCase();
      if (key.contains('amount') ||
          key.contains('salary') ||
          key.contains('balance') ||
          key.contains('profit') ||
          key.contains('loss') ||
          key.contains('cash in') ||
          key.contains('cash out')) {
        final value = double.tryParse(
          entry.value.toString().replaceAll(',', ''),
        );
        if (value != null) {
          amount = value;
          break;
        }
      }
    }

    final date = data.entries
        .firstWhere(
          (e) => e.key.toLowerCase().contains('date'),
          orElse: () => const MapEntry('', ''),
        )
        .value
        .toString();

    try {
      if (widget.moduleName == 'Expenses') {
        final category = data['Category']?.toString().trim() ?? '';
        final expenseAmount = double.tryParse(
              (data['Amount'] ?? '').toString().replaceAll(',', ''),
            ) ??
            0;
        final expenseDate = data['Expense Date']?.toString().trim() ?? '';

        if (category.isEmpty) {
          showMessage('Expense category zaroori hai.');
          return;
        }
        if (!expenseAmount.isFinite || expenseAmount <= 0) {
          showMessage('Please enter a valid expense amount.');
          return;
        }

        final values = {
          'category': category,
          'title': data['Expense Title']?.toString(),
          'amount': expenseAmount,
          'expenseDate': expenseDate.isEmpty
              ? DateTime.now().toIso8601String().substring(0, 10)
              : expenseDate,
          'description': data['Description']?.toString(),
          'paymentMethod': data['Payment Method']?.toString(),
          'paidTo': data['Paid To']?.toString(),
          'referenceNumber': data['Reference Number']?.toString(),
        };

        if (editingId == null) {
          await AppDatabase.instance.saveExpense(
            category: values['category'] as String,
            title: values['title'] as String?,
            amount: values['amount'] as double,
            expenseDate: values['expenseDate'] as String,
            description: values['description'] as String?,
            paymentMethod: values['paymentMethod'] as String?,
            paidTo: values['paidTo'] as String?,
            referenceNumber: values['referenceNumber'] as String?,
          );
          showMessage('Expense saved successfully.');
        } else if (editingDedicatedExpense) {
          await AppDatabase.instance.updateExpense(
            id: editingId!,
            category: values['category'] as String,
            title: values['title'] as String?,
            amount: values['amount'] as double,
            expenseDate: values['expenseDate'] as String,
            description: values['description'] as String?,
            paymentMethod: values['paymentMethod'] as String?,
            paidTo: values['paidTo'] as String?,
            referenceNumber: values['referenceNumber'] as String?,
          );
          showMessage('Expense updated successfully.');
        } else {
          await AppDatabase.instance.updateModuleRecord(
            id: editingId!,
            moduleKey: moduleKey,
            title: title,
            formData: data,
            amount: amount,
            status: status,
            recordDate: date.isEmpty ? DateTime.now().toIso8601String() : date,
          );
          showMessage('Previous expense record updated successfully.');
        }
      } else if (editingId == null) {
        await AppDatabase.instance.saveModuleRecord(
          moduleKey: moduleKey,
          title: title,
          formData: data,
          amount: amount,
          status: status,
          recordDate: date.isEmpty ? DateTime.now().toIso8601String() : date,
        );
        showMessage('Record saved successfully.');
      } else {
        await AppDatabase.instance.updateModuleRecord(
          id: editingId!,
          moduleKey: moduleKey,
          title: title,
          formData: data,
          amount: amount,
          status: status,
          recordDate: date.isEmpty ? DateTime.now().toIso8601String() : date,
        );
        showMessage('Record updated successfully.');
      }

      clearForm();
      await loadRecords();
    } catch (e) {
      showMessage('Could not save: $e');
    }
  }

  void editRecord(Map<String, dynamic> record) {
    try {
      final decoded = jsonDecode(record['form_data'] as String);
      final data = Map<String, dynamic>.from(decoded as Map);

      for (final field in fields) {
        controllers[field]!.text = data[field]?.toString() ?? '';
      }

      setState(() {
        editingId = record['id'] as int;
        editingDedicatedExpense = record['_storage'] == 'expenses';
        status = record['status']?.toString() ?? 'Saved';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Record edit mode mein hai.')),
      );
    } catch (e) {
      showMessage('Could not open record: $e');
    }
  }

  Future<void> deleteRecord(Map<String, dynamic> record) async {
    final id = record['id'] as int;
    final isDedicatedExpense =
        widget.moduleName == 'Expenses' && record['_storage'] == 'expenses';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text('Kya aap ye record delete karna chahte hain?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (isDedicatedExpense) {
      await AppDatabase.instance.deleteExpense(id);
    } else {
      await AppDatabase.instance.deleteModuleRecord(id);
    }

    if (editingId == id && editingDedicatedExpense == isDedicatedExpense) {
      clearForm();
    }
    await loadRecords();
    showMessage('Record deleted successfully.');
  }

  @override
  Widget build(BuildContext context) {
    const grey = Colors.blueGrey;
    final inputFields = fields;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.moduleName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Records',
            onPressed: loadRecords,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F2F4),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(widget.icon, size: 27, color: grey.shade700),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        editingId == null ? 'Manual Entry' : 'Edit Entry',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF20252B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        editingId == null
                            ? 'Enter details below to save a new record'
                            : 'Update the details and save your changes',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (editingId != null)
                  IconButton(
                    tooltip: 'Cancel Edit',
                    onPressed: clearForm,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.edit_note_rounded,
                          color: grey.shade700, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Entry Information',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Complete the required information',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (int i = 0; i < inputFields.length; i++) ...[
                    Text(
                      inputFields[i],
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF454B52),
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: controllers[inputFields[i]],
                      readOnly: inputFields[i].toLowerCase().contains('date'),
                      onTap: inputFields[i].toLowerCase().contains('date')
                          ? () => pickDate(inputFields[i])
                          : null,
                      keyboardType: inputFields[i]
                                  .toLowerCase()
                                  .contains('amount') ||
                              inputFields[i]
                                  .toLowerCase()
                                  .contains('quantity') ||
                              inputFields[i].toLowerCase().contains('salary') ||
                              inputFields[i]
                                  .toLowerCase()
                                  .contains('balance') ||
                              inputFields[i].toLowerCase().contains('points') ||
                              inputFields[i]
                                  .toLowerCase()
                                  .contains('percentage')
                          ? const TextInputType.numberWithOptions(
                              decimal: true,
                            )
                          : TextInputType.text,
                      maxLines: inputFields[i].toLowerCase().contains(
                                    'description',
                                  ) ||
                              inputFields[i].toLowerCase().contains(
                                    'notes',
                                  ) ||
                              inputFields[i].toLowerCase().contains(
                                    'address',
                                  ) ||
                              inputFields[i].toLowerCase().contains(
                                    'message',
                                  )
                          ? 3
                          : 1,
                      validator: i == 0
                          ? (value) => value == null || value.trim().isEmpty
                              ? '${inputFields[i]} zaroori hai'
                              : null
                          : null,
                      decoration: InputDecoration(
                        hintText: 'Enter ${inputFields[i].toLowerCase()}',
                        hintStyle: TextStyle(
                          color: Colors.blueGrey.shade300,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFAFBFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        prefixIcon: Icon(
                          inputFields[i].toLowerCase().contains('date')
                              ? Icons.calendar_today_outlined
                              : inputFields[i].toLowerCase().contains(
                                            'amount',
                                          ) ||
                                      inputFields[i].toLowerCase().contains(
                                            'salary',
                                          )
                                  ? Icons.currency_rupee_rounded
                                  : Icons.edit_outlined,
                          size: 19,
                          color: Colors.blueGrey.shade400,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: Color(0xFFE1E5E9)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: Color(0xFFE1E5E9)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: grey.shade500,
                            width: 1.4,
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                  ],
                  const SizedBox(height: 2),
                  const Text(
                    'Record Status',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF454B52),
                    ),
                  ),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFFAFBFC),
                      prefixIcon: Icon(
                        Icons.flag_outlined,
                        color: Colors.blueGrey.shade400,
                        size: 19,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE1E5E9)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE1E5E9)),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Saved', child: Text('Saved')),
                      DropdownMenuItem(
                          value: 'Pending', child: Text('Pending')),
                      DropdownMenuItem(
                          value: 'Completed', child: Text('Completed')),
                      DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                      DropdownMenuItem(
                          value: 'Cancelled', child: Text('Cancelled')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => status = value);
                      }
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF45545F),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(49),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: saveRecord,
                          icon: const Icon(Icons.save_rounded, size: 19),
                          label: Text(
                            editingId == null ? 'Save Entry' : 'Update Entry',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.blueGrey.shade700,
                            minimumSize: const Size.fromHeight(49),
                            side: const BorderSide(color: Color(0xFFD5DADF)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: clearForm,
                          icon: const Icon(Icons.restart_alt_rounded, size: 19),
                          label: const Text('Reset'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Saved Records',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF20252B),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EDF0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredRecords.length} / ${records.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: grey.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          TextField(
            onChanged: (value) => setState(() => recordSearch = value),
            decoration: InputDecoration(
              hintText: 'Search name, mobile, reference or status...',
              hintStyle: TextStyle(
                color: Colors.blueGrey.shade300,
                fontSize: 12,
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFE1E5E9)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFE1E5E9)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(25),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredRecords.isEmpty)
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined,
                      size: 35, color: Colors.blueGrey.shade300),
                  const SizedBox(height: 8),
                  const Text(
                    'No records available yet',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your saved entries will appear here',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filteredRecords.map((record) {
              final title = record['title']?.toString() ?? 'Record';
              final recordStatus = record['status']?.toString() ?? 'Saved';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  leading: Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2F4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.icon, color: grey.shade700, size: 21),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      recordSummary(record),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: Colors.blueGrey.shade500,
                      ),
                    ),
                  ),
                  onTap: () => editRecord(record),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F2F4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          recordStatus,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      IconButton(
                        tooltip: 'Delete',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.blueGrey,
                          size: 20,
                        ),
                        onPressed: () => deleteRecord(record),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
