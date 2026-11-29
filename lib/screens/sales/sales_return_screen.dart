import 'package:flutter/material.dart';
import '../../database/app_database.dart';

class SalesReturnScreen extends StatefulWidget {
  const SalesReturnScreen({super.key});

  @override
  State<SalesReturnScreen> createState() => _SalesReturnScreenState();
}

class _SalesReturnScreenState extends State<SalesReturnScreen> {
  final db = AppDatabase.instance;
  final invoiceController = TextEditingController();
  final reasonController = TextEditingController();

  Map<String, dynamic>? sale;
  List<Map<String, dynamic>> items = [];
  final Map<int, TextEditingController> quantities = {};
  final Map<int, String> conditions = {};

  String refundMethod = 'Cash';
  bool loading = false;
  int? draftId;

  int sectionIndex = 0;
  List<Map<String, dynamic>> returnHistory = [];
  bool historyLoading = false;
  String returnSearch = '';
  String returnStatusFilter = 'All';
  String refundStatusFilter = 'All';
  String refundMethodFilter = 'All';
  DateTime? returnDateFrom;
  DateTime? returnDateTo;

  Future<void> loadReturnHistory() async {
    if (mounted) setState(() => historyLoading = true);
    try {
      final result = await db.getSaleReturnHistory();
      if (mounted) setState(() => returnHistory = result);
    } catch (e) {
      message('Return history error: $e');
    } finally {
      if (mounted) setState(() => historyLoading = false);
    }
  }

  Future<void> cancelReturn(int returnId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Return'),
        content: const Text(
          'Are you sure you want to cancel this pending return?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Return'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Return'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await db.cancelSaleReturn(returnId: returnId);
      message('Return cancelled successfully.');
      await loadReturnHistory();
    } catch (e) {
      message('Return could not be cancelled: $e');
    }
  }

  Future<void> approveReturn(int returnId) async {
    try {
      await db.approveSaleReturn(returnId: returnId);
      message('Return approved. Refund is now Processing.');
      await loadReturnHistory();
    } catch (e) {
      message('Return could not be approved: $e');
    }
  }

  Future<void> rejectReturn(int returnId) async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject Return'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Reject Return'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (reason == null) return;

    try {
      await db.rejectSaleReturn(
        returnId: returnId,
        reason: reason,
      );
      message('Return rejected successfully.');
      await loadReturnHistory();
    } catch (e) {
      message('Return could not be rejected: $e');
    }
  }

  Future<void> processRefund(int returnId) async {
    final controller = TextEditingController();
    final reference = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Process Refund'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Payment Transaction ID / Reference',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Complete Refund'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (reference == null || reference.trim().isEmpty) return;

    try {
      await db.processSaleReturnRefund(
        returnId: returnId,
        paymentReference: reference,
      );
      message('Refund completed successfully.');
      await loadReturnHistory();
    } catch (e) {
      message('Refund could not be completed: $e');
    }
  }

  void showReturnDetails(Map<String, dynamic> item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${item['return_number'] ?? 'Return Details'}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Invoice: ${item['bill_number'] ?? '-'}'),
              Text('Customer: ${item['customer_name'] ?? '-'}'),
              Text('Date: ${item['return_date'] ?? '-'}'),
              Text('Return Amount: Rs. ${item['total_amount'] ?? 0}'),
              Text('Return Status: ${item['status'] ?? '-'}'),
              Text('Refund Method: ${item['refund_method'] ?? '-'}'),
              Text('Refund Status: ${item['refund_status'] ?? '-'}'),
              Text('Reason: ${item['reason'] ?? '-'}'),
              Text('Refund ID: ${item['refund_id'] ?? '-'}'),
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

  Widget _buildManagementSection() {
    final titles = {
      1: 'Return Reports',
      2: 'Refund Management',
      3: 'Return History',
    };
    final title = titles[sectionIndex] ?? 'Return Reports';

    final rows = returnHistory.where((item) {
      final query = returnSearch.trim().toLowerCase();
      final searchable = [
        item['return_number'],
        item['bill_number'],
        item['customer_name'],
      ].map((value) => (value ?? '').toString().toLowerCase()).join(' ');

      final returnStatus = (item['status'] ?? '').toString().toLowerCase();
      final refundStatus =
          (item['refund_status'] ?? '').toString().toLowerCase();
      final refundMethod =
          (item['refund_method'] ?? '').toString().toLowerCase();

      final matchesSearch = query.isEmpty || searchable.contains(query);
      final matchesReturnStatus = returnStatusFilter == 'All' ||
          returnStatus == returnStatusFilter.toLowerCase();
      final matchesRefundStatus = refundStatusFilter == 'All' ||
          refundStatus == refundStatusFilter.toLowerCase();

      final matchesRefundMethod = refundMethodFilter == 'All' ||
          refundMethod == refundMethodFilter.toLowerCase();
      final rawReturnDate = DateTime.tryParse(
        (item['return_date'] ?? '').toString(),
      );
      final returnDate = rawReturnDate == null
          ? null
          : DateTime(
              rawReturnDate.year, rawReturnDate.month, rawReturnDate.day);
      final matchesFromDate = returnDateFrom == null ||
          (returnDate != null &&
              !returnDate.isBefore(DateTime(
                returnDateFrom!.year,
                returnDateFrom!.month,
                returnDateFrom!.day,
              )));
      final matchesToDate = returnDateTo == null ||
          (returnDate != null &&
              !returnDate.isAfter(DateTime(
                returnDateTo!.year,
                returnDateTo!.month,
                returnDateTo!.day,
              )));
      return matchesSearch &&
          matchesReturnStatus &&
          matchesRefundStatus &&
          matchesRefundMethod &&
          matchesFromDate &&
          matchesToDate;
    }).toList();

    final totalRefund = returnHistory.fold<double>(
      0,
      (sum, item) {
        final status = (item['refund_status'] ?? '').toString().toLowerCase();
        final amount = (item['refund_amount'] as num?)?.toDouble() ?? 0;
        return sum + (status == 'completed' ? amount : 0);
      },
    );
    final pendingRefunds = returnHistory
        .where(
          (item) =>
              (item['refund_status'] ?? '').toString().toLowerCase() ==
              'pending',
        )
        .length;
    final returnedItems = returnHistory.fold<double>(
      0,
      (sum, item) => sum + ((item['returned_items'] as num?)?.toDouble() ?? 0),
    );

    return RefreshIndicator(
      onRefresh: loadReturnHistory,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search Return / Invoice / Customer',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) => setState(() => returnSearch = value),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: returnStatusFilter,
            decoration: const InputDecoration(
              labelText: 'Return Status',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: const [
              DropdownMenuItem(
                  value: 'All', child: Text('All Return Statuses')),
              DropdownMenuItem(value: 'Pending', child: Text('Pending')),
              DropdownMenuItem(value: 'Approved', child: Text('Approved')),
              DropdownMenuItem(value: 'Rejected', child: Text('Rejected')),
              DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => returnStatusFilter = value);
              }
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: refundStatusFilter,
            decoration: const InputDecoration(
              labelText: 'Refund Status',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: const [
              DropdownMenuItem(
                  value: 'All', child: Text('All Refund Statuses')),
              DropdownMenuItem(value: 'Pending', child: Text('Pending')),
              DropdownMenuItem(value: 'Processing', child: Text('Processing')),
              DropdownMenuItem(
                value: 'Partially Refunded',
                child: Text('Partially Refunded'),
              ),
              DropdownMenuItem(value: 'Completed', child: Text('Completed')),
              DropdownMenuItem(value: 'Rejected', child: Text('Rejected')),
              DropdownMenuItem(value: 'Failed', child: Text('Failed')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => refundStatusFilter = value);
              }
            },
          ),
          DropdownButtonFormField<String>(
            initialValue: refundMethodFilter,
            decoration: const InputDecoration(
              labelText: 'Refund Method',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All Refund Methods')),
              DropdownMenuItem(value: 'Cash', child: Text('Cash')),
              DropdownMenuItem(
                  value: 'Bank Transfer', child: Text('Bank Transfer')),
              DropdownMenuItem(value: 'Raast', child: Text('Raast')),
              DropdownMenuItem(value: 'JazzCash', child: Text('JazzCash')),
              DropdownMenuItem(value: 'Easypaisa', child: Text('Easypaisa')),
              DropdownMenuItem(value: 'Card', child: Text('Card')),
              DropdownMenuItem(
                value: 'Customer Account Credit',
                child: Text('Customer Account Credit'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => refundMethodFilter = value);
              }
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: returnDateFrom ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() => returnDateFrom = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(returnDateFrom == null
                      ? 'From Date'
                      : '${returnDateFrom!.day}/${returnDateFrom!.month}/${returnDateFrom!.year}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          returnDateTo ?? returnDateFrom ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() => returnDateTo = picked);
                    }
                  },
                  icon: const Icon(Icons.event),
                  label: Text(returnDateTo == null
                      ? 'To Date'
                      : '${returnDateTo!.day}/${returnDateTo!.month}/${returnDateTo!.year}'),
                ),
              ),
              IconButton(
                tooltip: 'Clear dates',
                onPressed: returnDateFrom == null && returnDateTo == null
                    ? null
                    : () => setState(() {
                          returnDateFrom = null;
                          returnDateTo = null;
                        }),
                icon: const Icon(Icons.clear),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          if (sectionIndex != 3)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.35,
              children: [
                _summaryCard(
                  'Total Returns',
                  '${returnHistory.length}',
                  Icons.assignment_return_outlined,
                  const Color(0xFFE8F1FF),
                  const Color(0xFF2563EB),
                  const Color(0xFF174EA6),
                ),
                _summaryCard(
                  'Total Refund',
                  'Rs. ${totalRefund.toStringAsFixed(0)}',
                  Icons.account_balance_wallet_outlined,
                  const Color(0xFFE5F7ED),
                  const Color(0xFF159447),
                  const Color(0xFF13763A),
                ),
                _summaryCard(
                  'Pending Refunds',
                  '$pendingRefunds',
                  Icons.schedule,
                  const Color(0xFFFFF3DF),
                  const Color(0xFFD97706),
                  const Color(0xFFA65308),
                ),
                _summaryCard(
                  'Returned Items',
                  '${returnedItems.toStringAsFixed(0)}',
                  Icons.inventory_2_outlined,
                  const Color(0xFFF1EAFE),
                  const Color(0xFF7C3AED),
                  const Color(0xFF6426B5),
                ),
              ],
            ),
          const SizedBox(height: 12),
          if (historyLoading)
            const Center(child: CircularProgressIndicator())
          else if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: Text('No return records found.')),
            )
          else
            ...rows.map((item) {
              final returnId = (item['id'] as num).toInt();
              final refundStatus =
                  (item['refund_status'] ?? 'Unknown').toString();
              final returnStatus = (item['status'] ?? 'Unknown').toString();
              final canProcess = returnStatus == 'Approved' &&
                  refundStatus.toLowerCase() == 'processing';

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item['return_number'] ?? 'Return'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('Invoice: ${item['bill_number'] ?? '-'}'),
                      Text('Customer: ${item['customer_name'] ?? '-'}'),
                      Text('Date: ${item['return_date'] ?? '-'}'),
                      if (returnStatus == 'Pending')
                        TextButton.icon(
                          onPressed: () => cancelReturn(returnId),
                          icon: const Icon(Icons.block_outlined),
                          label: const Text('Cancel'),
                        ),
                      Text('Amount: Rs. ${item['total_amount'] ?? 0}'),
                      Text('Return: $returnStatus | Refund: $refundStatus'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => showReturnDetails(item),
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('View'),
                          ),
                          if (returnStatus == 'Pending')
                            FilledButton.icon(
                              onPressed: () => approveReturn(returnId),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Approve'),
                            ),
                          if (returnStatus == 'Pending')
                            OutlinedButton.icon(
                              onPressed: () => rejectReturn(returnId),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Reject'),
                            ),
                          if (canProcess)
                            FilledButton.icon(
                              onPressed: () => processRefund(returnId),
                              icon: const Icon(Icons.payments_outlined),
                              label: const Text('Process Refund'),
                            ),
                        ],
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

  Widget _summaryCard(
    String label,
    String value,
    IconData icon,
    Color backgroundColor,
    Color iconColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    invoiceController.dispose();
    reasonController.dispose();
    for (final c in quantities.values) {
      c.dispose();
    }
    super.dispose();
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> searchInvoice() async {
    final invoice = invoiceController.text.trim();
    if (invoice.isEmpty) {
      message('Please enter the invoice number.');
      return;
    }

    setState(() => loading = true);
    try {
      final result = await db.getSaleForReturn(invoice);
      if (!mounted) return;

      for (final c in quantities.values) {
        c.dispose();
      }
      quantities.clear();
      conditions.clear();

      if (result == null) {
        setState(() {
          sale = null;
          items = [];
        });
        message('Invoice not found.');
        return;
      }

      final loadedItems =
          List<Map<String, dynamic>>.from(result['items'] as List);

      for (final item in loadedItems) {
        final id = (item['id'] as num).toInt();
        quantities[id] = TextEditingController();
        conditions[id] = 'Good';
      }

      setState(() {
        sale = Map<String, dynamic>.from(result['sale'] as Map);
        items = loadedItems;
      });
    } catch (e) {
      message('Invoice search error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Map<String, dynamic> draftData() {
    return {
      'reason': reasonController.text,
      'refund_method': refundMethod,
      'quantities': quantities.map(
        (id, controller) => MapEntry(id.toString(), controller.text),
      ),
      'conditions': conditions.map(
        (id, value) => MapEntry(id.toString(), value),
      ),
    };
  }

  Future<void> saveDraft() async {
    try {
      final result = await db.saveSaleReturnDraft(
        draftId: draftId,
        invoiceNumber: invoiceController.text,
        formData: draftData(),
      );
      draftId = (result['id'] as num).toInt();
      if (mounted) setState(() {});
      message('Draft saved successfully: ${result['draft_number']}');
    } catch (e) {
      message('Draft could not be saved: $e');
    }
  }

  Future<void> openDrafts() async {
    try {
      final drafts = await db.getSaleReturnDrafts();
      if (!mounted) return;

      if (drafts.isEmpty) {
        message('No saved drafts found.');
        return;
      }

      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Saved Return Drafts',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              ...drafts.map((d) => ListTile(
                    leading: const Icon(Icons.drafts_outlined),
                    title: Text('${d['draft_number']}'),
                    subtitle: Text(
                      'Invoice: ${d['invoice_number'] ?? 'Not entered'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        await db.deleteSaleReturnDraft(
                          (d['id'] as num).toInt(),
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (mounted) openDrafts();
                      },
                    ),
                    onTap: () => Navigator.pop(context, d),
                  )),
            ],
          ),
        ),
      );

      if (selected == null || !mounted) return;
      await loadDraft((selected['id'] as num).toInt());
    } catch (e) {
      message('Draft list error: $e');
    }
  }

  Future<void> loadDraft(int id) async {
    try {
      final draft = await db.getSaleReturnDraft(id);
      if (draft == null) {
        message('Draft not found.');
        return;
      }

      final data = Map<String, dynamic>.from(draft['form_data'] as Map);
      draftId = id;
      invoiceController.text = (draft['invoice_number'] ?? '').toString();
      reasonController.text = (data['reason'] ?? '').toString();
      refundMethod = (data['refund_method'] ?? 'Cash').toString();

      final result = await db.getSaleForReturn(invoiceController.text);
      if (result != null) {
        for (final c in quantities.values) {
          c.dispose();
        }
        quantities.clear();
        conditions.clear();

        final loaded = List<Map<String, dynamic>>.from(result['items'] as List);
        final savedQuantities =
            Map<String, dynamic>.from(data['quantities'] ?? {});
        final savedConditions =
            Map<String, dynamic>.from(data['conditions'] ?? {});

        for (final item in loaded) {
          final itemId = (item['id'] as num).toInt();
          quantities[itemId] = TextEditingController(
            text: (savedQuantities[itemId.toString()] ?? '').toString(),
          );
          conditions[itemId] =
              (savedConditions[itemId.toString()] ?? 'Good').toString();
        }

        setState(() {
          sale = Map<String, dynamic>.from(result['sale'] as Map);
          items = loaded;
        });
      } else {
        setState(() {
          sale = null;
          items = [];
        });
      }
      if (mounted) setState(() {});
      message('Draft resumed successfully.');
    } catch (e) {
      message('Draft load error: $e');
    }
  }

  Future<void> submitRequest() async {
    if (sale == null) {
      message('Please search for the original invoice first.');
      return;
    }

    final selectedItems = <Map<String, dynamic>>[];
    for (final item in items) {
      final id = (item['id'] as num).toInt();
      final qty = double.tryParse(quantities[id]?.text.trim() ?? '') ?? 0;
      if (qty <= 0) continue;

      selectedItems.add({
        'sale_item_id': id,
        'return_quantity': qty,
        'item_condition': conditions[id] ?? 'Good',
      });
    }

    if (selectedItems.isEmpty) {
      message('Please enter a return quantity for at least one item.');
      return;
    }

    setState(() => loading = true);
    try {
      final result = await db.createSaleReturnRequest(
        invoiceNumber: invoiceController.text,
        items: selectedItems,
        refundMethod: refundMethod,
        reason: reasonController.text,
      );

      if (draftId != null) {
        await db.deleteSaleReturnDraft(draftId!);
      }

      if (!mounted) return;
      setState(() {
        draftId = null;
        sale = null;
        items = [];
        invoiceController.clear();
        reasonController.clear();
        quantities.clear();
        conditions.clear();
      });

      message(
        'Request Pending Approval: ${result['return_number']} | '
        'Refund: ${result['refund_id']}',
      );
    } catch (e) {
      message('Request could not be submitted: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7, top: 12),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF757575);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Sales Return'),
        actions: [
          IconButton(
            tooltip: 'Saved Drafts',
            onPressed: openDrafts,
            icon: const Icon(Icons.drafts_outlined),
          ),
        ],
      ),
      backgroundColor: Colors.white,
      body: sectionIndex == 0
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Original Sale Invoice',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: invoiceController,
                                decoration: const InputDecoration(
                                  labelText: 'Invoice Number',
                                  hintText: 'OB-000001',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.receipt_long),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: loading ? null : searchInvoice,
                              style:
                                  FilledButton.styleFrom(backgroundColor: teal),
                              child: const Text('Search'),
                            ),
                          ],
                        ),
                        if (sale != null) ...[
                          const Divider(height: 24),
                          Text(
                              'Customer: ${sale!['customer_name'] ?? 'Walk-in'}'),
                          Text('Invoice: ${sale!['bill_number']}'),
                          Text('Sale Total: Rs. ${sale!['total']}'),
                          Text('Paid: Rs. ${sale!['paid']}'),
                          Text('Date: ${sale!['sale_date']}'),
                        ],
                      ],
                    ),
                  ),
                ),
                if (sale != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Return Items',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          ...items.map((item) {
                            final id = (item['id'] as num).toInt();
                            final available =
                                (item['available_return_quantity'] as num)
                                    .toDouble();

                            return Container(
                              margin: const EdgeInsets.only(top: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4FBFD),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFD0D0D0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item['product_name']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'Sold: ${item['quantity']}  |  Already returned: '
                                    '${item['previously_returned_quantity']}  |  '
                                    'Available: $available',
                                  ),
                                  Text('Unit Price: Rs. ${item['price']}'),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: quantities[id],
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Return Quantity',
                                            border: OutlineInputBorder(),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          initialValue: conditions[id],
                                          decoration: const InputDecoration(
                                            labelText: 'Condition',
                                            border: OutlineInputBorder(),
                                            isDense: true,
                                          ),
                                          items: const [
                                            DropdownMenuItem(
                                              value: 'Good',
                                              child: Text('Good / Sellable'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Damaged',
                                              child: Text('Damaged'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Defective',
                                              child: Text('Defective'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Expired',
                                              child: Text('Expired'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Opened/Used',
                                              child: Text('Opened / Used'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Quarantine',
                                              child: Text('Quarantine'),
                                            ),
                                          ],
                                          onChanged: (v) {
                                            if (v != null) {
                                              setState(
                                                  () => conditions[id] = v);
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Refund Details',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          fieldLabel('Refund Method'),
                          DropdownButtonFormField<String>(
                            initialValue: refundMethod,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              'Cash',
                              'Bank Transfer',
                              'Raast',
                              'JazzCash',
                              'EasyPaisa',
                              'Other'
                            ]
                                .map((v) =>
                                    DropdownMenuItem(value: v, child: Text(v)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => refundMethod = v);
                            },
                          ),
                          fieldLabel('Return Reason'),
                          TextField(
                            controller: reasonController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Return ki wajah (optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: loading ? null : saveDraft,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save Draft'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            loading || sale == null ? null : submitRequest,
                        icon: const Icon(Icons.send),
                        label: const Text('Submit Request'),
                        style: FilledButton.styleFrom(backgroundColor: teal),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
            )
          : _buildManagementSection(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: sectionIndex,
        onDestinationSelected: (index) {
          setState(() => sectionIndex = index);
          if (index != 0) loadReturnHistory();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'New Return',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            label: 'Refunds',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
