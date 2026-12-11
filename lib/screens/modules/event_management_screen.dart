import 'package:flutter/material.dart';

class EventManagementScreen extends StatefulWidget {
  const EventManagementScreen({super.key});

  @override
  State<EventManagementScreen> createState() => _EventManagementScreenState();

  static const Map<String, List<String>> sections = {
    'Event Dashboard': [
      'Today\'s Events',
      'Upcoming Events',
      'Completed Events',
      'Cancelled Events',
      'Total Bookings',
      'Pending Payments',
      'Event Income',
      'Event Expenses',
    ],
    'Events List': [
      'All Events',
      'Upcoming Events',
      'Ongoing Events',
      'Completed Events',
      'Cancelled Events',
      'Search Events',
      'Event Details',
    ],
    'Add New Event': [
      'Event Name',
      'Event Category',
      'Customer Selection',
      'Event Date & Time',
      'Venue Selection',
      'Guest Count',
      'Event Budget',
      'Event Description',
      'Save Event',
    ],
    'Event Booking': [
      'New Booking',
      'Booking Confirmation',
      'Booking Calendar',
      'Advance Booking',
      'Booking Status',
      'Reschedule Booking',
      'Cancel Booking',
      'Booking History',
    ],
    'Customer & Client': [
      'Add Customer',
      'Customer List',
      'Customer Details',
      'Customer Event History',
      'Customer Payments',
      'Customer Outstanding',
      'Customer Feedback',
    ],
    'Event Packages': [
      'Add Package',
      'Package List',
      'Package Categories',
      'Package Pricing',
      'Package Features',
      'Custom Packages',
      'Package Offers',
    ],
    'Event Venue': [
      'Add Venue',
      'Venue List',
      'Venue Details',
      'Venue Capacity',
      'Venue Availability',
      'Venue Pricing',
      'Venue Booking History',
    ],
    'Event Planning': [
      'Event Schedule',
      'Planning Checklist',
      'Event Requirements',
      'Event Budget Plan',
      'Work Assignments',
      'Planning Notes',
      'Event Timeline',
    ],
    'Tasks & Checklist': [
      'Add Task',
      'Task List',
      'Pending Tasks',
      'Completed Tasks',
      'Assign Task',
      'Task Deadline',
      'Task Reminders',
    ],
    'Staff & Team': [
      'Add Event Staff',
      'Staff List',
      'Assign Staff',
      'Staff Attendance',
      'Staff Duties',
      'Staff Payments',
      'Staff Performance',
    ],
    'Vendors & Suppliers': [
      'Add Vendor',
      'Vendor List',
      'Vendor Categories',
      'Vendor Contact Details',
      'Vendor Services',
      'Vendor Payments',
      'Vendor Outstanding',
      'Vendor History',
    ],
    'Catering & Food': [
      'Food Menu',
      'Add Food Items',
      'Catering Packages',
      'Guest Meal Count',
      'Menu Selection',
      'Food Requirements',
      'Catering Expenses',
    ],
    'Decoration & Photography': [
      'Decoration Packages',
      'Decoration Items',
      'Theme Selection',
      'Photography Packages',
      'Video Packages',
      'Service Provider List',
      'Decoration Expenses',
    ],
    'Event Expenses': [
      'Add Expense',
      'Expense List',
      'Expense Categories',
      'Vendor Expenses',
      'Staff Expenses',
      'Transport Expenses',
      'Other Expenses',
      'Expense Summary',
    ],
    'Payments & Receivables': [
      'Receive Payment',
      'Advance Payment',
      'Partial Payment',
      'Full Payment',
      'Customer Due',
      'Refund Payment',
      'Payment History',
      'Payment Methods',
    ],
    'Event Calendar': [
      'Monthly Calendar',
      'Weekly Calendar',
      'Daily Events',
      'Booking Dates',
      'Available Dates',
      'Venue Schedule',
      'Event Reminders',
    ],
    'Event Invoices': [
      'Create Invoice',
      'Invoice List',
      'Invoice Details',
      'Advance Receipt',
      'Payment Receipt',
      'Print Invoice',
      'PDF Invoice',
      'Share Invoice',
    ],
    'Event Reports': [
      'Daily Event Report',
      'Weekly Event Report',
      'Monthly Event Report',
      'Yearly Event Report',
      'Booking Report',
      'Income Report',
      'Expense Report',
      'Profit & Loss',
      'Customer Report',
      'Venue Report',
      'Payment Report',
    ],
    'Customer Number List': [
      'Add Contact',
      'All Customer Numbers',
      'Customer Name',
      'Mobile Number',
      'WhatsApp Number',
      'Alternate Number',
      'Search Contact',
      'Import Contacts',
      'Export Contact List',
      'Call Customer',
      'WhatsApp Customer',
    ],
    'Venue List': [
      'Add New Venue',
      'All Venues',
      'Venue Name',
      'Venue Address',
      'Contact Number',
      'Venue Capacity',
      'Venue Type',
      'Venue Facilities',
      'Venue Photos',
      'Venue Pricing',
      'Available Dates',
      'Booking History',
      'Edit Venue',
      'Deactivate Venue',
    ],
  };

  static const icons = <IconData>[
    Icons.dashboard_outlined,
    Icons.event_note_outlined,
    Icons.add_circle_outline,
    Icons.book_online_outlined,
    Icons.people_outline,
    Icons.card_giftcard_outlined,
    Icons.location_city_outlined,
    Icons.event_available_outlined,
    Icons.checklist_outlined,
    Icons.groups_outlined,
    Icons.storefront_outlined,
    Icons.restaurant_outlined,
    Icons.camera_alt_outlined,
    Icons.receipt_long_outlined,
    Icons.payments_outlined,
    Icons.calendar_month_outlined,
    Icons.receipt_outlined,
    Icons.analytics_outlined,
    Icons.contact_phone_outlined,
    Icons.place_outlined,
  ];
}

class _EventManagementScreenState extends State<EventManagementScreen> {
  int _selectedIndex = 0;

  static const List<Color> _iconColors = [
    Color(0xFF0284C7),
    Color(0xFF7C3AED),
    Color(0xFF16A34A),
    Color(0xFFEA580C),
    Color(0xFFDB2777),
    Color(0xFF0891B2),
    Color(0xFF4F46E5),
    Color(0xFF65A30D),
    Color(0xFFD97706),
    Color(0xFF0F766E),
  ];

  IconData _subOptionIcon(String option) {
    final value = option.toLowerCase();

    if (value.contains('cancel') || value.contains('deactivate'))
      return Icons.cancel_outlined;
    if (value.contains('complete') || value.contains('success'))
      return Icons.check_circle_outline;
    if (value.contains('upcoming') ||
        value.contains('today') ||
        value.contains('date')) return Icons.event_available_outlined;
    if (value.contains('calendar') ||
        value.contains('schedule') ||
        value.contains('timeline')) return Icons.calendar_month_outlined;
    if (value.contains('payment') ||
        value.contains('receipt') ||
        value.contains('advance')) return Icons.payments_outlined;
    if (value.contains('income') || value.contains('profit'))
      return Icons.trending_up;
    if (value.contains('expense') || value.contains('budget'))
      return Icons.receipt_long_outlined;
    if (value.contains('customer') ||
        value.contains('client') ||
        value.contains('guest')) return Icons.people_outline;
    if (value.contains('staff') ||
        value.contains('team') ||
        value.contains('assign')) return Icons.groups_outlined;
    if (value.contains('venue') ||
        value.contains('location') ||
        value.contains('address')) return Icons.location_on_outlined;
    if (value.contains('food') ||
        value.contains('menu') ||
        value.contains('catering') ||
        value.contains('meal')) return Icons.restaurant_menu;
    if (value.contains('photo') ||
        value.contains('video') ||
        value.contains('decoration') ||
        value.contains('theme')) return Icons.camera_alt_outlined;
    if (value.contains('task') ||
        value.contains('checklist') ||
        value.contains('requirement')) return Icons.checklist_outlined;
    if (value.contains('vendor') || value.contains('supplier'))
      return Icons.storefront_outlined;
    if (value.contains('package') || value.contains('offer'))
      return Icons.card_giftcard_outlined;
    if (value.contains('invoice') || value.contains('bill'))
      return Icons.receipt_long_outlined;
    if (value.contains('report') || value.contains('analytics'))
      return Icons.analytics_outlined;
    if (value.contains('search') || value.contains('find')) return Icons.search;
    if (value.contains('contact') ||
        value.contains('number') ||
        value.contains('mobile') ||
        value.contains('call')) return Icons.contact_phone_outlined;
    if (value.contains('whatsapp') ||
        value.contains('message') ||
        value.contains('share')) return Icons.chat_outlined;
    if (value.contains('edit') || value.contains('update'))
      return Icons.edit_outlined;
    if (value.contains('history') || value.contains('details'))
      return Icons.history;
    if (value.contains('reminder') || value.contains('pending'))
      return Icons.notifications_active_outlined;
    if (value.contains('add') ||
        value.contains('new') ||
        value.contains('create')) return Icons.add_circle_outline;
    if (value.contains('list') || value.contains('all'))
      return Icons.view_list_outlined;
    if (value.contains('refund')) return Icons.currency_exchange;
    if (value.contains('print') || value.contains('pdf'))
      return Icons.print_outlined;
    return Icons.event_note_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final entries = EventManagementScreen.sections.entries.toList();
    final selectedEntry = entries[_selectedIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      appBar: AppBar(
        title: const Text('Event Management'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F73),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            elevation: 0,
            color: Colors.white,
            child: const Padding(
              padding: EdgeInsets.all(13),
              child: Row(
                children: [
                  Icon(Icons.event_available,
                      color: Color(0xFF38BDF8), size: 30),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Event Management',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('Events, bookings, planning & services',
                            style:
                                TextStyle(fontSize: 11, color: Colors.black54)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('EVENT MANAGEMENT OPTIONS',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF173F73))),
          const SizedBox(height: 8),
          GridView.builder(
            itemCount: entries.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final selected = _selectedIndex == index;
              final color = _iconColors[index % _iconColors.length];

              return Material(
                color: selected ? const Color(0xFFE0F2FE) : Colors.white,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFFE5EAF0),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(EventManagementScreen.icons[index],
                            color: color, size: 23),
                        const SizedBox(height: 4),
                        Text(
                          entry.key,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.1,
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.w600,
                            color: const Color(0xFF26384A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedEntry.key,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF173F73),
                  ),
                ),
              ),
              Text(
                '${selectedEntry.value.length} options',
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            itemCount: selectedEntry.value.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (context, index) {
              final option = selectedEntry.value[index];
              final color =
                  _iconColors[(index + _selectedIndex) % _iconColors.length];

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5EAF0)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_subOptionIcon(option), color: color, size: 20),
                    const SizedBox(height: 3),
                    Text(
                      option,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        height: 1.1,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
