import 'package:flutter/material.dart';

class GivenNewUdhaarScreen extends StatelessWidget {
  const GivenNewUdhaarScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _UdhaarFormScreen(isRecovery: false);
}

class ReceiveRecoveryScreen extends StatelessWidget {
  const ReceiveRecoveryScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _UdhaarFormScreen(isRecovery: true);
}

class _UdhaarFormScreen extends StatefulWidget {
  final bool isRecovery;

  const _UdhaarFormScreen({super.key, required this.isRecovery});

  @override
  State<_UdhaarFormScreen> createState() => _UdhaarFormScreenState();
}

class _UdhaarFormScreenState extends State<_UdhaarFormScreen> {
  static const page = Color(0xFFEFF9FC);
  static const primary = Color(0xFF159AB0);
  static const deepText = Color(0xFF18536A);
  static const secondary = Color(0xFF587987);
  static const border = Color(0xFFD5EAF0);

  final _formKey = GlobalKey<FormState>();
  String? _selectedCustomer;
  String? _selectedInvoice;

  Future<String?> _showRecordSelector(String title) async {
    final searchController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(title,
            style:
                const TextStyle(color: deepText, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Search...',
                  prefixIcon: const Icon(Icons.search, color: primary),
                  filled: true,
                  fillColor: page,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: const BorderSide(color: border),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Icon(Icons.inbox_outlined, size: 34, color: secondary),
              const SizedBox(height: 8),
              const Text('No records available',
                  style:
                      TextStyle(color: deepText, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _recordSelector({
    required String title,
    required String hint,
    required String? value,
    required VoidCallback onTap,
    IconData icon = Icons.search,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FCFD),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(value ?? hint,
                        style: TextStyle(
                            color: value == null ? Colors.grey : deepText,
                            fontSize: 13)),
                  ),
                  Icon(icon, color: primary, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(String title, String amount, {bool highlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFFE0F5F7) : const Color(0xFFF8FCFD),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: highlight ? primary : border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: secondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount,
                  style: TextStyle(
                      color: highlight ? primary : deepText,
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  static const paymentMethods = [
    'Bank',
    'Bank Transfer',
    'Raast',
    'JazzCash',
    'Easypaisa',
    'SadaPay',
    'NayaPay',
    'UPI',
    'Google Pay',
    'PhonePe',
    'Paytm',
    'BHIM',
    'IMPS',
    'NEFT',
    'RTGS',
    'ACH',
    'Zelle',
    'Venmo',
    'PayPal',
    'Cash App',
    'Wire Transfer',
    'Faster Payments',
    'BACS',
    'CHAPS',
    'mada',
    'STC Pay',
    'SWIFT',
    'Wise',
    'Payoneer',
    'Cheque',
    'Debit Card',
    'Credit Card',
    'Indian Bank',
    'Direct Deposit',
    'Other / Custom',
  ];

  Future<String?> _choosePaymentMethod(
      BuildContext context, String current) async {
    final search = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refresh) {
            final filtered = paymentMethods
                .where(
                    (m) => m.toLowerCase().contains(search.text.toLowerCase()))
                .toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Select Payment Method',
                  style: TextStyle(color: deepText)),
              content: SizedBox(
                width: double.maxFinite,
                height: 390,
                child: Column(
                  children: [
                    TextField(
                      controller: search,
                      onChanged: (_) => refresh(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search payment method...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: page,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final method = filtered[index];
                          return ListTile(
                            dense: true,
                            title: Text(method,
                                style: const TextStyle(color: deepText)),
                            trailing: method == current
                                ? const Icon(Icons.check_circle, color: primary)
                                : null,
                            onTap: () => Navigator.pop(dialogContext, method),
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
                  child: const Text('Cancel'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showTransactionDetails() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _TransactionDetailsSheet(
          chooseMethod: (current) =>
              _choosePaymentMethod(sheetContext, current),
        );
      },
    );
  }

  Widget _field(String label,
      {String hint = 'Enter here',
      TextInputType keyboard = TextInputType.text,
      int lines = 1,
      bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            keyboardType: keyboard,
            maxLines: lines,
            validator: required
                ? (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null
                : null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
              filled: true,
              fillColor: const Color(0xFFF9FCFD),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: primary, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: primary, size: 19),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    color: deepText,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _transactionButton() {
    return OutlinedButton.icon(
      onPressed: _showTransactionDetails,
      icon: const Icon(Icons.account_balance_wallet_outlined),
      label: const Text('Transaction Details'),
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: primary),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _saveEntry() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Details validated successfully.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recovery = widget.isRecovery;
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deepText,
        elevation: 0,
        title: Text(recovery ? 'Receive Recovery' : 'Give New Udhaar',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFDDF5F8), Colors.white],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Row(children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFD1F0F2),
                  child: Icon(Icons.handshake_rounded, color: primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recovery ? 'Recovery Entry' : 'New Udhaar Entry',
                          style: const TextStyle(
                              color: deepText,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      const Text('Customer credit management',
                          style: TextStyle(color: secondary, fontSize: 11)),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            _section('Customer Information', Icons.person_outline, [
              _field('Customer / Party Name', required: true),
              _field('Mobile Number',
                  keyboard: TextInputType.phone, required: true),
              _field('WhatsApp Number', keyboard: TextInputType.phone),
              _field('Email Address', keyboard: TextInputType.emailAddress),
              _field('Business / Shop Name'),
              _field('Business Registration Number'),
              _field('NTN / Tax Number'),
              _field('Complete Address', lines: 2),
            ]),
            if (recovery)
              _section('Outstanding Udhaar', Icons.receipt_long, [
                _recordSelector(
                  title: 'Select Customer / Party',
                  hint: 'Search or select customer',
                  value: _selectedCustomer,
                  onTap: () async {
                    final result =
                        await _showRecordSelector('Select Customer / Party');
                    if (result != null) {
                      setState(() => _selectedCustomer = result);
                    }
                  },
                ),
                _recordSelector(
                  title: 'Select Outstanding Invoice',
                  hint: 'Select customer invoice',
                  value: _selectedInvoice,
                  icon: Icons.receipt_long_outlined,
                  onTap: () async {
                    final result =
                        await _showRecordSelector('Select Outstanding Invoice');
                    if (result != null) {
                      setState(() => _selectedInvoice = result);
                    }
                  },
                ),
                const SizedBox(height: 2),
                const Text('Outstanding Balance Summary',
                    style: TextStyle(
                        color: deepText,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _balanceCard('Total Udhaar', 'Rs. 0.00'),
                    const SizedBox(width: 8),
                    _balanceCard('Previous Recovery', 'Rs. 0.00'),
                    const SizedBox(width: 8),
                    _balanceCard('Remaining Balance', 'Rs. 0.00',
                        highlight: true),
                  ],
                ),
              ]),
            _section(
              recovery ? 'Recovery Details' : 'Udhaar Details',
              recovery ? Icons.payments_outlined : Icons.credit_score,
              [
                _field(recovery ? 'Recovery Amount' : 'Udhaar Amount',
                    hint: 'Rs. 0.00',
                    keyboard: TextInputType.number,
                    required: true),
                _field(recovery ? 'Recovery Date' : 'Udhaar Date',
                    hint: 'DD / MM / YYYY'),
                if (recovery)
                  _field('Next Due Date', hint: 'DD / MM / YYYY')
                else
                  _field('Due Date', hint: 'DD / MM / YYYY'),
                _field('Description / Remarks', lines: 3),
                _transactionButton(),
              ],
            ),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.maybePop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: secondary,
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saveEntry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                  ),
                  child: Text(recovery ? 'Save Recovery' : 'Save Udhaar'),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            const Center(
              child: Text('OmniBizCRM  ·  SMART BUSINESS MANAGEMENT',
                  style: TextStyle(
                      color: secondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _TransactionDetailsSheet extends StatefulWidget {
  final Future<String?> Function(String current) chooseMethod;

  const _TransactionDetailsSheet({required this.chooseMethod});

  @override
  State<_TransactionDetailsSheet> createState() =>
      _TransactionDetailsSheetState();
}

class _TransactionDetailsSheetState extends State<_TransactionDetailsSheet> {
  static const primary = Color(0xFF159AB0);
  static const deepText = Color(0xFF18536A);
  static const border = Color(0xFFD5EAF0);

  String type = 'Cash';
  String method = 'JazzCash';
  DateTime? _paymentDate;

  Widget _dateField() {
    final date = _paymentDate;
    final dateText = date == null
        ? 'DD / MM / YYYY'
        : '${date.day.toString().padLeft(2, '0')} / '
            '${date.month.toString().padLeft(2, '0')} / ${date.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Date',
              style: TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _paymentDate ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _paymentDate = picked);
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FCFD),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(dateText,
                        style: TextStyle(
                            color: date == null ? Colors.grey : deepText,
                            fontSize: 13)),
                  ),
                  const Icon(Icons.calendar_month, color: primary, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget field(String label, String hint) => Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: deepText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            TextField(
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: const Color(0xFFF8FCFD),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: border),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: EdgeInsets.fromLTRB(
            18, 10, 18, MediaQuery.of(context).viewInsets.bottom + 18),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10)),
            ),
            const SizedBox(height: 16),
            const Row(children: [
              Icon(Icons.receipt_long, color: primary),
              SizedBox(width: 9),
              Text('Transaction Details',
                  style: TextStyle(
                      color: deepText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 14),
            ToggleButtons(
              isSelected: [type == 'Cash', type == 'Online'],
              onPressed: (index) =>
                  setState(() => type = index == 0 ? 'Cash' : 'Online'),
              borderRadius: BorderRadius.circular(11),
              selectedColor: Colors.white,
              fillColor: primary,
              color: deepText,
              borderColor: border,
              selectedBorderColor: primary,
              constraints: BoxConstraints(
                  minWidth: (MediaQuery.of(context).size.width - 48) / 2,
                  minHeight: 44),
              children: const [
                Text('Cash'),
                Text('Online'),
              ],
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (type == 'Online') ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: const Text('Payment Method',
                            style: TextStyle(
                                color: deepText,
                                fontWeight: FontWeight.w600,
                                fontSize: 12)),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () async {
                          final result = await widget.chooseMethod(method);
                          if (result != null) setState(() => method = result);
                        },
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 15),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FCFD),
                            border: Border.all(color: primary),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(children: [
                            Expanded(
                                child: Text(method,
                                    style: const TextStyle(color: deepText))),
                            const Icon(Icons.keyboard_arrow_down,
                                color: primary),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (method == 'Other / Custom')
                        field('Custom Payment Method',
                            'Enter payment method name'),
                      if (method == 'Other / Custom')
                        const SizedBox(height: 12),
                      field('Transaction Reference / ID',
                          'Transaction ID / Reference Number'),
                    ],
                    field(type == 'Cash' ? 'Cash Amount' : 'Online Amount',
                        'Rs. 0.00'),
                    _dateField(),
                    field('Remarks', 'Transaction remarks'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: primary, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
