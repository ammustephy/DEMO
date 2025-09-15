import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:keficura/Providers/Appointment_Provider.dart';
import 'package:keficura/Screens/Appointments.dart';
import 'package:keficura/Screens/Notifications.dart';
import 'package:keficura/Screens/Profile.dart';
import 'package:provider/provider.dart';

import '../Models/Appointment_Model.dart' hide Appointment;
import '../Providers/News_Provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);
  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  int _idx = 0, _catIdx = -1;

  int _newsIndex = 0;
  int _selectedBottomIndex = 0;

  void _switchAccount() {
    // Show switch account not implemented dialog
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Switch Account'),
        content: const Text('Switch account feature is not implemented yet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))
        ],
      ),
    );
  }

  void _onNav(int i) {
    setState(() => _idx = i);
    switch (i) {
      case 1:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
        break;
      case 2:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const MyAppointmentsPage()));
        break;
      case 3:
        Navigator.push(context, MaterialPageRoute(builder: (_) =>  ProfilePage()));
        break;
      case 0:
      default:
        break;
    }
  }

  final List<_FeatureCardData> _features = [
    _FeatureCardData(
      title: 'Booking',
      iconAsset: 'Assets/Images/booking1.png',
      routeName: '/advance-booking',
    ),
    _FeatureCardData(
      title: 'Appointments',
      iconAsset: 'Assets/Images/appointment1.png',
      routeName: '/my-appointments',
    ),
    _FeatureCardData(
      title: 'Active Medicines',
      iconAsset: 'Assets/Images/Active Medication.png',
      routeName: '', // Not implemented yet
    ),
    _FeatureCardData(
      title: 'Medical Reports',
      iconAsset: 'Assets/Images/medreport1.png',
      routeName: '',
    ),
    _FeatureCardData(
      title: 'Lab Reports',
      iconAsset: 'Assets/Images/labreport.png',
      routeName: '',
    ),
    _FeatureCardData(
      title: 'Radiology Reports',
      iconAsset: 'Assets/Images/Radiology Reports.png',
      routeName: '',
    ),
    _FeatureCardData(
      title: 'Prescriptions',
      iconAsset: 'Assets/Images/prescription.png',
      routeName: '',
    ),
    _FeatureCardData(
      title: 'Bill View',
      iconAsset: 'Assets/Images/Bills.png',
      routeName: '',
    ),
    _FeatureCardData(
      title: 'Discharge Summary',
      iconAsset: 'Assets/Images/Discharge Summery.png',
      routeName: '',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final newsProvider = context.watch<NewsProvider>();
    final apptProvider = context.watch<AppointmentProvider>();

    return Scaffold(
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              tooltip: 'Home',
              icon: Icon(Icons.home,
                  color: _selectedBottomIndex == 0 ? Colors.teal : Colors.grey),
              onPressed: () => _onNav(0),
            ),
            IconButton(
              tooltip: 'Notifications',
              icon: Icon(Icons.notifications,
                  color: _selectedBottomIndex == 1 ? Colors.teal : Colors.grey),
              onPressed: () => _onNav(1),
            ),
            const SizedBox(width: 48), // FAB space
            IconButton(
              tooltip: 'My Appointments',
              icon: Icon(Icons.event_available,
                  color: _selectedBottomIndex == 2 ? Colors.teal : Colors.grey),
              onPressed: () => _onNav(2),
            ),
            IconButton(
              tooltip: 'Profile',
              icon: Icon(Icons.person,
                  color: _selectedBottomIndex == 3 ? Colors.teal : Colors.grey),
              onPressed: () => _onNav(3),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: PhysicalShape(
          elevation: 10,
          color: Colors.white,
          shadowColor: Colors.black38,
          clipper: const ShapeBorderClipper(shape: StadiumBorder()),
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: const ShapeDecoration(shape: StadiumBorder(), color: Colors.white),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(4, (i) {
                const icons = [
                  Icons.home_filled,
                  Icons.notifications_active,
                  Icons.calendar_today,
                  Icons.person_outline,
                ];
                final active = _idx == i;
                return IconButton(
                  icon: Icon(icons[i], color: active ? Colors.black : Colors.grey),
                  onPressed: () => _onNav(i),
                );
              }),
            ),
          ),
        ),
      ),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        title: Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search hospital info',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.switch_account, size: 28, color: Colors.teal),
                tooltip: 'Switch Account',
                onPressed: _switchAccount,
              )
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await newsProvider.fetchNews();
          // could add appointment reload here
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildNewsCarousel(newsProvider.news, _newsIndex),
              apptProvider.activeAppointments.isNotEmpty
                  ? _ActiveAppointmentReminder(apptProvider.activeAppointments.first)
                  : const SizedBox.shrink(),
              _buildFeatureCards(),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNewsCarousel(List<News> newsList, int currentIndex) {
    if (newsList.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 130,
      child: PageView.builder(
        itemCount: newsList.length,
        onPageChanged: (idx) => setState(() => _newsIndex = idx),
        itemBuilder: (context, index) {
          final news = newsList[index];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.teal.shade100,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 3)),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  news.title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.teal.shade800),
                ),
                const SizedBox(height: 6),
                Text(
                  news.date,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.teal.shade700),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeatureCards() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: _features.map((feature) {
          return GestureDetector(
            onTap: () {
              if (feature.routeName.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${feature.title} feature not implemented')),
                );
                return;
              }
              Navigator.pushNamed(context, feature.routeName);
            },
            child: Card(
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Expanded(
                      child: Image.asset(
                        feature.iconAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(Icons.medical_services,
                            size: 40, color: Colors.teal.shade700),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      feature.title,
                      textAlign: TextAlign.center,
                      style:
                      const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FeatureCardData {
  final String title;
  final String iconAsset;
  final String routeName;

  _FeatureCardData(
      {required this.title, required this.iconAsset, required this.routeName});
}

// Active Appointment reminder card
class _ActiveAppointmentReminder extends StatelessWidget {
  final Appointment appointment;

  const _ActiveAppointmentReminder(this.appointment, {Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dateFormatted = DateFormat('EEE, MMM d, y').format(appointment.date);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Card(
        color: Colors.teal.shade50,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          leading: const Icon(Icons.notifications, color: Colors.teal),
          title: Text('Appointment Reminder: ${appointment.department}'),
          subtitle: Text('Date: $dateFormatted\nSlot: ${appointment.slot}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.of(context).pushNamed('/my-appointments');
          },
        ),
      ),
    );
  }
}
