import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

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

  static const Map<String, List<String>> subOptions = {
    'Customer Information': [
      'Customer Profile',
      'Customer Directory',
      'Add New Customer',
      'Contact Details',
      'Business Details',
      'Credit Profile',
      'Customer Search',
      'Customer Documents',
      'Customer History',
    ],
    'Credit Entry & Invoice': [
      'New Credit Entry',
      'Credit Invoice',
      'Credit Sales',
      'Credit Transaction',
      'Credit Adjustment',
      'Credit Note',
      'Invoice History',
      'Credit Entry Register',
      'Sales Return',
    ],
    'Credit Limit & Payment Plan': [
      'Credit Limit Setup',
      'Available Credit',
      'Payment Plan',
      'Installments',
      'Due Date Management',
      'Credit Terms',
      'Limit Increase',
      'Limit Decrease',
      'Customer Exposure',
    ],
    'Approval & Security': [
      'Credit Application',
      'Approval Requests',
      'Credit Approval',
      'Approval Authority',
      'Security Details',
      'Guarantor Details',
      'Document Verification',
      'Approval History',
      'Credit Restrictions',
    ],
    'Customer History & Risk': [
      'Credit Ledger',
      'Credit History',
      'Payment Behaviour',
      'Risk Assessment',
      'Credit Score',
      'Late Payment History',
      'Default History',
      'Risk Category',
      'Blacklist / Whitelist',
    ],
    'Documents, Audit & Reports': [
      'Credit Documents',
      'Customer Statement',
      'Credit Summary',
      'Outstanding Report',
      'Credit Aging Report',
      'Transaction Reports',
      'Recovery Reports',
      'Audit Trail',
      'Export Center',
    ],
  };

  @override
  Widget build(BuildContext context) {
    final options = subOptions[section.title] ?? section.fields;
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
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Icon(section.icon, color: Colors.white, size: 27),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(section.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold))),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('MANAGEMENT OPTIONS',
              style: TextStyle(
                  color: TotalCreditGivenScreen.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, index) {
              final option = options[index];
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => _CreditSubWorkspace(
                            section: section, option: option))),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 5,
                            offset: Offset(0, 2))
                      ]),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                                color: section.bg,
                                borderRadius: BorderRadius.circular(12)),
                            child: Icon(section.icon,
                                color: section.color, size: 23)),
                        const SizedBox(height: 8),
                        Text(option,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: TotalCreditGivenScreen.ink,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ]),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CreditSubWorkspace extends StatefulWidget {
  final _CreditSection section;
  final String option;
  const _CreditSubWorkspace({required this.section, required this.option});

  @override
  State<_CreditSubWorkspace> createState() => _CreditSubWorkspaceState();

  static const Map<String, List<String>> optionFields = {
    'Customer Profile': [
      'Customer ID / Account Code',
      'Full Name',
      'Company / Business Name',
      'Primary Mobile',
      'Email Address',
      'Complete Address'
    ],
    'Customer Directory': [
      'Search Customer',
      'Customer Category',
      'Customer Type',
      'Account Status',
      'City / Area',
      'Registration Date'
    ],
    'Add New Customer': [
      'Customer Name',
      'Business Name',
      'Contact Person',
      'Mobile Number',
      'WhatsApp Number',
      'Email Address'
    ],
    'Contact Details': [
      'Primary Mobile',
      'Alternate Mobile',
      'WhatsApp Number',
      'Email Address',
      'Contact Person',
      'Preferred Contact Method'
    ],
    'Business Details': [
      'Business Name',
      'Business Type',
      'NTN / Registration Number',
      'Business Address',
      'Business Phone',
      'Business Email'
    ],
    'Credit Profile': [
      'Credit Account Status',
      'Credit Purpose',
      'Opening Balance',
      'Credit Limit',
      'Available Credit',
      'Risk Category'
    ],
    'Customer Search': [
      'Customer ID',
      'Customer Name',
      'Mobile Number',
      'Business Name',
      'CNIC / NTN',
      'Account Status'
    ],
    'Customer Documents': [
      'Document Type',
      'Document Number',
      'Issue Date',
      'Expiry Date',
      'Upload Document',
      'Document Remarks'
    ],
    'Customer History': [
      'Customer ID',
      'Credit Transactions',
      'Total Payments',
      'Last Transaction Date',
      'Previous Balance',
      'Internal Remarks'
    ],
    'New Credit Entry': [
      'Customer',
      'Credit Date',
      'Credit Description',
      'Credit Amount',
      'Reference Number',
      'Supporting Document'
    ],
    'Credit Invoice': [
      'Invoice Number',
      'Invoice Date',
      'Customer',
      'Invoice Items',
      'Discount',
      'Net Invoice Amount'
    ],
    'Credit Sales': [
      'Customer',
      'Sale Date',
      'Product / Item',
      'Quantity',
      'Unit Price',
      'Total Sale Amount'
    ],
    'Credit Transaction': [
      'Transaction ID',
      'Customer',
      'Transaction Date',
      'Transaction Type',
      'Amount',
      'Transaction Reference'
    ],
    'Credit Adjustment': [
      'Customer',
      'Adjustment Type',
      'Adjustment Date',
      'Adjustment Amount',
      'Reason',
      'Authorized By'
    ],
    'Credit Note': [
      'Credit Note Number',
      'Customer',
      'Related Invoice',
      'Credit Note Date',
      'Adjustment Amount',
      'Reason'
    ],
    'Invoice History': [
      'Search Invoice',
      'Customer',
      'Invoice Number',
      'From Date',
      'To Date',
      'Invoice Status'
    ],
    'Credit Entry Register': [
      'Entry Number',
      'Customer',
      'Entry Date',
      'Credit Amount',
      'Created By',
      'Entry Status'
    ],
    'Sales Return': [
      'Original Invoice',
      'Customer',
      'Return Date',
      'Returned Items',
      'Return Amount',
      'Return Reason'
    ],
    'Credit Limit Setup': [
      'Customer',
      'Current Credit Limit',
      'New Credit Limit',
      'Effective Date',
      'Review Period',
      'Remarks'
    ],
    'Available Credit': [
      'Customer',
      'Approved Credit Limit',
      'Total Outstanding',
      'Pending Transactions',
      'Available Balance',
      'As Of Date'
    ],
    'Payment Plan': [
      'Customer',
      'Plan Name',
      'Total Payable',
      'Advance Payment',
      'Number of Installments',
      'Plan Start Date'
    ],
    'Installments': [
      'Customer',
      'Installment Number',
      'Installment Amount',
      'Due Date',
      'Paid Amount',
      'Installment Status'
    ],
    'Due Date Management': [
      'Customer',
      'Invoice / Reference',
      'Due Date',
      'Outstanding Amount',
      'Grace Period',
      'Reminder Status'
    ],
    'Credit Terms': [
      'Customer',
      'Credit Period',
      'Payment Terms',
      'Grace Days',
      'Late Fee Policy',
      'Terms Effective Date'
    ],
    'Limit Increase': [
      'Customer',
      'Existing Limit',
      'Requested Limit',
      'Increase Reason',
      'Request Date',
      'Supporting Documents'
    ],
    'Limit Decrease': [
      'Customer',
      'Existing Limit',
      'Proposed Limit',
      'Decrease Reason',
      'Effective Date',
      'Approved By'
    ],
    'Customer Exposure': [
      'Customer',
      'Credit Limit',
      'Outstanding Balance',
      'Pending Credit',
      'Overdue Amount',
      'Total Exposure'
    ],
    'Credit Application': [
      'Applicant Name',
      'Business Name',
      'Requested Credit',
      'Application Date',
      'Purpose',
      'Supporting Documents'
    ],
    'Approval Requests': [
      'Request Number',
      'Customer',
      'Requested Amount',
      'Submitted By',
      'Submission Date',
      'Request Status'
    ],
    'Credit Approval': [
      'Customer',
      'Requested Limit',
      'Approved Limit',
      'Decision',
      'Approved By',
      'Approval Date'
    ],
    'Approval Authority': [
      'Authority Name',
      'Role / Designation',
      'Approval Level',
      'Maximum Approval Limit',
      'Status',
      'Remarks'
    ],
    'Security Details': [
      'Security Type',
      'Security Value',
      'Security Reference',
      'Received Date',
      'Expiry Date',
      'Security Status'
    ],
    'Guarantor Details': [
      'Guarantor Name',
      'CNIC Number',
      'Mobile Number',
      'Address',
      'Relationship',
      'Guarantee Amount'
    ],
    'Document Verification': [
      'Customer',
      'Document Type',
      'Document Number',
      'Verification Status',
      'Verified By',
      'Verification Date'
    ],
    'Approval History': [
      'Request Number',
      'Customer',
      'Decision',
      'Approved By',
      'Decision Date',
      'Approval Remarks'
    ],
    'Credit Restrictions': [
      'Customer',
      'Restriction Type',
      'Restriction Reason',
      'Start Date',
      'End Date',
      'Restriction Status'
    ],
    'Credit Ledger': [
      'Customer',
      'Opening Balance',
      'Credit Entries',
      'Payments Received',
      'Adjustments',
      'Closing Balance'
    ],
    'Credit History': [
      'Customer',
      'Transaction Date',
      'Transaction Type',
      'Credit Amount',
      'Payment Amount',
      'Balance'
    ],
    'Payment Behaviour': [
      'Customer',
      'Payments Due',
      'Payments On Time',
      'Late Payments',
      'Average Delay Days',
      'Behaviour Rating'
    ],
    'Risk Assessment': [
      'Customer',
      'Outstanding Balance',
      'Overdue Days',
      'Payment History',
      'Risk Factors',
      'Risk Decision'
    ],
    'Credit Score': [
      'Customer',
      'Previous Score',
      'Current Score',
      'Payment Record',
      'Exposure Level',
      'Review Date'
    ],
    'Late Payment History': [
      'Customer',
      'Invoice Number',
      'Due Date',
      'Payment Date',
      'Days Late',
      'Late Amount'
    ],
    'Default History': [
      'Customer',
      'Default Date',
      'Default Amount',
      'Recovery Status',
      'Resolution Date',
      'Remarks'
    ],
    'Risk Category': [
      'Customer',
      'Risk Level',
      'Risk Reason',
      'Assigned By',
      'Review Date',
      'Next Review Date'
    ],
    'Blacklist / Whitelist': [
      'Customer',
      'List Type',
      'Reason',
      'Added Date',
      'Authorized By',
      'Current Status'
    ],
    'Credit Documents': [
      'Customer',
      'Document Category',
      'Document Name',
      'Upload Date',
      'Expiry Date',
      'Document Status'
    ],
    'Customer Statement': [
      'Customer',
      'Statement From',
      'Statement To',
      'Opening Balance',
      'Closing Balance',
      'Statement Format'
    ],
    'Credit Summary': [
      'Total Credit',
      'Total Recovered',
      'Total Outstanding',
      'Overdue Amount',
      'Active Accounts',
      'Report Date'
    ],
    'Outstanding Report': [
      'Customer',
      'Invoice Number',
      'Invoice Date',
      'Due Date',
      'Outstanding Amount',
      'Ageing Bucket'
    ],
    'Credit Aging Report': [
      'Customer',
      'Current',
      '1–30 Days',
      '31–60 Days',
      '61–90 Days',
      'Over 90 Days'
    ],
    'Transaction Reports': [
      'From Date',
      'To Date',
      'Customer',
      'Transaction Type',
      'Minimum Amount',
      'Maximum Amount'
    ],
    'Recovery Reports': [
      'Customer',
      'Recovery Period',
      'Opening Outstanding',
      'Amount Recovered',
      'Remaining Balance',
      'Recovery Status'
    ],
    'Audit Trail': [
      'Record Type',
      'Record ID',
      'Action',
      'Changed By',
      'Change Date',
      'Change Details'
    ],
    'Export Center': [
      'Report Type',
      'Date From',
      'Date To',
      'File Format',
      'Include Attachments',
      'Export Notes'
    ],
  };
}

class _CreditSubWorkspaceState extends State<_CreditSubWorkspace> {
  late final List<TextEditingController> _controllers;

  _CreditSection get section => widget.section;
  String get option => widget.option;

  @override
  void initState() {
    super.initState();
    final fields = _CreditSubWorkspace.optionFields[option] ?? section.fields;
    _controllers = List.generate(fields.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  final Map<String, String?> _dropdownValues = {};
  final Map<int, PlatformFile> _selectedFiles = {};

  bool _isFileField(String label) {
    final field = label.toLowerCase();
    return field.contains('upload') || field.contains('supporting document');
  }

  Future<void> _pickDocument(int index) async {
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result != null && mounted) {
      setState(() => _selectedFiles[index] = result.files.single);
    }
  }

  List<String>? _dropdownOptions(String label) {
    final field = label.toLowerCase();
    if (field == 'customer' ||
        field.contains('customer name') ||
        field.contains('applicant name')) {
      return ['Select Customer', 'Existing Customer', 'New Customer'];
    }
    if (field.contains('customer type') ||
        field.contains('account type') ||
        field.contains('business type')) {
      return ['Individual', 'Business', 'Corporate'];
    }
    if (field.contains('decision') || field.contains('approval')) {
      return ['Pending', 'Approved', 'Rejected', 'On Hold'];
    }
    if (field.contains('transaction type') ||
        field.contains('adjustment type') ||
        field.contains('restriction type') ||
        field.contains('list type')) {
      return ['Credit', 'Payment', 'Adjustment', 'Debit', 'Other'];
    }
    if (field.contains('payment terms') ||
        field.contains('credit period') ||
        field.contains('review period') ||
        field.contains('recovery period')) {
      return [
        'Immediate',
        '7 Days',
        '15 Days',
        '30 Days',
        '45 Days',
        '60 Days',
        '90 Days',
        'Custom'
      ];
    }
    if (field.contains('document type') ||
        field.contains('document category')) {
      return [
        'CNIC',
        'NTN',
        'Business Registration',
        'Agreement',
        'Invoice',
        'Other'
      ];
    }
    if (field.contains('preferred contact method')) {
      return ['Phone', 'WhatsApp', 'Email', 'SMS'];
    }
    if (field.contains('behaviour rating') ||
        field.contains('risk level') ||
        field.contains('exposure level')) {
      return ['Low', 'Medium', 'High', 'Critical'];
    }
    if (field.contains('status')) {
      return [
        'Active',
        'Inactive',
        'Pending',
        'Approved',
        'Rejected',
        'Blocked'
      ];
    }
    if (field.contains('category')) {
      return [
        'Retail',
        'Wholesale',
        'Distributor',
        'Corporate',
        'Low',
        'Medium',
        'High',
        'Critical'
      ];
    }
    if (field.contains('payment method')) {
      return ['Cash', 'Bank Transfer', 'Online', 'Cheque'];
    }
    if (field.contains('risk')) {
      return ['Low', 'Medium', 'High', 'Critical'];
    }
    if (field.contains('file format') || field.contains('format')) {
      return ['PDF', 'Excel', 'CSV'];
    }
    if (field.contains('include attachments')) {
      return ['Yes', 'No'];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fields = _CreditSubWorkspace.optionFields[option] ?? section.fields;
    return Scaffold(
      backgroundColor: TotalCreditGivenScreen.pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: TotalCreditGivenScreen.ink,
        elevation: 0,
        title: Text(option,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [section.color, section.color.withValues(alpha: .78)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(17),
              boxShadow: [
                BoxShadow(
                    color: section.color.withValues(alpha: .18),
                    blurRadius: 12,
                    offset: const Offset(0, 5))
              ],
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .19),
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(section.icon, color: Colors.white, size: 25),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(option,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(section.title,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ])),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white70, size: 15),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5EDF4))),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    width: 4,
                    height: 20,
                    decoration: BoxDecoration(
                        color: TotalCreditGivenScreen.blue,
                        borderRadius: BorderRadius.circular(5))),
                const SizedBox(width: 9),
                const Expanded(
                    child: Text('Information Details',
                        style: TextStyle(
                            color: TotalCreditGivenScreen.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.bold))),
                Text('${fields.length} fields',
                    style: const TextStyle(
                        color: Color(0xFF8292A4),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 5),
              const Text('Enter the required information in the fields below.',
                  style: TextStyle(color: Color(0xFF8292A4), fontSize: 11)),
              const SizedBox(height: 15),
              for (var i = 0; i < fields.length; i++) ...[
                if (_isFileField(fields[i]))
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickDocument(i),
                        icon: Icon(
                          _selectedFiles[i] == null
                              ? Icons.attach_file_rounded
                              : Icons.check_circle_rounded,
                          color: _selectedFiles[i] == null
                              ? TotalCreditGivenScreen.blue
                              : const Color(0xFF16A34A),
                        ),
                        label: Text(
                          _selectedFiles[i] == null
                              ? 'Choose ${fields[i]}'
                              : 'Selected: ${_selectedFiles[i]!.name} '
                                  '(${(_selectedFiles[i]!.size / 1024).toStringAsFixed(1)} KB)',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TotalCreditGivenScreen.blue,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 16),
                          side: const BorderSide(color: Color(0xFFE4EDF5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                      if (_selectedFiles[i] != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _selectedFiles.remove(i),
                            ),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 16),
                            label: const Text('Remove Document'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                    ],
                  )
                else if (_dropdownOptions(fields[i]) != null)
                  DropdownButtonFormField<String>(
                    initialValue: _dropdownValues[fields[i]],
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: fields[i],
                      labelStyle: const TextStyle(
                          fontSize: 12, color: Color(0xFF687B90)),
                      prefixIcon: const Icon(
                          Icons.arrow_drop_down_circle_outlined,
                          color: TotalCreditGivenScreen.blue,
                          size: 19),
                      filled: true,
                      fillColor: const Color(0xFFF8FBFE),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 15),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4EDF5))),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                              color: TotalCreditGivenScreen.blue, width: 1.4)),
                    ),
                    hint: Text('Select ${fields[i]}'),
                    items: _dropdownOptions(fields[i])!
                        .map((value) => DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() => _dropdownValues[fields[i]] = value);
                    },
                  )
                else
                  TextFormField(
                    controller: _controllers[i],
                    readOnly: fields[i].toLowerCase().contains('date'),
                    onTap: fields[i].toLowerCase().contains('date')
                        ? () async {
                            final selected = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (selected != null && context.mounted) {
                              _controllers[i].text =
                                  '${selected.day.toString().padLeft(2, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.year}';
                            }
                          }
                        : null,
                    keyboardType: fields[i].toLowerCase().contains('email')
                        ? TextInputType.emailAddress
                        : fields[i].toLowerCase().contains('mobile') ||
                                fields[i].toLowerCase().contains('phone') ||
                                fields[i].toLowerCase().contains('whatsapp')
                            ? TextInputType.phone
                            : fields[i].toLowerCase().contains('amount') ||
                                    fields[i]
                                        .toLowerCase()
                                        .contains('balance') ||
                                    fields[i].toLowerCase().contains('limit') ||
                                    fields[i].toLowerCase().contains('price') ||
                                    fields[i]
                                        .toLowerCase()
                                        .contains('quantity') ||
                                    fields[i].toLowerCase().contains('days') ||
                                    fields[i].toLowerCase().contains('score')
                                ? const TextInputType.numberWithOptions(
                                    decimal: true)
                                : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: fields[i],
                      labelStyle: const TextStyle(
                          fontSize: 12, color: Color(0xFF687B90)),
                      prefixIcon: Icon(
                        i == 0
                            ? Icons.person_outline_rounded
                            : i == 1
                                ? Icons.badge_outlined
                                : i == 2
                                    ? Icons.edit_note_rounded
                                    : Icons.description_outlined,
                        color: TotalCreditGivenScreen.blue,
                        size: 19,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FBFE),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 15),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4EDF5))),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                              color: TotalCreditGivenScreen.blue, width: 1.4)),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: ElevatedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please review the entered information.'))),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Save Changes',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: TotalCreditGivenScreen.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11)),
              ),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                foregroundColor: TotalCreditGivenScreen.ink,
                side: const BorderSide(color: Color(0xFFD5E1EB)),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11)),
              ),
            )),
          ]),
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
