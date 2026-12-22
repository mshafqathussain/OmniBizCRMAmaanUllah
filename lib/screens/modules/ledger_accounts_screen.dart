import 'package:flutter/material.dart';
import 'total_credit_given_screen.dart';
import 'credit_recovered_screen.dart';

class LedgerAccountsScreen extends StatelessWidget {
  const LedgerAccountsScreen({super.key});

  static const Color navy = Color(0xFF173F73);
  static const Color page = Color(0xFFF3F6FA);

  static const List<LedgerCard> overview = [
    LedgerCard('Cash Received', Icons.account_balance_wallet_rounded,
        Color(0xFFDCFCE7), Color(0xFF22A06B)),
    LedgerCard(
        'Cash Out', Icons.wallet_rounded, Color(0xFFFFEDD5), Color(0xFFF08A35)),
    LedgerCard('Customer Receivable', Icons.people_alt_rounded,
        Color(0xFFEDE9FE), Color(0xFF8B72D9)),
    LedgerCard('Supplier Payable', Icons.local_shipping_rounded,
        Color(0xFFDBEAFE), Color(0xFF4B94DF)),
    LedgerCard('Bank Balance', Icons.account_balance_rounded, Color(0xFFCCFBF1),
        Color(0xFF25A69A)),
    LedgerCard('Net Balance', Icons.analytics_rounded, Color(0xFFFEF3C7),
        Color(0xFFD3A42E)),
  ];

  static const List<LedgerCard> customerOverview = [
    LedgerCard('Total Credit Given', Icons.handshake_rounded, Color(0xFFEDE9FE),
        Color(0xFF8B72D9)),
    LedgerCard('Credit Recovered', Icons.verified_rounded, Color(0xFFDCFCE7),
        Color(0xFF22A06B)),
    LedgerCard('Outstanding Receivable', Icons.receipt_long_rounded,
        Color(0xFFFFEDD5), Color(0xFFF08A35)),
    LedgerCard('Customer Refund Due', Icons.keyboard_return_rounded,
        Color(0xFFDBEAFE), Color(0xFF4B94DF)),
    LedgerCard('Overdue Credit', Icons.alarm_rounded, Color(0xFFFCE7F3),
        Color(0xFFD66B9C)),
    LedgerCard('Bad Debt / Write-off', Icons.description_rounded,
        Color(0xFFE2E8F0), Color(0xFF718096)),
  ];

  static const List<IconData> optionIcons = [
    Icons.account_balance_wallet_rounded,
    Icons.payments_rounded,
    Icons.receipt_long_rounded,
    Icons.currency_exchange_rounded,
    Icons.account_balance_rounded,
    Icons.price_check_rounded,
    Icons.history_rounded,
    Icons.person_rounded,
    Icons.shopping_bag_rounded,
    Icons.trending_up_rounded,
    Icons.assignment_rounded,
    Icons.request_quote_rounded,
    Icons.summarize_rounded,
    Icons.inventory_2_rounded,
    Icons.swap_horiz_rounded,
    Icons.description_rounded,
    Icons.paid_rounded,
    Icons.bar_chart_rounded,
  ];

  static const List<Color> optionBgs = [
    Color(0xFFDCFCE7),
    Color(0xFFFFEDD5),
    Color(0xFFEDE9FE),
    Color(0xFFDBEAFE),
    Color(0xFFCCFBF1),
    Color(0xFFFCE7F3),
    Color(0xFFFEF3C7),
    Color(0xFFE2E8F0),
  ];

  static const List<Color> optionColors = [
    Color(0xFF22A06B),
    Color(0xFFF08A35),
    Color(0xFF8B72D9),
    Color(0xFF4B94DF),
    Color(0xFF25A69A),
    Color(0xFFD66B9C),
    Color(0xFFD3A42E),
    Color(0xFF718096),
  ];

  static const List<LedgerSection> sections = [
    LedgerSection(
        'Cash & Money Transactions',
        Icons.account_balance_wallet_rounded,
        Color(0xFFDCFCE7),
        Color(0xFF22A06B), [
      'Cash Received',
      'Cash Out',
      'Other Income',
      'Other Payments',
      'Cash Deposit',
      'Cash Withdrawal',
      'Cash Transfer',
      'Opening Balance',
      'Closing Balance',
    ]),
    LedgerSection('Customer Ledger & Udhaar', Icons.people_alt_rounded,
        Color(0xFFEDE9FE), Color(0xFF8B72D9), [
      'Customer Ledger',
      'Udhaar / Credit',
      'Payment Recovery',
      'Partial Payments',
      'Full Payments',
      'Customer Advance',
      'Previous Balance',
      'Customer Statement',
      'Credit Limit',
      'Overdue Customers',
      'Payment History',
      'Outstanding',
    ]),
    LedgerSection('Supplier & Wholesaler Accounts',
        Icons.local_shipping_rounded, Color(0xFFFFEDD5), Color(0xFFF08A35), [
      'Supplier Ledger',
      'Supplier Payments',
      'Supplier Receivables',
      'Purchase Due',
      'Supplier Advances',
      'Supplier Refunds',
      'Wholesaler Ledger',
      'Dealer Payments',
      'Supplier Statements',
    ]),
    LedgerSection('Bank & Payment Accounts', Icons.account_balance_rounded,
        Color(0xFFDBEAFE), Color(0xFF4B94DF), [
      'Bank Accounts',
      'Add Bank Account',
      'Bank Deposits',
      'Bank Withdrawals',
      'Bank Transfer',
      'Bank Reconciliation',
      'Cash in Hand',
      'Online Payments',
      'Transaction Reference',
    ]),
    LedgerSection('Sales & Itemized Transaction Details',
        Icons.receipt_long_rounded, Color(0xFFFCE7F3), Color(0xFFD66B9C), [
      'Sales Transactions',
      'Invoice Details',
      'Order Details',
      'Customer-wise Sales',
      'Product-wise Sales',
      'Quantity & Rates',
      'Discount Details',
      'Tax Details',
      'Paid & Remaining',
      'Total Purchases',
      'Returns & Refunds',
      'Purchase History',
    ]),
    LedgerSection('Reports & Analytics', Icons.analytics_rounded,
        Color(0xFFCCFBF1), Color(0xFF25A69A), [
      'Daily Ledger',
      'Weekly Ledger',
      'Monthly Ledger',
      'Yearly Ledger',
      'Cash Book',
      'Day Book',
      'Income Report',
      'Expense Report',
      'Profit & Loss',
      'Outstanding Report',
      'Customer-wise Report',
      'Supplier-wise Report',
      'Payment Method Report',
      'Transaction History',
      'Export Reports',
    ]),
    LedgerSection('Account Controls & Settings', Icons.settings_rounded,
        Color(0xFFE2E8F0), Color(0xFF718096), [
      'Chart of Accounts',
      'Transaction Categories',
      'Payment Methods',
      'Reference Numbers',
      'Attachments & Receipts',
      'Ledger Settings',
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        title: const Text('Ledger & Accounts',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 20),
        children: [
          _heading('FINANCIAL OVERVIEW'),
          _financialOverviewCompact(),
          const SizedBox(height: 18),
          _heading('CUSTOMER KHATA & UDHAAR OVERVIEW'),
          _overviewGrid(customerOverview),
          const SizedBox(height: 18),
          _heading('ALL LEDGER OPTIONS'),
          for (final section in sections) ...[
            _sectionCard(section),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 3, bottom: 10),
      child: Text(title,
          style: const TextStyle(
            color: navy,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          )),
    );
  }

  Widget _financialOverviewCompact() {
    final items = [
      {
        'title': 'Cash Received',
        'icon': Icons.payments_rounded,
        'bg': const Color(0xFFE1F7EA),
        'color': const Color(0xFF16A34A)
      },
      {
        'title': 'Cash Out',
        'icon': Icons.wallet_rounded,
        'bg': const Color(0xFFFFE9E5),
        'color': const Color(0xFFEA6B55)
      },
      {
        'title': 'Customer Receivable',
        'icon': Icons.people_alt_rounded,
        'bg': const Color(0xFFE5F1FF),
        'color': const Color(0xFF3985D6)
      },
      {
        'title': 'Supplier Payable',
        'icon': Icons.business_rounded,
        'bg': const Color(0xFFFFF1DD),
        'color': const Color(0xFFD99028)
      },
      {
        'title': 'Bank Balance',
        'icon': Icons.account_balance_rounded,
        'bg': const Color(0xFFF0E9FF),
        'color': const Color(0xFF8761C7)
      },
      {
        'title': 'Net Balance',
        'icon': Icons.show_chart_rounded,
        'bg': const Color(0xFFE2F5FC),
        'color': const Color(0xFF269BC4)
      },
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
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
              Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF6FD),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFF269BC4),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Net Financial Position',
                          style: TextStyle(
                            color: Color(0xFF203047),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'PKR 0.00',
                          style: TextStyle(
                            color: Color(0xFF203047),
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              const Divider(height: 1, color: Color(0xFFEAF0F5)),
              const SizedBox(height: 9),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Inflow: PKR 0.00',
                      style: TextStyle(
                        color: Color(0xFF16A34A),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Outflow: PKR 0.00',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: Color(0xFFEA6B55),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.12,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: item['bg'] as Color,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: item['color'] as Color,
                      size: 21,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item['title'] as String,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '0.00',
                    style: TextStyle(
                      color: Color(0xFF203047),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _overviewGrid(List<LedgerCard> cards) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.98,
      ),
      itemBuilder: (context, index) {
        final item = cards[index];
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: item.title == 'Total Credit Given'
              ? () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TotalCreditGivenScreen(),
                    ),
                  )
              : item.title == 'Credit Recovered'
                  ? () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CreditRecoveredScreen(),
                        ),
                      )
                  : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: item.background,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(item.icon, color: item.color, size: 27),
                ),
                const SizedBox(height: 7),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionCard(LedgerSection section) {
    return Container(
      padding: const EdgeInsets.all(10),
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: section.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(section.icon, color: section.color, size: 26),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(section.title,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: section.options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.98,
            ),
            itemBuilder: (context, index) {
              final colorIndex = index % optionBgs.length;
              final iconIndex = index % optionIcons.length;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                  border:
                      Border.all(color: const Color(0xFFE9EEF5), width: 0.7),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: optionBgs[colorIndex],
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        optionIcons[iconIndex],
                        color: optionColors[colorIndex],
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(section.options[index],
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        )),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class LedgerCard {
  final String title;
  final IconData icon;
  final Color background;
  final Color color;

  const LedgerCard(this.title, this.icon, this.background, this.color);
}

class LedgerSection {
  final String title;
  final IconData icon;
  final Color background;
  final Color color;
  final List<String> options;

  const LedgerSection(
      this.title, this.icon, this.background, this.color, this.options);
}
