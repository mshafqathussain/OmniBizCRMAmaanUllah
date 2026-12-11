import 'package:flutter/material.dart';

class CreateCustomerAccountScreen extends StatefulWidget {
  final Future<String> Function({
    required String businessName,
    required String businessKind,
    required String businessType,
    required String ownerName,
    required String email,
    required String mobile,
    required String address,
    required String password,
  })? onCreateAccount;

  final VoidCallback? onBackToLogin;

  const CreateCustomerAccountScreen({
    super.key,
    this.onCreateAccount,
    this.onBackToLogin,
  });

  @override
  State<CreateCustomerAccountScreen> createState() =>
      _CreateCustomerAccountScreenState();
}

class _CreateCustomerAccountScreenState
    extends State<CreateCustomerAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _businessType = TextEditingController();
  final _businessTypeFocus = FocusNode();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  String _businessKind = 'Shop';
  bool _loading = false;

  static const Color navy = Color(0xFF102A56);
  static const Color green = Color(0xFF16A34A);

  @override
  void dispose() {
    _business.dispose();
    _businessType.dispose();
    _businessTypeFocus.dispose();
    _owner.dispose();
    _email.dispose();
    _mobile.dispose();
    _address.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _password.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: navy),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: green, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: maxLines,
        style: const TextStyle(
          color: Color(0xFF172B4D),
          fontSize: 14,
        ),
        decoration: _decoration(label, icon, suffix: suffix),
      ),
    );
  }

  static const List<String> _businessTypes = [
    "General Store / Kiryana",
    "Supermarket / Departmental Store",
    "Grocery Store",
    "Mini Mart",
    "Wholesale Business",
    "Retail Shop",
    "Cash & Carry",
    "Variety Store",
    "Cosmetics & Beauty Store",
    "Gift Shop",
    "Toy Shop",
    "Crockery & Utensils",
    "Plastic Items Store",
    "Household Items Store",
    "Glassware Store",
    "Clothing / Garments",
    "Men's Clothing",
    "Women's Clothing",
    "Kids Clothing",
    "Shoes / Footwear",
    "Bags & Luggage",
    "Jewelry / Artificial Jewelry",
    "Watches",
    "Tailoring / Boutique",
    "Fabric / Textile Shop",
    "Bridal Wear",
    "Mobile & Accessories",
    "Electronics Store",
    "Home Appliances",
    "Computer & IT Shop",
    "Laptop & Accessories",
    "CCTV & Security Systems",
    "Electrical Store",
    "Solar Energy Products",
    "Networking Equipment",
    "Gaming Accessories",
    "Restaurant",
    "Fast Food",
    "Cafe / Coffee Shop",
    "Bakery",
    "Sweets & Confectionery",
    "Dairy & Milk Shop",
    "Meat / Butcher Shop",
    "Chicken / Poultry Shop",
    "Fruits & Vegetables",
    "Juice & Beverages",
    "Catering Services",
    "Ice Cream Shop",
    "Food Delivery Business",
    "Pharmacy / Medical Store",
    "Medical Equipment",
    "Hospital / Clinic",
    "Dental Clinic",
    "Laboratory",
    "Salon / Barber Shop",
    "Beauty Parlour",
    "Spa & Wellness",
    "Fitness / Gym",
    "Optical Store",
    "Hardware Store",
    "Paint Shop",
    "Sanitary & Plumbing",
    "Building Materials",
    "Cement & Steel",
    "Tiles & Marble",
    "Furniture Store",
    "Wood / Timber",
    "Glass & Aluminium",
    "Interior Decoration",
    "Auto Parts",
    "Motorcycle Parts",
    "Car Accessories",
    "Automobile Showroom",
    "Motorcycle Showroom",
    "Tyre & Battery Shop",
    "Workshop / Garage",
    "Car Wash",
    "Fuel Station",
    "Lubricants & Oils",
    "Books & Stationery",
    "School / College",
    "Academy / Tuition Center",
    "Computer Training Center",
    "Printing & Photocopy",
    "Publishing Business",
    "Online Education",
    "Manufacturing / Factory",
    "Textile Manufacturing",
    "Garments Manufacturing",
    "Food Manufacturing",
    "Plastic Manufacturing",
    "Furniture Manufacturing",
    "Chemical Manufacturing",
    "Packaging Industry",
    "Engineering Workshop",
    "Industrial Supplies",
    "Agriculture / Farming",
    "Seeds & Fertilizers",
    "Pesticides & Agricultural Supplies",
    "Dairy Farm",
    "Poultry Farm",
    "Livestock Farm",
    "Fish Farming",
    "Animal Feed",
    "Agricultural Machinery",
    "Travel Agency",
    "Transport & Logistics",
    "Courier Services",
    "Property / Real Estate",
    "Construction Contractor",
    "Consultancy",
    "Accounting & Tax Services",
    "Marketing / Advertising Agency",
    "Software House",
    "Web Development",
    "Repair & Maintenance",
    "Event Management",
    "Photography / Videography",
    "Security Services",
    "Cleaning Services",
    "Online Store / E-Commerce",
    "Dropshipping",
    "Digital Products",
    "Import / Export",
    "Distribution Business",
    "Trading Company",
    "Rental Business",
    "Warehouse",
    "NGO / Welfare Organization",
    "Other Business",
  ];

  static const Map<String, List<String>> _businessTypeRelated = {
    'grocery': [
      'Grocery Store',
      'Supermarket / Departmental Store',
      'Mini Mart',
      'Wholesale Business',
      'General Store / Kiryana',
      'Cash & Carry'
    ],
    'supermarket': [
      'Supermarket / Departmental Store',
      'Grocery Store',
      'Mini Mart',
      'Cash & Carry'
    ],
    'salon': ['Salon / Barber Shop', 'Beauty Parlour', 'Spa & Wellness'],
    'clothing': [
      'Clothing / Garments',
      "Men's Clothing",
      "Women's Clothing",
      'Kids Clothing',
      'Fabric / Textile Shop'
    ],
    'mobile': [
      'Mobile & Accessories',
      'Electronics Store',
      'Computer & IT Shop',
      'Laptop & Accessories'
    ],
    'medical': [
      'Pharmacy / Medical Store',
      'Medical Equipment',
      'Hospital / Clinic'
    ],
    'restaurant': [
      'Restaurant',
      'Fast Food',
      'Cafe / Coffee Shop',
      'Catering Services'
    ],
  };
  Widget _businessKindSelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 7),
            child: Text(
              'Business Type',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155)),
            ),
          ),
          Row(children: [
            Expanded(
                child: _businessKindOption('Shop', Icons.storefront_rounded)),
            const SizedBox(width: 10),
            Expanded(
                child: _businessKindOption('Company', Icons.apartment_rounded)),
          ]),
        ],
      ),
    );
  }

  Widget _businessKindOption(String value, IconData icon) {
    final selected = _businessKind == value;
    return InkWell(
      onTap: () => setState(() => _businessKind = value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF7FF) : Colors.white,
          border: Border.all(
            color: selected ? const Color(0xFF38BDF8) : const Color(0xFFD7DEE8),
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon,
              size: 18,
              color:
                  selected ? const Color(0xFF0284C7) : const Color(0xFF64748B)),
          const SizedBox(width: 7),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF0369A1)
                      : const Color(0xFF475569))),
        ]),
      ),
    );
  }

  Widget _businessTypeField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: RawAutocomplete<String>(
        textEditingController: _businessType,
        focusNode: _businessTypeFocus,
        displayStringForOption: (option) => option,
        optionsBuilder: (value) {
          final query = value.text.trim().toLowerCase();
          if (query.isEmpty) return const Iterable<String>.empty();

          final matches = _businessTypes
              .where((item) => item.toLowerCase().contains(query))
              .toSet()
              .toList();

          for (final item in _businessTypeRelated[query] ?? const <String>[]) {
            if (!matches.contains(item)) matches.add(item);
          }

          matches.sort((a, b) {
            int score(String item) {
              final name = item.toLowerCase();
              if (name == query) return 0;
              if (name.startsWith(query)) return 1;
              if (name.contains(query)) return 2;
              return 3;
            }

            return score(a).compareTo(score(b));
          });
          return matches.take(12);
        },
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            textCapitalization: TextCapitalization.words,
            validator: (value) => _required(value, 'Business type'),
            style: const TextStyle(color: Color(0xFF172B4D), fontSize: 14),
            decoration: _decoration(
              'Business Type',
              Icons.category_outlined,
              suffix: const Icon(Icons.arrow_drop_down, color: navy),
            ),
            onFieldSubmitted: (_) => onSubmitted(),
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 7,
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 230),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: options.map((option) {
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Text(
                          option,
                          style: const TextStyle(
                            color: Color(0xFF172B4D),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (widget.onCreateAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account registration backend is not connected yet.'),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      await widget.onCreateAccount!(
        businessName: _business.text.trim(),
        businessKind: _businessKind,
        businessType: _businessType.text.trim(),
        ownerName: _owner.text.trim(),
        email: _email.text.trim(),
        mobile: _mobile.text.trim(),
        address: _address.text.trim(),
        password: _password.text,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0B1F42),
              Color(0xFF123B70),
              Color(0xFF087E70),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'OmniBizCRM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Create Your Business Account',
                      style: TextStyle(
                        color: Color(0xFFDCEBFA),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(21),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Create Customer Account',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: navy,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'Enter your business and owner details',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF718096),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 22),
                            _businessKindSelector(),
                            _field(
                              controller: _business,
                              label: 'Business Name',
                              icon: Icons.business_rounded,
                              validator: (v) => _businessKind == 'Shop'
                                  ? _required(v, 'Business name')
                                  : null,
                            ),
                            _businessTypeField(),
                            _field(
                              controller: _owner,
                              label: 'Owner Full Name',
                              icon: Icons.person_outline_rounded,
                              validator: (v) => _required(v, 'Owner name'),
                            ),
                            _field(
                              controller: _email,
                              label: 'Email Address',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: _validateEmail,
                            ),
                            _field(
                              controller: _mobile,
                              label: 'Mobile Number',
                              icon: Icons.phone_android_rounded,
                              keyboardType: TextInputType.phone,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Mobile number is required';
                                }
                                if (v.trim().length < 7) {
                                  return 'Enter a valid mobile number';
                                }
                                return null;
                              },
                            ),
                            _field(
                              controller: _address,
                              label: 'Business Address',
                              icon: Icons.location_on_outlined,
                              maxLines: 2,
                              validator: (v) =>
                                  _required(v, 'Business address'),
                            ),
                            _field(
                              controller: _password,
                              label: 'Password',
                              icon: Icons.lock_outline_rounded,
                              obscureText: _hidePassword,
                              validator: _validatePassword,
                              suffix: IconButton(
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            _field(
                              controller: _confirmPassword,
                              label: 'Confirm Password',
                              icon: Icons.lock_reset_rounded,
                              obscureText: _hideConfirmPassword,
                              validator: _validateConfirmPassword,
                              suffix: IconButton(
                                onPressed: () => setState(
                                  () => _hideConfirmPassword =
                                      !_hideConfirmPassword,
                                ),
                                icon: Icon(
                                  _hideConfirmPassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            SizedBox(
                              height: 51,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: green,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'CREATE ACCOUNT',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: widget.onBackToLogin ??
                                  () => Navigator.maybePop(context),
                              child: const Text(
                                'Already have an account? Login',
                                style: TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Secure Business Account Registration',
                      style: TextStyle(
                        color: Color(0xFFDCEBFA),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
