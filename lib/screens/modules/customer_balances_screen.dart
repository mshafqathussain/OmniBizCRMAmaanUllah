import 'package:flutter/material.dart';

class CustomerBalancesScreen extends StatefulWidget {
  const CustomerBalancesScreen({super.key});

  @override
  State<CustomerBalancesScreen> createState() => _CustomerBalancesScreenState();
}

class _CustomerBalancesScreenState extends State<CustomerBalancesScreen> {
  static const Color page = Color(0xFFEFF9FC);
  static const Color primary = Color(0xFF159AB0);
  static const Color deepText = Color(0xFF18536A);
  static const Color secondaryText = Color(0xFF587987);
  static const Color border = Color(0xFFD5EAF0);

  final TextEditingController searchController = TextEditingController();

  int selectedCategory = 0;

  final List<Map<String, dynamic>> categories = [
    {'title': 'All Customers', 'icon': Icons.people_alt_rounded},
    {'title': 'Udhaar Wale', 'icon': Icons.credit_card_rounded},
    {'title': 'Clear Balance', 'icon': Icons.check_circle_rounded},
    {'title': 'Highest Balance', 'icon': Icons.trending_up_rounded},
    {'title': 'Overdue Customers', 'icon': Icons.warning_amber_rounded},
    {'title': 'Balance History', 'icon': Icons.history_rounded},
  ];

  final List<Map<String, dynamic>> customers = [
    {
      'name': 'Ahmed Traders',
      'id': 'CUS-001',
      'mobile': '0300-1234567',
      'udhaar': 15000,
      'jama': 5000,
      'remaining': 10000,
    },
    {
      'name': 'Ali General Store',
      'id': 'CUS-002',
      'mobile': '0312-1234567',
      'udhaar': 8000,
      'jama': 8000,
      'remaining': 0,
    },
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String money(int value) => 'Rs. ${value.toString()}';

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.toLowerCase();

    final filtered = customers.where((customer) {
      final matchesSearch =
          customer['name'].toString().toLowerCase().contains(query) ||
              customer['mobile'].toString().contains(query) ||
              customer['id'].toString().toLowerCase().contains(query);

      final balance = customer['remaining'] as int;
      final matchesCategory = switch (selectedCategory) {
        1 => balance > 0,
        2 => balance == 0,
        3 => balance > 0,
        _ => true,
      };

      return matchesSearch && matchesCategory;
    }).toList();

    if (selectedCategory == 3) {
      filtered.sort(
          (a, b) => (b['remaining'] as int).compareTo(a['remaining'] as int));
    }

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deepText,
        elevation: 0,
        title: const Text(
          'Customer Balances',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 15, 13, 25),
        children: [
          const Text(
            'Customer Accounts & Balance Management',
            style: TextStyle(
              color: secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 15),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.65,
            children: [
              _summary(Icons.account_balance_wallet_rounded, 'Rs. 85,000',
                  'Total Outstanding'),
              _summary(Icons.people_alt_rounded, '125', 'Total Customers'),
              _summary(
                  Icons.trending_up_rounded, 'Rs. 120,000', 'Total Udhaar'),
              _summary(
                  Icons.handshake_rounded, 'Rs. 35,000', 'Total Jama Raqam'),
            ],
          ),
          const SizedBox(height: 22),
          _heading('Customer Balance Categories'),
          const SizedBox(height: 11),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final item = categories[index];
              final selected = selectedCategory == index;
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: () => setState(() => selectedCategory = index),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected ? primary : border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 39,
                          height: 39,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBF2F6),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(item['icon'] as IconData,
                              color: primary, size: 22),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item['title'] as String,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(
                            color: deepText,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          _heading('Search Customers'),
          const SizedBox(height: 9),
          TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name, mobile or customer ID...',
              hintStyle: const TextStyle(color: secondaryText, fontSize: 12),
              prefixIcon: const Icon(Icons.search, color: primary),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, color: secondaryText),
                      onPressed: () {
                        searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 21),
          _heading('Customer Balance Records'),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            _emptyState()
          else
            ...filtered.map(_customerCard),
          const SizedBox(height: 20),
          _informationCard(),
        ],
      ),
    );
  }

  Widget _heading(String title) => Text(
        title,
        style: const TextStyle(
          color: deepText,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      );

  Widget _summary(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0818536A),
            blurRadius: 7,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: primary, size: 22),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: deepText,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: secondaryText, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _customerCard(Map<String, dynamic> customer) {
    final remaining = customer['remaining'] as int;
    final clear = remaining == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0718536A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  customer['name'].toString(),
                  style: const TextStyle(
                    color: deepText,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color:
                      clear ? const Color(0xFFDCF5E8) : const Color(0xFFFFF0D9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  clear ? 'Clear Balance' : 'Udhaar',
                  style: TextStyle(
                    color: clear
                        ? const Color(0xFF229B68)
                        : const Color(0xFFB77B21),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${customer['id']}  •  ${customer['mobile']}',
            style: const TextStyle(color: secondaryText, fontSize: 10),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: border),
          ),
          Row(
            children: [
              _balanceValue('Total Udhaar', money(customer['udhaar'])),
              _balanceValue('Jama Raqam', money(customer['jama'])),
              _balanceValue('Remaining', money(remaining), highlight: true),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Customer details screen will be added later.'),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: primary,
                side: const BorderSide(color: primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text(
                'View Customer Details',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceValue(String label, String value, {bool highlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: secondaryText, fontSize: 9)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: highlight ? primary : deepText,
                fontSize: highlight ? 13 : 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() => Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: border),
        ),
        child: const Column(
          children: [
            Icon(Icons.search_off_rounded, color: primary, size: 35),
            SizedBox(height: 8),
            Text('No customers found',
                style: TextStyle(color: deepText, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('Try another search or category.',
                style: TextStyle(color: secondaryText, fontSize: 11)),
          ],
        ),
      );

  Widget _informationCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Customer Balance Information',
              style: TextStyle(
                color: deepText,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _infoRow(Icons.menu_book_rounded, 'Complete customer ledger'),
            _infoRow(Icons.payments_rounded, 'Udhaar and Jama Raqam history'),
            _infoRow(Icons.history_rounded, 'Previous transactions'),
            _infoRow(Icons.account_balance_wallet_rounded,
                'Outstanding balance details'),
            _infoRow(Icons.assessment_rounded, 'Customer-wise balance report'),
          ],
        ),
      );

  Widget _infoRow(IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Icon(icon, color: primary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: const TextStyle(color: secondaryText, fontSize: 11)),
            ),
          ],
        ),
      );
}
