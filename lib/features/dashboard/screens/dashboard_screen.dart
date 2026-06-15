import 'package:flutter/material.dart';
import 'package:pulse_hear/features/emergencycontacts/screens/emergency_contacts_screen.dart';
import 'package:pulse_hear/features/home/screens/home_screen.dart';
import 'package:pulse_hear/features/settings/screens/settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  // Tab screens
  final List<Widget> _screens = [
    const HomeScreen(),
    const EmergencyContactsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8ECF4),
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        height: 75,
        margin: const EdgeInsets.only(bottom: 25, left: 20, right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1D1B3F),
          borderRadius: BorderRadius.circular(35),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              icon: Icons.home,
              index: 0,
              label: 'Home',
            ),
            _buildNavItem(
              icon: Icons.contact_phone_rounded,
              index: 1,
              label: 'Contacts',
            ),
            _buildNavItem(
              icon: Icons.settings,
              index: 2,
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required int index,
    required String label,
  }) {
    final isSelected = _currentIndex == index;

    return IconButton(
      icon: Icon(
        icon,
        color: isSelected ? Colors.white : Colors.white54,
        size: 28,
      ),
      onPressed: () {
        setState(() {
          _currentIndex = index;
        });
      },
      splashRadius: 24,
    );
  }
}

