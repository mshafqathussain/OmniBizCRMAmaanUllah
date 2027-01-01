import 'dart:async';
import 'package:flutter/material.dart';

class _PaymentDetailLine extends StatelessWidget {
  final String label;

  const _PaymentDetailLine(this.label);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF64818A),
                fontSize: 14,
              ),
            ),
          ),
          const Text(
            '—',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );
}

class NewSaleVirtualScreen extends StatefulWidget {
  const NewSaleVirtualScreen({super.key});

  @override
  State<NewSaleVirtualScreen> createState() => _NewSaleVirtualScreenState();
}

class _NewSaleVirtualScreenState extends State<NewSaleVirtualScreen> {
  static const teal = Color(0xFF159AB0);
  static const deep = Color(0xFF18536A);
  static const gold = Color(0xFFD6A84B);
  static const bg = Color(0xFFEFF9FC);
  static const ink = Color(0xFF203047);

  String customer = 'Walk-in Customer';
  String customerSearch = '';
  String liveTime = '';
  Timer? _clockTimer;
  String payment = 'Cash';
  String category = 'All Products';
  String search = '';
  bool invoicePreview = false;
  bool _showGlobalPaymentPicker = false;
  bool _showBankPaymentPicker = false;
  String _bankPaymentSearch = '';
  String _globalPaymentSearch = '';
  String _selectedPaymentCountry = 'Pakistan';
  final Set<String> _selectedGlobalProviders = {};
  Map<String, String>? _activeGlobalProvider;
  final Map<String, String> _globalProviderDetailsDraft = {};
  final Map<String, Map<String, String>> _savedGlobalProviderDetails = {};

  static const List<Map<String, String>> _globalCountries = [
    {'name': 'Pakistan', 'code': 'pk'},
    {'name': 'India', 'code': 'in'},
    {'name': 'Afghanistan', 'code': 'af'},
    {'name': 'Albania', 'code': 'al'},
    {'name': 'Algeria', 'code': 'dz'},
    {'name': 'Andorra', 'code': 'ad'},
    {'name': 'Angola', 'code': 'ao'},
    {'name': 'Antigua and Barbuda', 'code': 'ag'},
    {'name': 'Argentina', 'code': 'ar'},
    {'name': 'Armenia', 'code': 'am'},
    {'name': 'Australia', 'code': 'au'},
    {'name': 'Austria', 'code': 'at'},
    {'name': 'Azerbaijan', 'code': 'az'},
    {'name': 'Bahamas', 'code': 'bs'},
    {'name': 'Bahrain', 'code': 'bh'},
    {'name': 'Bangladesh', 'code': 'bd'},
    {'name': 'Barbados', 'code': 'bb'},
    {'name': 'Belarus', 'code': 'by'},
    {'name': 'Belgium', 'code': 'be'},
    {'name': 'Belize', 'code': 'bz'},
    {'name': 'Benin', 'code': 'bj'},
    {'name': 'Bhutan', 'code': 'bt'},
    {'name': 'Bolivia', 'code': 'bo'},
    {'name': 'Bosnia and Herzegovina', 'code': 'ba'},
    {'name': 'Botswana', 'code': 'bw'},
    {'name': 'Brazil', 'code': 'br'},
    {'name': 'Brunei', 'code': 'bn'},
    {'name': 'Bulgaria', 'code': 'bg'},
    {'name': 'Burkina Faso', 'code': 'bf'},
    {'name': 'Burundi', 'code': 'bi'},
    {'name': 'Cabo Verde', 'code': 'cv'},
    {'name': 'Cambodia', 'code': 'kh'},
    {'name': 'Cameroon', 'code': 'cm'},
    {'name': 'Canada', 'code': 'ca'},
    {'name': 'Central African Republic', 'code': 'cf'},
    {'name': 'Chad', 'code': 'td'},
    {'name': 'Chile', 'code': 'cl'},
    {'name': 'China', 'code': 'cn'},
    {'name': 'Colombia', 'code': 'co'},
    {'name': 'Comoros', 'code': 'km'},
    {'name': 'Congo', 'code': 'cg'},
    {'name': 'Costa Rica', 'code': 'cr'},
    {'name': 'Croatia', 'code': 'hr'},
    {'name': 'Cuba', 'code': 'cu'},
    {'name': 'Cyprus', 'code': 'cy'},
    {'name': 'Czechia', 'code': 'cz'},
    {'name': 'Denmark', 'code': 'dk'},
    {'name': 'Djibouti', 'code': 'dj'},
    {'name': 'Dominica', 'code': 'dm'},
    {'name': 'Dominican Republic', 'code': 'do'},
    {'name': 'DR Congo', 'code': 'cd'},
    {'name': 'Ecuador', 'code': 'ec'},
    {'name': 'Egypt', 'code': 'eg'},
    {'name': 'El Salvador', 'code': 'sv'},
    {'name': 'Equatorial Guinea', 'code': 'gq'},
    {'name': 'Eritrea', 'code': 'er'},
    {'name': 'Estonia', 'code': 'ee'},
    {'name': 'Eswatini', 'code': 'sz'},
    {'name': 'Ethiopia', 'code': 'et'},
    {'name': 'Fiji', 'code': 'fj'},
    {'name': 'Finland', 'code': 'fi'},
    {'name': 'France', 'code': 'fr'},
    {'name': 'Gabon', 'code': 'ga'},
    {'name': 'Gambia', 'code': 'gm'},
    {'name': 'Georgia', 'code': 'ge'},
    {'name': 'Germany', 'code': 'de'},
    {'name': 'Ghana', 'code': 'gh'},
    {'name': 'Greece', 'code': 'gr'},
    {'name': 'Grenada', 'code': 'gd'},
    {'name': 'Guatemala', 'code': 'gt'},
    {'name': 'Guinea', 'code': 'gn'},
    {'name': 'Guinea-Bissau', 'code': 'gw'},
    {'name': 'Guyana', 'code': 'gy'},
    {'name': 'Haiti', 'code': 'ht'},
    {'name': 'Honduras', 'code': 'hn'},
    {'name': 'Hungary', 'code': 'hu'},
    {'name': 'Iceland', 'code': 'is'},
    {'name': 'Indonesia', 'code': 'id'},
    {'name': 'Iran', 'code': 'ir'},
    {'name': 'Iraq', 'code': 'iq'},
    {'name': 'Ireland', 'code': 'ie'},
    {'name': 'Israel', 'code': 'il'},
    {'name': 'Italy', 'code': 'it'},
    {'name': 'Jamaica', 'code': 'jm'},
    {'name': 'Japan', 'code': 'jp'},
    {'name': 'Jordan', 'code': 'jo'},
    {'name': 'Kazakhstan', 'code': 'kz'},
    {'name': 'Kenya', 'code': 'ke'},
    {'name': 'Kiribati', 'code': 'ki'},
    {'name': 'Kuwait', 'code': 'kw'},
    {'name': 'Kyrgyzstan', 'code': 'kg'},
    {'name': 'Laos', 'code': 'la'},
    {'name': 'Latvia', 'code': 'lv'},
    {'name': 'Lebanon', 'code': 'lb'},
    {'name': 'Lesotho', 'code': 'ls'},
    {'name': 'Liberia', 'code': 'lr'},
    {'name': 'Libya', 'code': 'ly'},
    {'name': 'Liechtenstein', 'code': 'li'},
    {'name': 'Lithuania', 'code': 'lt'},
    {'name': 'Luxembourg', 'code': 'lu'},
    {'name': 'Madagascar', 'code': 'mg'},
    {'name': 'Malawi', 'code': 'mw'},
    {'name': 'Malaysia', 'code': 'my'},
    {'name': 'Maldives', 'code': 'mv'},
    {'name': 'Mali', 'code': 'ml'},
    {'name': 'Malta', 'code': 'mt'},
    {'name': 'Marshall Islands', 'code': 'mh'},
    {'name': 'Mauritania', 'code': 'mr'},
    {'name': 'Mauritius', 'code': 'mu'},
    {'name': 'Mexico', 'code': 'mx'},
    {'name': 'Micronesia', 'code': 'fm'},
    {'name': 'Moldova', 'code': 'md'},
    {'name': 'Monaco', 'code': 'mc'},
    {'name': 'Mongolia', 'code': 'mn'},
    {'name': 'Montenegro', 'code': 'me'},
    {'name': 'Morocco', 'code': 'ma'},
    {'name': 'Mozambique', 'code': 'mz'},
    {'name': 'Myanmar', 'code': 'mm'},
    {'name': 'Namibia', 'code': 'na'},
    {'name': 'Nauru', 'code': 'nr'},
    {'name': 'Nepal', 'code': 'np'},
    {'name': 'Netherlands', 'code': 'nl'},
    {'name': 'New Zealand', 'code': 'nz'},
    {'name': 'Nicaragua', 'code': 'ni'},
    {'name': 'Niger', 'code': 'ne'},
    {'name': 'Nigeria', 'code': 'ng'},
    {'name': 'North Korea', 'code': 'kp'},
    {'name': 'North Macedonia', 'code': 'mk'},
    {'name': 'Norway', 'code': 'no'},
    {'name': 'Oman', 'code': 'om'},
    {'name': 'Palau', 'code': 'pw'},
    {'name': 'Palestine', 'code': 'ps'},
    {'name': 'Panama', 'code': 'pa'},
    {'name': 'Papua New Guinea', 'code': 'pg'},
    {'name': 'Paraguay', 'code': 'py'},
    {'name': 'Peru', 'code': 'pe'},
    {'name': 'Philippines', 'code': 'ph'},
    {'name': 'Poland', 'code': 'pl'},
    {'name': 'Portugal', 'code': 'pt'},
    {'name': 'Qatar', 'code': 'qa'},
    {'name': 'Romania', 'code': 'ro'},
    {'name': 'Russia', 'code': 'ru'},
    {'name': 'Rwanda', 'code': 'rw'},
    {'name': 'Saint Kitts and Nevis', 'code': 'kn'},
    {'name': 'Saint Lucia', 'code': 'lc'},
    {'name': 'Saint Vincent', 'code': 'vc'},
    {'name': 'Samoa', 'code': 'ws'},
    {'name': 'San Marino', 'code': 'sm'},
    {'name': 'Sao Tome and Principe', 'code': 'st'},
    {'name': 'Saudi Arabia', 'code': 'sa'},
    {'name': 'Senegal', 'code': 'sn'},
    {'name': 'Serbia', 'code': 'rs'},
    {'name': 'Seychelles', 'code': 'sc'},
    {'name': 'Sierra Leone', 'code': 'sl'},
    {'name': 'Singapore', 'code': 'sg'},
    {'name': 'Slovakia', 'code': 'sk'},
    {'name': 'Slovenia', 'code': 'si'},
    {'name': 'Solomon Islands', 'code': 'sb'},
    {'name': 'Somalia', 'code': 'so'},
    {'name': 'South Africa', 'code': 'za'},
    {'name': 'South Korea', 'code': 'kr'},
    {'name': 'South Sudan', 'code': 'ss'},
    {'name': 'Spain', 'code': 'es'},
    {'name': 'Sri Lanka', 'code': 'lk'},
    {'name': 'Sudan', 'code': 'sd'},
    {'name': 'Suriname', 'code': 'sr'},
    {'name': 'Sweden', 'code': 'se'},
    {'name': 'Switzerland', 'code': 'ch'},
    {'name': 'Syria', 'code': 'sy'},
    {'name': 'Tajikistan', 'code': 'tj'},
    {'name': 'Tanzania', 'code': 'tz'},
    {'name': 'Thailand', 'code': 'th'},
    {'name': 'Timor-Leste', 'code': 'tl'},
    {'name': 'Togo', 'code': 'tg'},
    {'name': 'Tonga', 'code': 'to'},
    {'name': 'Trinidad and Tobago', 'code': 'tt'},
    {'name': 'Tunisia', 'code': 'tn'},
    {'name': 'Turkey', 'code': 'tr'},
    {'name': 'Turkmenistan', 'code': 'tm'},
    {'name': 'Tuvalu', 'code': 'tv'},
    {'name': 'Uganda', 'code': 'ug'},
    {'name': 'Ukraine', 'code': 'ua'},
    {'name': 'United Arab Emirates', 'code': 'ae'},
    {'name': 'United Kingdom', 'code': 'gb'},
    {'name': 'United States', 'code': 'us'},
    {'name': 'Uruguay', 'code': 'uy'},
    {'name': 'Uzbekistan', 'code': 'uz'},
    {'name': 'Vanuatu', 'code': 'vu'},
    {'name': 'Vatican City', 'code': 'va'},
    {'name': 'Venezuela', 'code': 've'},
    {'name': 'Vietnam', 'code': 'vn'},
    {'name': 'Yemen', 'code': 'ye'},
    {'name': 'Zambia', 'code': 'zm'},
    {'name': 'Zimbabwe', 'code': 'zw'},
  ];

  final List<Map<String, String>> _globalProviders = [
    {'country': 'Pakistan', 'name': 'HBL', 'type': 'Bank', 'domain': 'hbl.com'},
    {
      'country': 'Pakistan',
      'name': 'UBL',
      'type': 'Bank',
      'domain': 'ubl.com.pk'
    },
    {
      'country': 'Pakistan',
      'name': 'MCB Bank',
      'type': 'Bank',
      'domain': 'mcb.com.pk'
    },
    {
      'country': 'Pakistan',
      'name': 'Meezan Bank',
      'type': 'Bank',
      'domain': 'meezanbank.com'
    },
    {
      'country': 'Pakistan',
      'name': 'Bank Alfalah',
      'type': 'Bank',
      'domain': 'bankalfalah.com'
    },
    {
      'country': 'Pakistan',
      'name': 'Allied Bank',
      'type': 'Bank',
      'domain': 'abl.com'
    },
    {
      'country': 'Pakistan',
      'name': 'Easypaisa',
      'type': 'Wallet',
      'domain': 'easypaisa.com.pk'
    },
    {
      'country': 'Pakistan',
      'name': 'JazzCash',
      'type': 'Wallet',
      'domain': 'jazzcash.com.pk'
    },
    {
      'country': 'Pakistan',
      'name': 'SadaPay',
      'type': 'Wallet',
      'domain': 'sadapay.pk'
    },
    {
      'country': 'Pakistan',
      'name': 'NayaPay',
      'type': 'Wallet',
      'domain': 'nayapay.com'
    },
    {
      'country': 'Pakistan',
      'name': 'Payoneer',
      'type': 'Global Payment',
      'domain': 'payoneer.com'
    },
    {
      'country': 'India',
      'name': 'State Bank of India',
      'type': 'Bank',
      'domain': 'sbi.co.in'
    },
    {
      'country': 'India',
      'name': 'HDFC Bank',
      'type': 'Bank',
      'domain': 'hdfcbank.com'
    },
    {
      'country': 'India',
      'name': 'ICICI Bank',
      'type': 'Bank',
      'domain': 'icicibank.com'
    },
    {
      'country': 'India',
      'name': 'Axis Bank',
      'type': 'Bank',
      'domain': 'axisbank.com'
    },
    {
      'country': 'India',
      'name': 'Paytm',
      'type': 'Wallet',
      'domain': 'paytm.com'
    },
    {
      'country': 'India',
      'name': 'PhonePe',
      'type': 'UPI',
      'domain': 'phonepe.com'
    },
    {
      'country': 'India',
      'name': 'Google Pay',
      'type': 'UPI',
      'domain': 'pay.google.com'
    },
    {
      'country': 'India',
      'name': 'Razorpay',
      'type': 'Gateway',
      'domain': 'razorpay.com'
    },
    {
      'country': 'United States',
      'name': 'Chase',
      'type': 'Bank',
      'domain': 'chase.com'
    },
    {
      'country': 'United States',
      'name': 'Bank of America',
      'type': 'Bank',
      'domain': 'bankofamerica.com'
    },
    {
      'country': 'United States',
      'name': 'Wells Fargo',
      'type': 'Bank',
      'domain': 'wellsfargo.com'
    },
    {
      'country': 'United States',
      'name': 'PayPal',
      'type': 'Wallet',
      'domain': 'paypal.com'
    },
    {
      'country': 'United States',
      'name': 'Stripe',
      'type': 'Gateway',
      'domain': 'stripe.com'
    },
    {
      'country': 'United States',
      'name': 'Venmo',
      'type': 'Wallet',
      'domain': 'venmo.com'
    },
    {
      'country': 'United Kingdom',
      'name': 'Barclays',
      'type': 'Bank',
      'domain': 'barclays.co.uk'
    },
    {
      'country': 'United Kingdom',
      'name': 'HSBC UK',
      'type': 'Bank',
      'domain': 'hsbc.co.uk'
    },
    {
      'country': 'United Kingdom',
      'name': 'Lloyds Bank',
      'type': 'Bank',
      'domain': 'lloydsbank.com'
    },
    {
      'country': 'United Kingdom',
      'name': 'Wise',
      'type': 'Global Payment',
      'domain': 'wise.com'
    },
    {
      'country': 'United Kingdom',
      'name': 'Revolut',
      'type': 'Wallet',
      'domain': 'revolut.com'
    },
    {
      'country': 'United Arab Emirates',
      'name': 'Emirates NBD',
      'type': 'Bank',
      'domain': 'emiratesnbd.com'
    },
    {
      'country': 'United Arab Emirates',
      'name': 'First Abu Dhabi Bank',
      'type': 'Bank',
      'domain': 'bankfab.com'
    },
    {
      'country': 'United Arab Emirates',
      'name': 'ADCB',
      'type': 'Bank',
      'domain': 'adcb.com'
    },
    {
      'country': 'United Arab Emirates',
      'name': 'Careem Pay',
      'type': 'Wallet',
      'domain': 'careem.com'
    },
    {
      'country': 'Saudi Arabia',
      'name': 'Al Rajhi Bank',
      'type': 'Bank',
      'domain': 'alrajhibank.com.sa'
    },
    {
      'country': 'Saudi Arabia',
      'name': 'Saudi National Bank',
      'type': 'Bank',
      'domain': 'alahli.com'
    },
    {
      'country': 'Saudi Arabia',
      'name': 'STC Pay',
      'type': 'Wallet',
      'domain': 'stcpay.com.sa'
    },
    {
      'country': 'Bangladesh',
      'name': 'bKash',
      'type': 'Wallet',
      'domain': 'bkash.com'
    },
    {
      'country': 'Bangladesh',
      'name': 'Nagad',
      'type': 'Wallet',
      'domain': 'nagad.com.bd'
    },
    {
      'country': 'Malaysia',
      'name': 'Maybank',
      'type': 'Bank',
      'domain': 'maybank.com'
    },
    {
      'country': 'Malaysia',
      'name': 'Touch n Go eWallet',
      'type': 'Wallet',
      'domain': 'tngdigital.com.my'
    },
    {
      'country': 'Indonesia',
      'name': 'GoPay',
      'type': 'Wallet',
      'domain': 'gopay.co.id'
    },
    {
      'country': 'Indonesia',
      'name': 'DANA',
      'type': 'Wallet',
      'domain': 'dana.id'
    },
    {
      'country': 'Turkey',
      'name': 'Ziraat Bank',
      'type': 'Bank',
      'domain': 'ziraatbank.com.tr'
    },
    {'country': 'Qatar', 'name': 'QNB', 'type': 'Bank', 'domain': 'qnb.com'},
    {
      'country': 'Egypt',
      'name': 'CIB Egypt',
      'type': 'Bank',
      'domain': 'cibeg.com'
    },
    {
      'country': 'Singapore',
      'name': 'DBS',
      'type': 'Bank',
      'domain': 'dbs.com'
    },
    {'country': 'Canada', 'name': 'RBC', 'type': 'Bank', 'domain': 'rbc.com'},
    {
      'country': 'Australia',
      'name': 'Commonwealth Bank',
      'type': 'Bank',
      'domain': 'commbank.com.au'
    },
    {
      'country': 'Japan',
      'name': 'PayPay',
      'type': 'Wallet',
      'domain': 'paypay.ne.jp'
    },
    {
      'country': 'Global',
      'name': 'Visa',
      'type': 'Card Network',
      'domain': 'visa.com'
    },
    {
      'country': 'Global',
      'name': 'Mastercard',
      'type': 'Card Network',
      'domain': 'mastercard.com'
    },
    {
      'country': 'Global',
      'name': 'Payoneer',
      'type': 'Global Payment',
      'domain': 'payoneer.com'
    },
    {
      'country': 'Global',
      'name': 'PayPal',
      'type': 'Global Payment',
      'domain': 'paypal.com'
    },
    {
      'country': 'Global',
      'name': 'Stripe',
      'type': 'Gateway',
      'domain': 'stripe.com'
    },
    {
      'country': 'Global',
      'name': 'Wise',
      'type': 'Global Payment',
      'domain': 'wise.com'
    },
  ];

  List<Map<String, String>> get _visibleCountries {
    final q = _globalPaymentSearch.trim().toLowerCase();
    final list = _globalCountries
        .where((c) => q.isEmpty || c['name']!.toLowerCase().contains(q))
        .toList();
    list.sort((a, b) {
      final priority = {
        'Pakistan': 0,
        'India': 1,
        'Afghanistan': 2,
        'Algeria': 3,
        'Bahrain': 4,
        'Bangladesh': 5,
        'Egypt': 6,
        'Indonesia': 7,
        'Iran': 8,
        'Iraq': 9,
        'Jordan': 10,
        'Malaysia': 11,
        'Maldives': 12,
        'Morocco': 13,
        'Oman': 14,
        'Qatar': 15,
        'Saudi Arabia': 16,
        'Turkey': 17,
        'United Arab Emirates': 18
      };
      return (priority[a['name']] ?? 100).compareTo(priority[b['name']] ?? 100);
    });
    return list;
  }

  List<Map<String, String>> get _visibleProviders {
    final q = _globalPaymentSearch.trim().toLowerCase();
    return _globalProviders.where((p) {
      final countryMatch =
          p['country'] == _selectedPaymentCountry || p['country'] == 'Global';
      final searchMatch =
          q.isEmpty || p.values.any((v) => v.toLowerCase().contains(q));
      return q.isEmpty ? countryMatch : searchMatch;
    }).toList();
  }

  Future<void> _addGlobalProvider() async {
    final nameController = TextEditingController();
    final domainController = TextEditingController();
    String country = _selectedPaymentCountry;
    String type = 'Bank';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: const Text('ADD NEW PROVIDER'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Provider / Bank Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: country,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Country',
                    border: OutlineInputBorder(),
                  ),
                  items: _globalCountries.map((c) {
                    return DropdownMenuItem(
                      value: c['name']!,
                      child: Text(c['name']!),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      refreshDialog(() => country = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(
                    labelText: 'Provider Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    'Bank',
                    'Wallet',
                    'UPI',
                    'Gateway',
                    'Global Payment',
                    'Card Network',
                    'Other',
                  ]
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      refreshDialog(() => type = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: domainController,
                  decoration: const InputDecoration(
                    labelText: 'Website Domain',
                    hintText: 'example.com',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final domain = domainController.text
                    .trim()
                    .replaceFirst(RegExp(r'^https?://'), '')
                    .replaceAll('/', '');
                if (name.isEmpty || domain.isEmpty) return;

                final exists = _globalProviders.any((p) =>
                    p['name']!.toLowerCase() == name.toLowerCase() &&
                    p['country'] == country);
                if (exists) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Provider already exists for this country.')),
                  );
                  return;
                }

                setState(() {
                  _globalProviders.add({
                    'country': country,
                    'name': name,
                    'type': type,
                    'domain': domain,
                  });
                  _selectedPaymentCountry = country;
                  _selectedGlobalProviders.add('$country:$name');
                });
                Navigator.pop(dialogContext);
              },
              child: const Text('ADD PROVIDER'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    domainController.dispose();
  }

  Widget _providerDetailsField(String key, String label,
      {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: ValueKey('${_activeGlobalProvider?['name']}:$key'),
        initialValue: _globalProviderDetailsDraft[key] ?? '',
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: (value) => _globalProviderDetailsDraft[key] = value,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF7FAFB),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFDCE6E8)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFDCE6E8)),
          ),
        ),
      ),
    );
  }

  Widget _providerLogo(Map<String, String> provider, {double size = 29}) {
    final domain = (provider['domain'] ?? '').trim();
    final name = (provider['name'] ?? 'Payment').trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4F5),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFD0E1E4)),
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(
          color: const Color(0xFF176F7C),
          fontSize: size * 0.34,
          fontWeight: FontWeight.w900,
        ),
      ),
    );

    if (domain.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: Image.network(
        'https://logo.clearbit.com/$domain?size=128',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _providerDetailsPopup(Map<String, String> provider) {
    final name = provider['name'] ?? 'Payment Provider';
    final country = provider['country'] ?? _selectedPaymentCountry;
    final type = provider['type'] ?? '';
    final isBank = type.toLowerCase() == 'bank';
    final key = '$country:$name';
    final title = isBank ? 'BANK ACCOUNT DETAILS' : 'ONLINE PAYMENT DETAILS';

    return Container(
      key: ValueKey('details-$key'),
      margin: const EdgeInsets.only(top: 12, bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF4F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFD0AD65), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C18536A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              isBank ? Icons.account_balance_rounded : Icons.language_rounded,
              color: const Color(0xFF176F7C),
              size: 23,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF18536A),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close details',
              onPressed: () => setState(() => _activeGlobalProvider = null),
              icon: const Icon(Icons.close_rounded, color: Color(0xFF64818A)),
            ),
          ]),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F1F3),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(children: [
              _providerLogo(provider, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Color(0xFF203047),
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '$country • $type',
                      style: const TextStyle(
                        color: Color(0xFF64818A),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'SELECTED',
                style: TextStyle(
                  color: Color(0xFF328566),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 13),
          const Text(
            '01 — ACCOUNT HOLDER DETAILS',
            style: TextStyle(
              color: Color(0xFF176F7C),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          _providerDetailsField(
              'accountTitle', 'Account Holder / Account Title'),
          _providerDetailsField('email', 'Email Address',
              keyboardType: TextInputType.emailAddress),
          _providerDetailsField(
            'accountNumber',
            isBank ? 'Account Number / IBAN' : 'Wallet ID / Merchant Account',
          ),
          const SizedBox(height: 3),
          const Text(
            '02 — TRANSACTION DETAILS',
            style: TextStyle(
              color: Color(0xFF176F7C),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          _providerDetailsField('transactionId', 'Transaction ID / Reference'),
          _providerDetailsField('amount', 'Transaction Amount',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true)),
          _providerDetailsField(
              'transactionDate', 'Transaction Date (DD-MM-YYYY)'),
          _providerDetailsField('note', 'Payment Note', maxLines: 2),
          const SizedBox(height: 3),
          const Text(
            '03 — PAYMENT PROOF & VERIFICATION',
            style: TextStyle(
              color: Color(0xFF176F7C),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Receipt upload will be connected in the next integration stage.'),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('UPLOAD RECEIPT / PAYMENT PROOF'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF176F7C),
              side: const BorderSide(color: Color(0xFFD0AD65)),
            ),
          ),
          const SizedBox(height: 5),
          const Row(children: [
            Icon(Icons.pending_outlined, color: Color(0xFFB87550), size: 17),
            SizedBox(width: 6),
            Text(
              'Verification Status: PENDING',
              style: TextStyle(
                color: Color(0xFF9A7044),
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ]),
          const SizedBox(height: 13),
          const Text(
            '04 — ACTION CENTER',
            style: TextStyle(
              color: Color(0xFF176F7C),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text('$name — Details Preview'),
                      content: SingleChildScrollView(
                        child: Text(
                          _globalProviderDetailsDraft.entries
                                  .where((e) => e.value.trim().isNotEmpty)
                                  .map((e) => '${e.key}: ${e.value}')
                                  .join('\n')
                                  .isEmpty
                              ? 'Abhi koi details enter nahi ki gayi.'
                              : _globalProviderDetailsDraft.entries
                                  .where((e) => e.value.trim().isNotEmpty)
                                  .map((e) => '${e.key}: ${e.value}')
                                  .join('\n'),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('CLOSE'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('PREVIEW'),
              ),
              OutlinedButton.icon(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Print feature will be connected during integration.'),
                  ),
                ),
                icon: const Icon(Icons.print_outlined, size: 16),
                label: const Text('PRINT'),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _globalProviderDetailsDraft.clear();
                    _activeGlobalProvider = null;
                  });
                },
                child: const Text('CANCEL'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _savedGlobalProviderDetails[key] =
                        Map<String, String>.from(_globalProviderDetailsDraft);
                    _selectedGlobalProviders.add(key);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$name details saved in this screen.'),
                    ),
                  );
                },
                icon: const Icon(Icons.save_rounded, size: 16),
                label: const Text('SAVE DETAILS'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF176F7C),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Virtual details workspace — no live bank transfer, payment connection or verification is performed.',
            style: TextStyle(color: Color(0xFF789097), fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _bankPaymentPicker() {
    final q = _bankPaymentSearch.trim().toLowerCase();
    final banks = _globalProviders.where((p) {
      final isBank = (p['type'] ?? '').toLowerCase() == 'bank';
      final countryMatch = p['country'] == _selectedPaymentCountry;
      final searchMatch =
          q.isEmpty || p.values.any((v) => v.toLowerCase().contains(q));
      return isBank && countryMatch && searchMatch;
    }).toList();

    return Container(
      margin: const EdgeInsets.only(top: 13, bottom: 13),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF4F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD0AD65), width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C18536A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_rounded,
                  color: Color(0xFF176F7C), size: 24),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'BANK SELECTION',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF18536A),
                    fontSize: 14,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showBankPaymentPicker = false),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF64818A)),
              ),
            ],
          ),
          DropdownButtonFormField<String>(
            initialValue: _selectedPaymentCountry,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Select country',
              filled: true,
              fillColor: const Color(0xFFF4F8FA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: _globalCountries
                .map((c) => DropdownMenuItem<String>(
                      value: c['name']!,
                      child: Text(c['name']!),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedPaymentCountry = value;
                  _activeGlobalProvider = null;
                });
              }
            },
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) => setState(() => _bankPaymentSearch = value),
            decoration: InputDecoration(
              hintText: 'Search bank name...',
              prefixIcon:
                  const Icon(Icons.search_rounded, color: Color(0xFF176F7C)),
              filled: true,
              fillColor: const Color(0xFFF4F8FA),
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${banks.length} banks in $_selectedPaymentCountry',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Color(0xFF64818A),
            ),
          ),
          const SizedBox(height: 8),
          if (banks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'No bank found for this country. Try another search or country.',
                style: TextStyle(color: Color(0xFF64818A), fontSize: 12),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: banks.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.7,
              ),
              itemBuilder: (context, i) {
                final bank = banks[i];
                final key = '${bank['country']}:${bank['name']}';
                final selected = _selectedGlobalProviders.contains(key);
                return InkWell(
                  onTap: () => setState(() {
                    _selectedGlobalProviders.add(key);
                    _activeGlobalProvider = Map<String, String>.from(bank);
                    _globalProviderDetailsDraft.clear();
                    _globalProviderDetailsDraft.addAll(
                      _savedGlobalProviderDetails[key] ?? const {},
                    );
                  }),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFE1F4E9) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF328566)
                            : const Color(0xFFDCE6E8),
                      ),
                    ),
                    child: Row(
                      children: [
                        _providerLogo(bank),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            bank['name']!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF203047),
                            ),
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          size: 17,
                          color: selected
                              ? const Color(0xFF328566)
                              : const Color(0xFF64818A),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (_activeGlobalProvider != null &&
              (_activeGlobalProvider!['type'] ?? '').toLowerCase() == 'bank')
            _providerDetailsPopup(_activeGlobalProvider!),
        ],
      ),
    );
  }

  Widget _globalPaymentPicker() {
    final providers = _visibleProviders;
    return Container(
      margin: const EdgeInsets.only(top: 13, bottom: 13),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFEAF4F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD0AD65), width: 1.6),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1C18536A), blurRadius: 12, offset: Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.public_rounded, color: Color(0xFF176F7C), size: 24),
          const SizedBox(width: 8),
          const Expanded(
              child: Text('GLOBAL PAYMENT DIRECTORY',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF18536A),
                      fontSize: 14))),
          IconButton(
              onPressed: () => setState(() => _showGlobalPaymentPicker = false),
              icon: const Icon(Icons.close_rounded, color: Color(0xFF64818A))),
        ]),
        TextField(
          onChanged: (v) => setState(() => _globalPaymentSearch = v),
          decoration: InputDecoration(
            hintText: 'Search 195 countries, banks, wallets, gateways...',
            prefixIcon:
                const Icon(Icons.search_rounded, color: Color(0xFF176F7C)),
            filled: true,
            fillColor: const Color(0xFFF4F8FA),
            contentPadding: const EdgeInsets.symmetric(vertical: 11),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        const Text('COUNTRIES • SELECT A FLAG',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Color(0xFF64818A))),
        const SizedBox(height: 8),
        SizedBox(
          height: 154,
          child: GridView.builder(
            itemCount: _visibleCountries.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 7,
                crossAxisSpacing: 7,
                childAspectRatio: 2.45),
            itemBuilder: (context, i) {
              final c = _visibleCountries[i];
              final selected = _selectedPaymentCountry == c['name'];
              return InkWell(
                onTap: () =>
                    setState(() => _selectedPaymentCountry = c['name']!),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFDDF2F4) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: selected
                            ? const Color(0xFF159AB0)
                            : const Color(0xFFDCE6E8),
                        width: selected ? 1.5 : 1),
                  ),
                  child: Row(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Image.network(
                            'https://flagcdn.com/w80/${c['code']}.png',
                            width: 25,
                            height: 18,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.flag_rounded, size: 17))),
                    const SizedBox(width: 5),
                    Expanded(
                        child: Text(c['name']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: selected
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: const Color(0xFF203047)))),
                  ]),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Expanded(
              child: Text('BANKS & ONLINE PAYMENT OPTIONS',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF64818A)))),
          Text('${providers.length} options',
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF176F7C))),
        ]),
        const SizedBox(height: 8),
        if (providers.isEmpty)
          const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                  'No listed provider found. Try another country or search.',
                  style: TextStyle(color: Color(0xFF64818A), fontSize: 12)))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: providers.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.7),
            itemBuilder: (context, i) {
              final p = providers[i];
              final key = '${p['country']}:${p['name']}';
              final selected = _selectedGlobalProviders.contains(key);
              return InkWell(
                onTap: () => setState(() {
                  if (selected) {
                    _selectedGlobalProviders.remove(key);
                  } else {
                    _selectedGlobalProviders.add(key);
                  }
                  _activeGlobalProvider = Map<String, String>.from(p);
                  _globalProviderDetailsDraft.clear();
                  _globalProviderDetailsDraft.addAll(
                    _savedGlobalProviderDetails[key] ?? const {},
                  );
                }),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFE1F4E9) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: selected
                            ? const Color(0xFF328566)
                            : const Color(0xFFDCE6E8)),
                  ),
                  child: Row(children: [
                    _providerLogo(p),
                    const SizedBox(width: 7),
                    Expanded(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(p['name']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF203047))),
                          Text('${p['type']} • ${p['country']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 8, color: Color(0xFF64818A))),
                        ])),
                    Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        size: 17,
                        color: selected
                            ? const Color(0xFF328566)
                            : const Color(0xFF64818A)),
                  ]),
                ),
              );
            },
          ),
        if (_activeGlobalProvider != null)
          _providerDetailsPopup(_activeGlobalProvider!),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _addGlobalProvider,
            icon: const Icon(Icons.add_business_rounded, size: 17),
            label: const Text('ADD NEW PROVIDER'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF176F7C),
              side: const BorderSide(color: Color(0xFFD0AD65)),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: Text('${_selectedGlobalProviders.length} methods selected',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF18536A)))),
          ElevatedButton.icon(
            onPressed: _selectedGlobalProviders.isEmpty
                ? null
                : () => setState(() {
                      payment =
                          'Other (${_selectedGlobalProviders.length} selected)';
                      _showGlobalPaymentPicker = false;
                    }),
            icon: const Icon(Icons.check_rounded, size: 17),
            label: const Text('ADD SELECTED'),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF176F7C),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFDCE6E8),
                textStyle:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
          ),
        ]),
        const Text(
            'Provider availability and logos may vary by country. This is a virtual directory; no payment connection is made.',
            style: TextStyle(fontSize: 9, color: Color(0xFF789097))),
      ]),
    );
  }

  final products = [
    {
      'name': 'Premium Product A',
      'sku': 'SKU-1001',
      'price': 2500.0,
      'tag': 'Popular'
    },
    {
      'name': 'Business Product B',
      'sku': 'SKU-1002',
      'price': 1800.0,
      'tag': 'New Arrivals'
    },
    {
      'name': 'Classic Product C',
      'sku': 'SKU-1003',
      'price': 950.0,
      'tag': 'Popular'
    },
  ];
  final cart = <Map<String, dynamic>>[];

  List<Map<String, String>> get _customerOptions => [
        {'name': 'Walk-in Customer', 'id': '—', 'mobile': '—'},
        {'name': 'Ahmed Ali', 'id': 'CUS-1001', 'mobile': '03XX-XXXXXXX'},
        {'name': 'Usman Traders', 'id': 'CUS-1002', 'mobile': '03XX-XXXXXXX'},
        {'name': 'Bilal Ahmed', 'id': 'CUS-1003', 'mobile': '03XX-XXXXXXX'},
      ];

  List<Map<String, String>> get _matchingCustomers {
    final query = customerSearch.trim().toLowerCase();
    final matches = _customerOptions.where((item) {
      return query.isEmpty ||
          item['name']!.toLowerCase().contains(query) ||
          item['id']!.toLowerCase().contains(query) ||
          item['mobile']!.toLowerCase().contains(query);
    }).toList();

    if (!matches.any((item) => item['name'] == customer)) {
      matches.insert(
        0,
        _customerOptions.firstWhere((item) => item['name'] == customer),
      );
    }
    return matches;
  }

  double get subtotal => cart.fold(
      0, (sum, item) => sum + (item['price'] as double) * (item['qty'] as int));
  double get total => subtotal;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) _updateClock();
      },
    );
  }

  void _updateClock() {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    setStateIfMounted(() => liveTime = '$hour:$minute:$second $period');
  }

  void setStateIfMounted(VoidCallback update) {
    if (mounted) setState(update);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deep,
        elevation: 0,
        title: const Text('New Sale POS',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Invoice Preview',
            onPressed: () => setState(() => invoicePreview = !invoicePreview),
            icon: const Icon(Icons.receipt_long_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _header(),
          const SizedBox(height: 14),
          _section(0, 'SELECT CUSTOMER', Icons.person_search_rounded, [
            TextField(
              onChanged: (v) => setState(() => customerSearch = v),
              decoration: _dec(
                'Search by Name / Mobile / Customer ID',
                Icons.search_rounded,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: customer,
              isExpanded: true,
              decoration: _dec(
                'Select saved customer',
                Icons.people_alt_rounded,
              ),
              items: _matchingCustomers
                  .map((item) => DropdownMenuItem<String>(
                        value: item['name'],
                        child: Text(
                          '${item['name']}  •  ${item['id']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    customer = value;
                    customerSearch = '';
                  });
                }
              },
            ),
          ]),
          const SizedBox(height: 14),
          _section(1, 'CUSTOMER HUB', Icons.people_alt_rounded, [
            Row(
              children: [
                Expanded(
                    child: _metalButton(
                  Icons.person_add_alt_1_rounded,
                  'ADD NEW',
                  () => _message('Add New Customer — preview control'),
                  compact: true,
                )),
                const SizedBox(width: 7),
                Expanded(
                    child: _metalButton(
                  Icons.swap_horiz_rounded,
                  'CHANGE',
                  () => _message('Change Customer — use Select Customer above'),
                  compact: true,
                )),
                const SizedBox(width: 7),
                Expanded(
                    child: _metalButton(
                  Icons.menu_book_rounded,
                  'KHATA',
                  () => _message('Customer Khata — preview control'),
                  compact: true,
                )),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              final isWalkIn = customer == 'Walk-in Customer';
              final customerId = isWalkIn
                  ? '—'
                  : customer == 'Ahmed Ali'
                      ? 'CUS-1001'
                      : customer == 'Usman Traders'
                          ? 'CUS-1002'
                          : 'CUS-1003';
              final mobile = isWalkIn
                  ? '—'
                  : customer == 'Ahmed Ali'
                      ? '03XX-XXXXXXX'
                      : customer == 'Usman Traders'
                          ? '03XX-XXXXXXX'
                          : '03XX-XXXXXXX';
              final details = [
                [Icons.person_rounded, 'Customer Name', customer],
                [
                  Icons.phone_iphone_rounded,
                  'Mobile / ID',
                  '$mobile\n$customerId'
                ],
                [
                  Icons.badge_rounded,
                  'Customer Type',
                  isWalkIn ? 'Walk-in' : 'Regular Customer'
                ],
                [
                  Icons.account_balance_wallet_rounded,
                  'Outstanding Balance',
                  isWalkIn ? 'Rs. 0.00' : 'Rs. 35,000.00'
                ],
                [
                  Icons.shopping_bag_rounded,
                  'Lifetime Sales',
                  isWalkIn ? 'Rs. 0.00' : 'Rs. 100,000.00'
                ],
                [
                  Icons.stars_rounded,
                  'Loyalty Points',
                  isWalkIn ? '0 Points' : '650 Points'
                ],
              ];
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: details
                    .map((item) => SizedBox(
                          width: tileWidth,
                          child: _customerInfo(
                            item[0] as IconData,
                            item[1].toString(),
                            item[2].toString(),
                          ),
                        ))
                    .toList(),
              );
            }),
          ]),
          const SizedBox(height: 14),
          _section(2, 'PRODUCT SHOWROOM', Icons.storefront_rounded, [
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: _dec(
                'Search Product / Barcode / SKU',
                Icons.search_rounded,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final c in ['All Products', 'Popular', 'New Arrivals'])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _metalButton(
                        c == 'All Products'
                            ? Icons.grid_view_rounded
                            : c == 'Popular'
                                ? Icons.local_fire_department_rounded
                                : Icons.new_releases_rounded,
                        c.toUpperCase(),
                        () => setState(() => category = c),
                        compact: true,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              final filtered = products.where((p) {
                final q = search.toLowerCase();
                final matchesSearch = q.isEmpty ||
                    p['name'].toString().toLowerCase().contains(q) ||
                    p['sku'].toString().toLowerCase().contains(q);
                final matchesCategory =
                    category == 'All Products' || p['tag'] == category;
                return matchesSearch && matchesCategory;
              }).toList();

              if (filtered.isEmpty) {
                return _empty(
                  'No products found',
                  'Try another product name or SKU.',
                );
              }

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: filtered
                    .map((p) => SizedBox(
                          width: width,
                          child: _product(p),
                        ))
                    .toList(),
              );
            }),
          ]),
          const SizedBox(height: 14),
          _section(3, 'SMART CART (${cart.length} PRODUCTS)',
              Icons.shopping_cart_rounded, [
            if (cart.isEmpty)
              _empty('Your cart is ready',
                  'Select products from Product Showroom to add items.')
            else
              for (int i = 0; i < cart.length; i++) _cartItem(i),
            const SizedBox(height: 8),
            _action(Icons.qr_code_scanner_rounded, 'Scan Barcode'),
            _action(Icons.edit_note_rounded, 'Edit Cart Items'),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFFB9A77B), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 9,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calculate_rounded,
                        color: Color(0xFF967B43), size: 27),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '04 — BILLING DASHBOARD',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                _billingRow('Subtotal', 'Rs. ${subtotal.toStringAsFixed(2)}'),
                _billingRow('Item Discount', 'Rs. 0.00'),
                _billingRow('Bill Discount', 'Rs. 0.00'),
                _billingRow('Tax', 'Rs. 0.00'),
                _billingRow('Withholding Tax', 'Rs. 0.00'),
                _billingRow('Delivery Charges', 'Rs. 0.00'),
                _billingRow('Other Charges', 'Rs. 0.00'),
                _billingRow('Previous Balance', 'Rs. 0.00'),
                const SizedBox(height: 13),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2EBDD),
                    borderRadius: BorderRadius.circular(15),
                    border:
                        Border.all(color: const Color(0xFFC1B18C), width: 1.3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TOTAL NET PAYABLE',
                        style: TextStyle(
                          color: Color(0xFF806A40),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Rs. ${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF806A40),
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFFB9C9CB), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_rounded,
                        color: Color(0xFF176F7C), size: 29),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '05 — PAYMENT CONTROL CENTER',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    _paymentTile(Icons.payments_outlined, 'CASH',
                        const Color(0xFF328566), 'Cash'),
                    _paymentTile(Icons.account_balance_rounded, 'BANK',
                        const Color(0xFF176F7C), 'Bank',
                        onTap: () => setState(() {
                              payment = 'Bank';
                              _showBankPaymentPicker = !_showBankPaymentPicker;
                              _showGlobalPaymentPicker = false;
                              _activeGlobalProvider = null;
                            })),
                    _paymentTile(Icons.credit_card_rounded, 'CARD',
                        const Color(0xFF526B7C), 'Card'),
                    _paymentTile(Icons.account_balance_wallet_outlined,
                        'WALLET', const Color(0xFF9A7B42), 'Wallet'),
                    _paymentTile(Icons.menu_book_rounded, 'UDHAAR',
                        const Color(0xFFB87550), 'Credit / Udhaar'),
                    _paymentTile(Icons.monetization_on_outlined, 'OTHER',
                        const Color(0xFF64818A), 'Other',
                        onTap: () => setState(() {
                              payment = 'Other';
                              _showGlobalPaymentPicker =
                                  !_showGlobalPaymentPicker;
                              _showBankPaymentPicker = false;
                              _activeGlobalProvider = null;
                            })),
                  ],
                ),
                if (_showBankPaymentPicker) _bankPaymentPicker(),
                if (_showGlobalPaymentPicker) _globalPaymentPicker(),
                const SizedBox(height: 13),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F8),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PaymentDetailLine('Received Amount'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Remaining Amount'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Payment Reference'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Payment Notes'),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF176F7C),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: const Text(
                      'SPLIT PAYMENT',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section(6, 'INVOICE STUDIO', Icons.receipt_long_rounded, [
            _studioGrid([
              {'icon': Icons.receipt_long_rounded, 'label': 'Bill Slip'},
              {'icon': Icons.print_rounded, 'label': 'Print'},
              {'icon': Icons.share_rounded, 'label': 'Share'},
              {'icon': Icons.picture_as_pdf_rounded, 'label': 'PDF'},
              {
                'icon': Icons.pause_circle_outline_rounded,
                'label': 'Hold Sale'
              },
              {
                'icon': Icons.check_circle_outline_rounded,
                'label': 'Complete Sale'
              },
            ]),
          ]),
          const SizedBox(height: 14),
          _section(7, 'INVOICE HISTORY', Icons.history_rounded, [
            _historyHeading('Invoice Summary'),
            _historyGrid([
              ['Total Invoices', '0'],
              ['Full Paid', '0'],
              ['Partial Paid', '0'],
              ['Unpaid', '0'],
              ['Udhaar', '0'],
              ['Udhaar Paid', '0'],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Categories'),
            _historyGrid([
              ['All Invoices', ''],
              ['Full Paid', ''],
              ['Partial Paid', ''],
              ['Unpaid', ''],
              ['Udhaar', ''],
              ['Udhaar Paid', ''],
              ['Partially Paid Udhaar', ''],
              ['Overdue Udhaar', ''],
              ['Returned', ''],
              ['Cancelled', ''],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Records — All Details'),
            _historyGrid([
              ['Invoice Number', '—'],
              ['Payment Status', '—'],
              ['Invoice Date', '—'],
              ['Customer Name', '—'],
              ['Total Amount', '—'],
              ['Received Amount', '—'],
              ['Remaining Balance', '—'],
              ['Delivery Charges', '—'],
              ['Other Charges', '—'],
              ['Discount', '—'],
              ['Tax', '—'],
              ['Withholding Tax', '—'],
              ['Paid Amount', '—'],
              ['Unpaid Amount', '—'],
              ['Udhaar Amount', '—'],
              ['Partial Amount', '—'],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Actions'),
            _historyActionGrid([
              ['View', Icons.visibility_rounded],
              ['Print', Icons.print_rounded],
              ['Share', Icons.share_rounded],
              ['Receive Payment', Icons.payments_rounded],
              ['Return', Icons.keyboard_return_rounded],
              ['Cancel', Icons.cancel_outlined],
            ]),
            const SizedBox(height: 12),
            _historyHeading('Invoice Reports'),
            _historyActionGrid([
              ['PDF', Icons.picture_as_pdf_rounded],
              ['Excel', Icons.table_chart_rounded],
              ['Print History', Icons.print_rounded],
              ['Sales Summary', Icons.summarize_rounded],
            ]),
          ]),
          const SizedBox(height: 14),
          _section(8, 'BILL / INVOICE HISTORY', Icons.receipt_rounded, [
            _goldHeading('Bill Status'),
            _goldGrid([
              'All Bills',
              'Paid Bills',
              'Partial Bills',
              'Unpaid Bills',
              'Udhaar Bills',
              'Overdue Bills',
              'Returned Bills',
              'Cancelled Bills',
            ]),
            const SizedBox(height: 14),
            _goldHeading('Bill Records — All Details'),
            _goldGrid([
              'Bill Number',
              'Invoice Number',
              'Payment Status',
              'Bill Date',
              'Customer Name',
              'Total Amount',
              'Received Amount',
              'Remaining Balance',
              'Delivery Charges',
              'Other Charges',
              'Discount',
              'Tax',
              'Withholding Tax',
              'Paid Amount',
              'Unpaid Amount',
              'Udhaar Amount',
              'Partial Amount',
            ]),
            const SizedBox(height: 14),
            _goldHeading('Bill Actions'),
            _goldActionGrid([
              ['View Bill', Icons.visibility_rounded],
              ['Print Bill', Icons.print_rounded],
              ['Share Bill', Icons.share_rounded],
              ['Receive Payment', Icons.payments_rounded],
              ['Return Bill', Icons.keyboard_return_rounded],
              ['Cancel Bill', Icons.cancel_outlined],
            ]),
            const SizedBox(height: 12),
            _goldHeading('Bill Reports'),
            _goldActionGrid([
              ['PDF', Icons.picture_as_pdf_rounded],
              ['Excel', Icons.table_chart_rounded],
              ['Print History', Icons.print_rounded],
              ['Sales Summary', Icons.summarize_rounded],
            ]),
          ]),
          const SizedBox(height: 14),
          if (invoicePreview) _invoicePreview(),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(
                      () => invoicePreview = !invoicePreview,
                    ),
                    icon: const Icon(Icons.receipt_rounded, size: 14),
                    label: const Text(
                      'Preview Bill',
                      maxLines: 1,
                      style:
                          TextStyle(fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF287DB5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 7,
                      ),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _saveSaleVirtual,
                    icon: const Icon(Icons.save_rounded, size: 14),
                    label: const Text(
                      'Save Sale',
                      maxLines: 1,
                      style:
                          TextStyle(fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF198451),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 7,
                      ),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _confirmCancel,
                    icon: const Icon(Icons.close_rounded, size: 14),
                    label: const Text(
                      'Cancel Sale',
                      maxLines: 1,
                      style:
                          TextStyle(fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC34B42),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 7,
                      ),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: gold, width: 1.3),
          boxShadow: const [
            BoxShadow(
                color: Color(0x3318536A), blurRadius: 15, offset: Offset(0, 6))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.15),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: gold)),
                child: const Icon(Icons.point_of_sale_rounded,
                    color: Colors.white, size: 27)),
            const SizedBox(width: 12),
            const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('OmniBizCRM',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900)),
                  Text('5D METALLIC PREMIUM POS',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800)),
                ])),
            const Icon(Icons.auto_awesome_rounded, color: gold),
          ]),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('NEW SALE',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7EE),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF9AD7B1)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: Color(0xFF218653), size: 13),
                    SizedBox(width: 5),
                    Text('READY',
                        style: TextStyle(
                            color: Color(0xFF218653),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .7)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text('SMART BILLING • PREMIUM INVOICE STUDIO',
              style: TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(child: _headerStatus('LIVE TIME', liveTime)),
              const SizedBox(width: 7),
              Expanded(child: _headerStatus('DATE', 'TODAY')),
              const SizedBox(width: 7),
              Expanded(child: _headerStatus('INVOICE', 'AUTO')),
            ],
          ),
        ]),
      );

  Widget _section(int n, String title, IconData icon, List<Widget> children) =>
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: gold.withOpacity(.72), width: 1.25),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1818536A), blurRadius: 10, offset: Offset(0, 4))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: gold, width: .7)),
                child: Icon(icon, color: Colors.white, size: 20)),
            const SizedBox(width: 9),
            Expanded(
                child: Text(
                    n == 0
                        ? title
                        : n == 1
                            ? '01 — $title'
                            : n == 2
                                ? '02 — $title'
                                : '$n. $title',
                    style: const TextStyle(
                        color: deep,
                        fontSize: 13,
                        fontWeight: FontWeight.w900))),
            const Icon(Icons.auto_awesome, color: gold, size: 16),
          ]),
          const SizedBox(height: 14),
          ...children,
        ]),
      );

  Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text,
          style: const TextStyle(
              color: ink, fontWeight: FontWeight.w800, fontSize: 12)));

  Widget _select(
          String value, List<String> items, ValueChanged<String> onChange) =>
      DropdownButtonFormField<String>(
        value: value,
        decoration: _dec('Choose option', Icons.keyboard_arrow_down_rounded),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: (v) {
          if (v != null) onChange(v);
        },
      );

  InputDecoration _dec(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: teal, size: 20),
        filled: true,
        fillColor: const Color(0xFFF5FAFC),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFD0E6ED))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFD0E6ED))),
      );

  Widget _customerInfo(IconData icon, String label, String value) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFEAF6F9)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFB9DDE5)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1018536A), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9F0F4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: deep, size: 16),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 9),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _info(String label, String value) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFC8E8EF))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 10)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  color: ink, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _product(Map<String, dynamic> p) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFF0F8FA)],
          ),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: gold.withOpacity(.75), width: 1.1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1518536A),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 76,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE4F5F8), Color(0xFFC8E8EF)],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFB7DCE5)),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: deep,
                size: 39,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              p['name'].toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              p['sku'].toString(),
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'PKR ${(p['price'] as double).toStringAsFixed(2)}',
              style: const TextStyle(
                color: teal,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _metalButton(
                Icons.add_shopping_cart_rounded,
                'ADD TO CART',
                () => setState(() {
                  final i = cart.indexWhere((e) => e['name'] == p['name']);
                  if (i < 0) {
                    cart.add({
                      'name': p['name'],
                      'price': p['price'],
                      'qty': 1,
                    });
                  } else {
                    cart[i]['qty'] = (cart[i]['qty'] as int) + 1;
                  }
                }),
              ),
            ),
          ],
        ),
      );

  Widget _cartItem(int i) {
    final item = cart[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: const Color(0xFFE8F7FA),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Expanded(
            child: Text(item['name'].toString(),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 12))),
        IconButton(
            onPressed: () => setState(() {
                  final q = item['qty'] as int;
                  if (q > 1) item['qty'] = q - 1;
                }),
            icon: const Icon(Icons.remove_circle_outline, color: teal)),
        Text('${item['qty']}'),
        IconButton(
            onPressed: () =>
                setState(() => item['qty'] = (item['qty'] as int) + 1),
            icon: const Icon(Icons.add_circle_outline, color: teal)),
        IconButton(
            onPressed: () => setState(() => cart.removeAt(i)),
            icon: const Icon(Icons.delete_outline, color: Colors.red)),
      ]),
    );
  }

  Widget _paymentTile(IconData icon, String label, Color color, String value,
          {VoidCallback? onTap}) =>
      InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap ?? () => setState(() => payment = value),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFF0F7F8)],
            ),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: gold.withOpacity(.75), width: 1.3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1218536A),
                blurRadius: 7,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 37),
              const SizedBox(height: 17),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _billingRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF647F87),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _totalCard(String label, String value) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: gold)),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12))),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 19)),
        ]),
      );

  Widget _history(String id, String name, String value) => Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.receipt_rounded, color: teal),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(id,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: deep,
                        fontSize: 11)),
                Text(name, style: const TextStyle(color: ink, fontSize: 11)),
              ])),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: teal, fontSize: 11)),
        ]),
      );

  Widget _empty(String title, String subtitle) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(13)),
        child: Column(children: [
          const Icon(Icons.shopping_basket_rounded, color: teal, size: 34),
          const SizedBox(height: 8),
          Text(title,
              style: const TextStyle(fontWeight: FontWeight.w900, color: deep)),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
        ]),
      );

  Widget _action(IconData icon, String label) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: OutlinedButton.icon(
          onPressed: () => _message('$label — preview control'),
          icon: Icon(icon, size: 17, color: teal),
          label: Text(label,
              style: const TextStyle(
                  color: deep, fontWeight: FontWeight.w800, fontSize: 11)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFB8DDE6)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  Widget _studioGrid(List<Map<String, dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item['label'] as String;
            return SizedBox(
              width: width,
              height: 94,
              child: _studioTile(
                item['icon'] as IconData,
                label,
                () => _studioAction(label),
              ),
            );
          }).toList(),
        );
      });

  Widget _studioTile(IconData icon, String label, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF3F5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFB8C8CC)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFF176F7C), size: 27),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF176F7C),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _historyHeading(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF315765),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  Widget _historyGrid(List<List<String>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: Container(
                constraints: const BoxConstraints(minHeight: 49),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF3F5),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFC4D1D4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item[0],
                      style: const TextStyle(
                        color: Color(0xFF526A70),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item[1].isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item[1],
                        style: const TextStyle(
                          color: Color(0xFF176F7C),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _historyActionGrid(List<List<dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item[0] as String;
            return SizedBox(
              width: width,
              height: 58,
              child: OutlinedButton(
                onPressed: () => _message(
                  '$label — no saved invoice records available.',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF176F7C),
                  backgroundColor: const Color(0xFFEDF3F5),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  side: const BorderSide(color: Color(0xFFB8C8CC)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item[1] as IconData, size: 19),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _goldHeading(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF806B43),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  Widget _goldGrid(List<String> labels) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: labels.map((label) {
            return SizedBox(
              width: width,
              child: Container(
                constraints: const BoxConstraints(minHeight: 47),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EBDD),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFD1C19D)),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF806B43),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _goldActionGrid(List<List<dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item[0] as String;
            return SizedBox(
              width: width,
              height: 58,
              child: OutlinedButton(
                onPressed: () => _message(
                  '$label — no saved bill records available.',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF806B43),
                  backgroundColor: const Color(0xFFF3EBDD),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  side: const BorderSide(color: Color(0xFFD1C19D)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item[1] as IconData, size: 19),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  void _studioAction(String action) {
    switch (action) {
      case 'Bill Slip':
        setState(() => invoicePreview = !invoicePreview);
        break;
      case 'Hold Sale':
        _message('Sale placed on hold in this preview.');
        break;
      case 'Complete Sale':
        _saveSaleVirtual();
        break;
      default:
        _message(
            '$action action is a preview control; no external service is connected.');
    }
  }

  void _saveSaleVirtual() {
    if (cart.isEmpty) {
      _message('Please add at least one product before saving the sale.');
      return;
    }
    _message(
        'Sale validated. Database saving is not connected in this design preview.');
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Sale?'),
        content: const Text(
          'Are you sure you want to leave this sale screen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Sale'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Sale'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.maybePop(context);
    }
  }

  Widget _headerStatus(String label, String value) => Container(
        constraints: const BoxConstraints(minHeight: 57),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold.withOpacity(.9)),
        ),
        child: Column(
          children: [
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                )),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  )),
            ),
          ],
        ),
      );

  Widget _headerChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: gold)),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
      );

  Widget _metalButton(IconData icon, String label, VoidCallback onPressed,
          {bool compact = false}) =>
      Container(
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: gold),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x2218536A), blurRadius: 9, offset: Offset(0, 4))
            ]),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: compact ? 17 : 24),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 5, vertical: 10)
                : const EdgeInsets.all(16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );

  Widget _invoicePreview() =>
      _section(9, 'BILL SLIP PREVIEW', Icons.receipt_long_rounded, [
        _info('OmniBizCRM • Sales Invoice', 'INV-VIRTUAL-001'),
        const SizedBox(height: 8),
        _info('Customer', customer),
        const SizedBox(height: 8),
        _info('Products', '${cart.length} items'),
        const SizedBox(height: 8),
        _totalCard('TOTAL', 'PKR ${total.toStringAsFixed(2)}'),
      ]);

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }
}
