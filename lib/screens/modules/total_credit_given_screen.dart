import 'package:flutter/material.dart';

class TotalCreditGivenScreen extends StatelessWidget {
  const TotalCreditGivenScreen({super.key});

  static const ink = Color(0xFF203047);
  static const pale = Color(0xFFF5F9FC);
  static const blue = Color(0xFF38BDF8);

  static const sections = <_CreditSection>[
    _CreditSection('Customer Information', Icons.person_rounded,
        Color(0xFFEDE9FE), Color(0xFF8B72D9), [
      'Customer ID / Account Code',
      'Full Name',
      'Company / Business Name',
      'Contact Person',
      'Primary Mobile',
      'WhatsApp',
      'Email Address',
      'Address',
      'City / Area',
      'Customer Category',
      'Customer Type',
      'CNIC / NTN (Optional)',
      'Opening Balance',
      'Credit Account Status',
      'Total Outstanding',
      'Credit Purpose',
    ]),
    _CreditSection('Credit Entry & Invoice', Icons.receipt_long_rounded,
        Color(0xFFDBEAFE), Color(0xFF4B94DF), [
      'Credit Description / Purpose',
      'Items / Products',
      'Quantity',
      'Unit Price',
      'Discount',
      'Tax',
      'Net Invoice Amount',
      'Invoice / Document Attachments',
    ]),
    _CreditSection('Credit Limit & Payment Plan', Icons.payments_rounded,
        Color(0xFFDCFCE7), Color(0xFF22A06B), [
      'Credit Limit',
      'Available Credit',
      'Payment Schedule',
      'Installment Plan',
      'Interest Charges',
      'Late Charges',
    ]),
    _CreditSection('Approval & Security', Icons.verified_user_rounded,
        Color(0xFFFFEDD5), Color(0xFFF08A35), [
      'Security / Guarantee Details',
      'Guarantor Name',
      'Guarantor Contact',
      'Approved By',
      'Approval Date',
      'Credit Status',
      'Recovery Notes',
    ]),
    _CreditSection('Customer History & Risk', Icons.analytics_rounded,
        Color(0xFFFCE7F3), Color(0xFFD66B9C), [
      'Total Credit Transactions',
      'Total Payments',
      'Late Payments',
      'Overdue Amount',
      'Days Overdue',
      'Previous Credit History',
      'Average Payment Delay',
      'Risk Status',
      'Review Date',
      'Internal Remarks',
    ]),
    _CreditSection('Documents, Audit & Reports', Icons.folder_copy_rounded,
        Color(0xFFCCFBF1), Color(0xFF25A69A), [
      'Created Date & Time',
      'Last Updated By',
      'Last Updated Date',
      'Approved By',
      'Activity / Change History',
      'Customer Documents',
      'Invoice Attachments',
      'Print Voucher',
      'Download PDF',
      'Share Statement',
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        title: const Text('Total Credit Given',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: blue.withValues(alpha: 0.18)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x223B82F6),
                    blurRadius: 12,
                    offset: Offset(0, 5)),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.account_balance_wallet_rounded,
                      color: Colors.white, size: 19),
                  SizedBox(width: 8),
                  Text('CUSTOMER CREDIT OVERVIEW',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w800)),
                ]),
                SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _Summary('Total Credit', 'PKR 0.00')),
                  Expanded(child: _Summary('Recovered', 'PKR 0.00')),
                  Expanded(child: _Summary('Outstanding', 'PKR 0.00')),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('CREDIT MANAGEMENT',
              style: TextStyle(
                  color: ink, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 4),
          const Text('Manage customer credit, approvals and recovery',
              style: TextStyle(color: Color(0xFF718096), fontSize: 11)),
          const SizedBox(height: 13),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sections.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final s = sections[index];
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _CreditWorkspace(section: s),
                    )),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x08000000),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      )
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: s.bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(s.icon, color: s.color, size: 24),
                      ),
                      const SizedBox(height: 8),
                      Text(s.title,
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CreditWorkspace extends StatelessWidget {
  final _CreditSection section;
  const _CreditWorkspace({required this.section});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TotalCreditGivenScreen.pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: TotalCreditGivenScreen.ink,
        elevation: 0,
        title: Text(section.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 8,
                    offset: Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: section.bg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(section.icon, color: section.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(section.title,
                          style: const TextStyle(
                              color: TotalCreditGivenScreen.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.bold))),
                ]),
                const SizedBox(height: 17),
                Container(
                  height: 1,
                  color: const Color(0xFFEAF0F6),
                ),
                const SizedBox(height: 15),
                for (final field in section.fields) ...[
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: field,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 11),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final String label, amount;
  const _Summary(this.label, this.amount);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 2,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          Text(amount,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
        ],
      );
}

class _CreditSection {
  final String title;
  final IconData icon;
  final Color bg, color;
  final List<String> fields;
  const _CreditSection(this.title, this.icon, this.bg, this.color, this.fields);
}
