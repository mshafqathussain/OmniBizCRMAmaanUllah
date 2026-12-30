import 'package:flutter/material.dart';

const _teal = Color(0xFF159AB0);
const _deep = Color(0xFF18536A);
const _page = Color(0xFFEFF9FC);
const _border = Color(0xFFD5EAF0);

class NewSaleV1000PreviewScreen extends StatelessWidget {
  const NewSaleV1000PreviewScreen({super.key});

  Widget section(String title, IconData icon, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFE5F6F8),
              child: Icon(icon, color: _teal, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: _deep, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget tiles(List<String> labels, List<IconData> icons) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: labels.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (context, i) => Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFFF5FBFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icons[i], color: _teal, size: 23),
            const SizedBox(height: 6),
            Text(labels[i],
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _deep, fontSize: 10, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget metric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _teal, size: 19),
        const SizedBox(height: 7),
        Text(value,
            style: const TextStyle(
                color: _deep, fontWeight: FontWeight.w900, fontSize: 14)),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 10)),
      ]),
    );
  }

  Widget metrics(List<List<String>> data, List<IconData> icons) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: data.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.05,
      ),
      itemBuilder: (_, i) => metric(data[i][0], data[i][1], icons[i]),
    );
  }

  Widget line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: const TextStyle(color: _deep, fontSize: 12))),
        Text(value,
            style: const TextStyle(
                color: _deep, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget chip(String text) => Container(
        margin: const EdgeInsets.only(right: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F7F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
        ),
        child: Text(text,
            style: const TextStyle(
                color: _deep, fontSize: 10, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : hour < 20
                ? 'Good Evening'
                : 'Good Night';

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _deep,
        elevation: 0,
        title: const Text('New Sale V1000 Preview',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_deep, _teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('OmniBizCRM',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900)),
                  Text('SMART BUSINESS MANAGEMENT',
                      style: TextStyle(color: Colors.white70, fontSize: 10)),
                  SizedBox(height: 12),
                  Text('NEW SALE V1000',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900)),
                  Text('5D PREMIUM POS',
                      style: TextStyle(color: Colors.white, fontSize: 11)),
                ]),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
                color: _deep, borderRadius: BorderRadius.circular(15)),
            child: Row(children: [
              const Icon(Icons.wb_sunny_rounded, color: Colors.amber),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(greeting,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800)),
                    const Text('Welcome back to OmniBizCRM',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ])),
            ]),
          ),
          const SizedBox(height: 10),
          section('Live Weather · Sample Preview', Icons.cloud_rounded, [
            const Text('28°C  ·  Partly Cloudy  ·  Karachi (sample)',
                style: TextStyle(
                    color: _deep, fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            const Text('Feels like 30°C   •   Humidity 65%   •   Wind 12 km/h',
                style: TextStyle(color: Colors.blueGrey, fontSize: 11)),
          ]),
          section("What's New in Your Business App", Icons.campaign_rounded, [
            Row(children: [
              const Expanded(
                  child: Text('OmniBizCRM Updates',
                      style: TextStyle(
                          color: _deep, fontWeight: FontWeight.w800))),
              chip('NEW'),
            ]),
            const SizedBox(height: 7),
            Wrap(children: [
              for (final s in [
                'App',
                'Features',
                'Security',
                'Fixes',
                'Alerts'
              ])
                chip(s),
            ]),
            const Text('App Update Center · Preview content',
                style: TextStyle(color: Colors.blueGrey, fontSize: 11)),
          ]),
          section('Customer Hub', Icons.people_alt_rounded, [
            tiles([
              'Regular Customer',
              'Walk-in Customer',
              'Search Customer',
              'Add New Customer',
              'Customer List',
              'Complete Khata'
            ], [
              Icons.person,
              Icons.directions_walk,
              Icons.search,
              Icons.person_add,
              Icons.groups,
              Icons.menu_book
            ]),
          ]),
          section('Product Showroom', Icons.storefront_rounded, [
            const TextField(
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search, color: _teal),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            tiles([
              'Barcode Scan',
              'Manual Entry',
              'Categories',
              'Favorites',
              'Recent Products',
              'Add Product'
            ], [
              Icons.qr_code_scanner,
              Icons.edit,
              Icons.category,
              Icons.favorite,
              Icons.history,
              Icons.add_box
            ]),
            const SizedBox(height: 10),
            line('Sample Product · Demo Item', 'Rs. 2,500'),
          ]),
          section('Smart Cart', Icons.shopping_cart_rounded, [
            line('Sample Product × 1', 'Rs. 2,500'),
            line('Quantity Controls', '−   1   +'),
            Wrap(children: [
              for (final s in [
                'Edit Price',
                'Item Discount',
                'Remove',
                'Hold Cart',
                'Restore Cart',
                'Clear Cart'
              ])
                chip(s),
            ]),
          ]),
          section('Billing Dashboard', Icons.calculate_rounded, [
            line('Gross Subtotal', 'Rs. 2,500'),
            line('Product Discount', 'Rs. 100'),
            line('Bill Discount', 'Rs. 0'),
            line('Sales Tax', 'Rs. 0'),
            line('Delivery Charges', 'Rs. 100'),
            line('Other Charges', 'Rs. 0'),
            line('Previous Balance', 'Rs. 500'),
            line('WHT', 'Rs. 0'),
            const Divider(color: _border),
            line('Net Payable', 'Rs. 3,000'),
            line('Paid Amount', 'Rs. 1,000'),
            line('Remaining Balance', 'Rs. 2,000'),
          ]),
          section('Payment Control Center', Icons.account_balance_wallet, [
            tiles([
              'Cash',
              'Bank',
              'Card',
              'Wallet',
              'Udhaar',
              'Split Payment'
            ], [
              Icons.money,
              Icons.account_balance,
              Icons.credit_card,
              Icons.wallet,
              Icons.receipt_long,
              Icons.call_split
            ]),
            line('Bank Details', 'Demo selection'),
            line('Payment Reference', 'Sample reference'),
          ]),
          section('Invoice Studio', Icons.receipt_long_rounded, [
            tiles([
              'Invoice Preview',
              'Bill Slip',
              'Print',
              'PDF',
              'Share',
              'Hold Sale',
              'Complete Sale'
            ], [
              Icons.visibility,
              Icons.receipt,
              Icons.print,
              Icons.picture_as_pdf,
              Icons.share,
              Icons.pause_circle,
              Icons.check_circle
            ]),
          ]),
          section('Live Invoice History', Icons.history_rounded, [
            metrics([
              ['Total Invoices', '120'],
              ['Paid Invoices', '85'],
              ['Pending Invoices', '25'],
              ['Total Received', 'Rs. 85K'],
            ], [
              Icons.receipt,
              Icons.check_circle,
              Icons.pending,
              Icons.payments
            ]),
            const SizedBox(height: 12),
            const TextField(
              decoration: InputDecoration(
                hintText: 'Search invoice / customer...',
                prefixIcon: Icon(Icons.search, color: _teal),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(children: [
              for (final s in [
                'All',
                'Paid',
                'Pending',
                'Partial Payments',
                'Returned',
                'Cancelled'
              ])
                chip(s),
            ]),
            const Divider(color: _border),
            line('Invoice ID', 'INV-00125'),
            line('Customer', 'Sample Customer'),
            line('Date', 'Sample Date'),
            line('Total Amount', 'Rs. 3,000'),
            line('Paid / Remaining', 'Rs. 1,000 / 2,000'),
            line('Payment Status', 'Partial'),
            Wrap(children: [
              for (final s in [
                'View',
                'Print',
                'Share',
                'PDF',
                'Receive',
                'More'
              ])
                chip(s),
            ]),
          ]),
          section('Invoice Reports', Icons.analytics_rounded, [
            Wrap(children: [
              for (final s in [
                'Daily Report',
                'Monthly Report',
                'Sales Summary',
                'Payment Summary'
              ])
                chip(s),
            ]),
          ]),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
                color: _deep, borderRadius: BorderRadius.circular(14)),
            child: const Text('OmniBizCRM · Smart Business Management',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
