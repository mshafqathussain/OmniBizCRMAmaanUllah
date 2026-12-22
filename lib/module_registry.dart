import 'package:flutter/material.dart';

class AppModule {
  final String name;
  final String category;
  final IconData icon;
  final List<String> options;
  final bool staffEnabled;

  const AppModule(this.name, this.category, this.icon, this.options,
      {this.staffEnabled = false});

  String get displayName =>
      const {
        'Khata': 'Ledger & Account',
        'Baqaya Udhaar': 'Outstanding Credit',
        'Jama Raqam & Udhar Dein': 'Payment Collection & Credit',
      }[name] ??
      name;

  String get displayCategory => category;

  String displayOption(String option) =>
      const {
        'Naya Khata': 'New Ledger',
        'Khata List': 'Ledger List',
        'Customer Khata': 'Customer Ledger',
        'Supplier Khata': 'Supplier Ledger',
        'Jama Raqam': 'Amount Received',
        'Udhar Dein': 'Give Credit',
        'Khata Report': 'Ledger Report',
      }[option] ??
      option;
}

List<AppModule> get staffPermissionModules =>
    modules.where((module) => module.staffEnabled).toList(growable: false);

const modules = <AppModule>[
  AppModule(
      'Cash & Drawer Management',
      'Accounts',
      Icons.account_balance_wallet_rounded,
      [
        'Cash Operator',
        'Opening Cash',
        'Cash Sale',
        'Cash Received',
        'Cash Expenses'
      ],
      staffEnabled: true),
  AppModule('Dashboard', 'Home', Icons.dashboard,
      ['Business Overview', 'Today Summary', 'Quick Actions']),
  AppModule('New Sale', 'Sales', Icons.point_of_sale,
      ['Create New Sale', 'Sale History', 'Sale Details', 'Payment Received'],
      staffEnabled: true),
  AppModule('Sales Return', 'Sales', Icons.assignment_return,
      ['New Sales Return', 'Return History', 'Refund Details']),
  AppModule('Sale Return & Refund', 'Sales', Icons.assignment_return_rounded,
      ['Return Management', 'Customer Refunds', 'Product Exchanges', 'Reports'],
      staffEnabled: true),
  AppModule('Orders & Quotations', 'Sales', Icons.request_quote,
      ['New Order', 'Order List', 'Create Quotation', 'Quotation History']),
  AppModule(
      'Products',
      'Stock',
      Icons.inventory_2,
      [
        'Add Product',
        'Product List',
        'Edit Product',
        'Product Categories',
        'Product Barcode'
      ],
      staffEnabled: true),
  AppModule('Customers', 'People', Icons.people,
      ['Add Customer', 'Customer List', 'Customer Details', 'Customer Ledger'],
      staffEnabled: true),
  AppModule('Khata', 'Accounts', Icons.menu_book,
      ['Naya Khata', 'Khata List', 'Customer Khata', 'Supplier Khata'],
      staffEnabled: true),
  AppModule('Baqaya Udhaar', 'Accounts', Icons.account_balance_wallet,
      ['Total Remaining Amount', 'Customer Wise Balance', 'Receive Payment']),
  AppModule('Jama Raqam & Udhar Dein', 'Accounts', Icons.currency_exchange,
      ['Jama Raqam', 'Udhar Dein', 'Payment History']),
  AppModule(
      'Expenses',
      'Accounts',
      Icons.wallet,
      [
        'Add Expense',
        'Expense Categories',
        'Expense History',
        'Expense Reports'
      ],
      staffEnabled: true),
  AppModule('Inventory & In Stock', 'Stock', Icons.warehouse,
      ['In Stock', 'Low Stock', 'Out of Stock', 'Stock History']),
  AppModule('Warehouse', 'Stock', Icons.store,
      ['Add Warehouse', 'Warehouse List', 'Warehouse Stock']),
  AppModule('Stock Transfer & Adjustment', 'Stock', Icons.swap_horiz,
      ['Transfer Stock', 'Stock Adjustment', 'Transfer History']),
  AppModule('Expiry & Damaged Stock', 'Stock', Icons.warning_amber,
      ['Expired Products', 'Near Expiry', 'Damaged Stock']),
  AppModule('Purchase & Purchase Return', 'Purchases', Icons.shopping_bag, [
    'New Purchase',
    'Purchase History',
    'Purchase Return',
    'Return History'
  ]),
  AppModule('Suppliers', 'People', Icons.local_shipping,
      ['Add Supplier', 'Supplier List', 'Supplier Details', 'Supplier Ledger']),
  AppModule('Reports & Profit & Loss', 'Reports', Icons.bar_chart, [
    'Sales Report',
    'Purchase Report',
    'Expense Report',
    'Profit & Loss',
    'Stock Report',
    'Khata Report'
  ]),
  AppModule('Barcode Generate & Labels', 'Tools', Icons.qr_code_scanner,
      ['Generate Barcode', 'Print Labels', 'Scan Barcode']),
  AppModule('Bills & Printers', 'Tools', Icons.print,
      ['Create Bill', 'Bill History', 'Printer Settings', 'Bill Design']),
  AppModule('WhatsApp', 'Tools', Icons.message, [
    'Send Bill',
    'Payment Reminder',
    'Customer Message',
    'WhatsApp Settings'
  ]),
  AppModule('Raast & Instant Pay', 'Payments', Icons.bolt,
      ['Raast Payment', 'Payment Request', 'Payment History']),
  AppModule('Payments', 'Payments', Icons.payment,
      ['Receive Payment', 'Make Payment', 'Payment Methods', 'Transactions']),
  AppModule('Business & Branches', 'Management', Icons.business,
      ['Business Profile', 'Add Branch', 'Branch List', 'Business Details']),
  AppModule('Event Management', 'Management', Icons.event_available,
      ['Event Dashboard', 'Events List', 'Add New Event']),
  AppModule('Admin & Staff Management', 'Management', Icons.groups,
      ['Add Staff', 'Staff List', 'Roles & Permissions', 'Staff Attendance'],
      staffEnabled: true),
  AppModule('Discounts & Taxes', 'Management', Icons.percent,
      ['Create Discount', 'Discount List', 'Tax Settings']),
  AppModule('Appointments & Reminders', 'Management', Icons.event,
      ['Add Appointment', 'Appointment List', 'Set Reminder']),
  AppModule('Customer Loyalty', 'Management', Icons.loyalty,
      ['Loyalty Points', 'Rewards', 'Customer Offers']),
  AppModule('Accounting & Cashbook', 'Accounts', Icons.calculate,
      ['Cash In', 'Cash Out', 'Cashbook', 'Daily Closing']),
  AppModule('Bank & Cash Accounts', 'Accounts', Icons.account_balance,
      ['Add Bank Account', 'Cash Account', 'Account History']),
  AppModule('Online Store / Website', 'Online', Icons.language,
      ['Store Settings', 'Online Products', 'Online Orders']),
  AppModule(
      'Settings',
      'System',
      Icons.settings,
      [
        'Business Settings',
        'App Settings',
        'Invoice Settings',
        'Notification Settings'
      ],
      staffEnabled: true),
  AppModule('Security & Permissions', 'System', Icons.security,
      ['App Lock', 'Change PIN', 'User Permissions', 'Login Security']),
  AppModule('Languages', 'System', Icons.translate,
      ['Choose Language', 'Download Language Pack', 'Text Direction']),
  AppModule('Backup & Restore', 'System', Icons.backup,
      ['Create Backup', 'Restore Backup', 'Backup History']),
  AppModule('Packages & Subscription', 'System', Icons.workspace_premium, [
    'Current Package',
    'Upgrade Package',
    'Renew Subscription',
    'Payment History'
  ]),
  AppModule('Support', 'Help', Icons.support_agent,
      ['Contact Support', 'Submit Complaint', 'Help Center']),
  AppModule('History & Records', 'Records', Icons.history, [
    'Sales Records',
    'Purchase Records',
    'Customer Records',
    'Deleted Records'
  ]),
  AppModule('Activity History', 'Records', Icons.manage_history,
      ['User Activity', 'Login History', 'Changes History']),
  AppModule('Customer Notifications', 'Tools', Icons.notifications,
      ['Send Notification', 'Notification History', 'Message Settings']),
];

final staffPermissionModuleKeys =
    modules.map((module) => module.name).toList(growable: false);
