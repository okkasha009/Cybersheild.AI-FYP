import 'package:flutter/material.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/Screens/user/Dashboard.dart';
import 'package:cybershield_ai/Screens/user/CallHistory.dart';
import 'package:cybershield_ai/Screens/user/SmSHistory.dart';
import 'package:cybershield_ai/Screens/user/Image_Detection.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final Map<int, Widget> _screenCache = <int, Widget>{
    0: const DashboardScreen(),
  };

  Widget _createScreen(int index) {
    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const CallHistoryScreen();
      case 2:
        return const SMSHistoryScreen();
      case 3:
        return const ImageDetectionScreen();
      default:
        return const DashboardScreen();
    }
  }

  void _ensureScreenLoaded(int index) {
    _screenCache.putIfAbsent(index, () => _createScreen(index));
  }

  @override
  Widget build(BuildContext context) {
    _ensureScreenLoaded(_currentIndex);
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List<Widget>.generate(
          4,
          (index) => _screenCache[index] ?? const SizedBox.shrink(),
          growable: false,
        ),
      ),
      bottomNavigationBar: isKeyboardOpen
          ? null
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.brandCyan.withOpacity(0.15),
                    AppColors.brandCyan.withOpacity(0.08),
                  ],
                ),
                border: Border(
                  top: BorderSide(
                    color: AppColors.brandCyan.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandCyan.withOpacity(0.15),
                    blurRadius: 24,
                    offset: const Offset(0, -4),
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        icon: Icons.dashboard_outlined,
                        activeIcon: Icons.dashboard,
                        label: 'Home',
                        index: 0,
                      ),
                      _buildNavItem(
                        icon: Icons.phone_outlined,
                        activeIcon: Icons.phone,
                        label: 'Calls',
                        index: 1,
                      ),
                      _buildNavItem(
                        icon: Icons.sms_outlined,
                        activeIcon: Icons.sms,
                        label: 'SMS',
                        index: 2,
                      ),
                      _buildNavItem(
                        icon: Icons.image_outlined,
                        activeIcon: Icons.image,
                        label: 'Images',
                        index: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final isActive = _currentIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentIndex = index;
            _ensureScreenLoaded(index);
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.brandCyan.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive ? AppColors.brandCyan : AppColors.mutedSteel,
                size: 26,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? AppColors.brandCyan : AppColors.mutedSteel,
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
