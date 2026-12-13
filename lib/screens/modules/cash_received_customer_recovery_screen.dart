import 'package:flutter/material.dart';

import '../../database/app_database.dart';

class CashReceivedCustomerRecoveryScreen extends StatefulWidget {
  const CashReceivedCustomerRecoveryScreen({super.key});

  @override
  State<CashReceivedCustomerRecoveryScreen> createState() =>
      _CashReceivedCustomerRecoveryScreenState();
}

class _CashReceivedCustomerRecoveryScreenState
    extends State<CashReceivedCustomerRecoveryScreen> {
  final AppDatabase _db = AppDatabase.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _customers = [];
  Map<int, double> _balances = {};
  bool _loading = true;
  bool _onlyOutstanding = true;
  String? _error;

  static const Color _ink = Color(0xFF173F73);
  static const Color _green = Color(0xFF22A06B);

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _number(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  String _money(double value) => 'Rs. ${value.toStringAsFixed(2)}';

  Future<void> _loadCustomers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final customers = await _db.getCustomers(query: _searchController.text);
      final balances = <int, double>{};
      for (final customer in customers) {
        final id = customer['id'] as int;
        final ledger = await _db.getCustomerLedger(id);
        balances[id] = ledger.isEmpty
            ? _number(customer['opening_balance'])
            : _number(ledger.last['running_balance']);
      }
      if (!mounted) return;
      setState(() {
        _customers = customers;
        _balances = balances;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _receivePayment(Map<String, dynamic> customer) async {
    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    final noteController = TextEditingController();
    String method = 'Cash';
    final formKey = GlobalKey<FormState>();
    final customerId = customer['id'] as int;
    final balance = _balances[customerId] ?? 0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Receive Payment - ${customer['name']}'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current outstanding: ${_money(balance)}',
                        style: const TextStyle(
                            color: _ink, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Received Amount *',
                        prefixText: 'Rs. ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final amount = double.tryParse(value?.trim() ?? '');
                        if (amount == null || !amount.isFinite || amount <= 0) {
                          return 'Enter a valid amount greater than zero';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: method,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        'Cash',
                        'Bank Transfer',
                        'Raast',
                        'JazzCash',
                        'Easypaisa',
                        'Card',
                        'Other',
                      ].map((value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          )).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => method = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Transaction ID / Reference (if applicable)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Remarks (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Payment date and time will be recorded automatically '
                      'using Pakistan time (UTC+5).',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await _db.recordCustomerUdhaarPayment(
          customerId: customerId,
          amount: double.parse(amountController.text.trim()),
          paymentMethod: method,
          referenceNumber: referenceController.text.trim().isEmpty
              ? null
              : referenceController.text.trim(),
          note: noteController.text.trim().isEmpty
              ? null
              : noteController.text.trim(),
        );
        if (!mounted) return;
        _message('Payment saved and customer balance updated.');
        await _loadCustomers();
      } catch (error) {
        if (mounted) _message('Payment could not be saved: $error');
      }
    }

    amountController.dispose();
    referenceController.dispose();
    noteController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outstandingTotal = _balances.values
        .where((value) => value > 0)
        .fold<double>(0, (sum, value) => sum + value);
    final visibleCustomers = _customers.where((customer) {
      final balance = _balances[customer['id'] as int] ?? 0;
      return !_onlyOutstanding || balance > 0;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: const Text('Customer Recovery',
            style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadCustomers,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5EAF2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_rounded,
                      color: _green, size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Total Customer Outstanding',
                        style: TextStyle(
                            color: _ink, fontWeight: FontWeight.w700)),
                  ),
                  Text(_money(outstandingTotal),
                      style: const TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadCustomers(),
              decoration: InputDecoration(
                hintText: 'Search customer name or mobile',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _loadCustomers();
                  },
                  icon: const Icon(Icons.clear_rounded),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SwitchListTile(
            dense: true,
            value: _onlyOutstanding,
            activeColor: _green,
            title: const Text('Show customers with outstanding only',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            onChanged: (value) => setState(() => _onlyOutstanding = value),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text('Could not load customer balances: $_error'),
                        ),
                      )
                    : visibleCustomers.isEmpty
                        ? const Center(
                            child: Text('No matching customer outstanding found.'),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadCustomers,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                              itemCount: visibleCustomers.length,
                              itemBuilder: (context, index) {
                                final customer = visibleCustomers[index];
                                final id = customer['id'] as int;
                                final name =
                                    customer['name']?.toString() ?? 'Customer';
                                final mobile =
                                    customer['mobile']?.toString() ?? '';
                                final balance = _balances[id] ?? 0;
                                return Card(
                                  color: Colors.white,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: const BorderSide(
                                        color: Color(0xFFE5EAF2)),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(11),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor:
                                              const Color(0xFFDCFCE7),
                                          foregroundColor: _green,
                                          child: Text(name.isEmpty
                                              ? 'C'
                                              : name[0].toUpperCase()),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(name,
                                                  style: const TextStyle(
                                                      color: _ink,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              if (mobile.isNotEmpty)
                                                Text(mobile,
                                                    style: const TextStyle(
                                                        fontSize: 11,
                                                        color: Colors.black54)),
                                              const SizedBox(height: 4),
                                              Text(
                                                balance > 0
                                                    ? 'Outstanding: ${_money(balance)}'
                                                    : balance < 0
                                                        ? 'Advance: ${_money(balance.abs())}'
                                                        : 'Settled',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: balance > 0
                                                      ? Colors.deepOrange
                                                      : _green,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (balance > 0)
                                          TextButton(
                                            onPressed: () =>
                                                _receivePayment(customer),
                                            child: const Text('Receive\nPayment',
                                                textAlign: TextAlign.center),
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
