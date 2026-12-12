import 'package:flutter/material.dart';
import 'udhaar_management_screen.dart';

class LedgerAccountsScreen extends StatelessWidget {
  const LedgerAccountsScreen({super.key});

  static const Color navy = Color(0xFF173F73);
  static const Color page = Color(0xFFF3F5F8);

  static const folders = <_FolderData>[
    _FolderData('Cash & Money Transactions',
        Icons.account_balance_wallet_rounded, Color(0xFF16A34A)),
    _FolderData('Customer Ledger & Udhaar', Icons.people_alt_rounded,
        Color(0xFF7C3AED)),
    _FolderData('Supplier & Wholesaler Accounts', Icons.local_shipping_rounded,
        Color(0xFFEA580C)),
    _FolderData('Bank & Payment Accounts', Icons.account_balance_rounded,
        Color(0xFF0284C7)),
    _FolderData('Sales & Itemized Transactions', Icons.receipt_long_rounded,
        Color(0xFFDB2777)),
    _FolderData(
        'Reports & Analytics', Icons.analytics_rounded, Color(0xFF0891B2)),
    _FolderData('Account Controls & Settings', Icons.settings_rounded,
        Color(0xFF64748B)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        title: const Text('Ledger & Accounts'),
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _section(
            'LEDGER MAIN FOLDERS',
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.05,
              children: folders
                  .map((folder) => Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () {
                            if (folder.title == 'Customer Ledger & Udhaar') {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => const UdhaarManagementScreen(),
                              ));
                            } else if (folder.title == 'Supplier & Wholesaler Accounts') {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => const UdhaarManagementScreen(initialTab: 1),
                              ));
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 9),
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(folder.icon,
                                    color: folder.color, size: 27),
                                const SizedBox(height: 6),
                                Text(
                                  folder.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF334155),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: navy, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 11),
            child,
          ],
        ),
      );
}

class _FolderData {
  const _FolderData(this.title, this.icon, this.color);

  final String title;
  final IconData icon;
  final Color color;
}
