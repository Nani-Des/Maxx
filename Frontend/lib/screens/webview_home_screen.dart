import 'package:flutter/material.dart';
import 'package:optiflow/utils/navigation_helper.dart';

// Clean landing screen with auth-aware navigation
class WebViewHomeScreen extends StatefulWidget {
  const WebViewHomeScreen({super.key});

  @override
  State<WebViewHomeScreen> createState() => _WebViewHomeScreenState();
}

class _WebViewHomeScreenState extends State<WebViewHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MAXX NATURAL MINERAL WATER Portal'),
        actions: [
          IconButton(
            tooltip: 'Services',
            icon: const Icon(Icons.miscellaneous_services_outlined),
            onPressed: () => NavigationHelper.goToServices(context),
          ),
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.search),
            onPressed: () => NavigationHelper.goToAbout(context),
          ),
          IconButton(
            tooltip: 'Contact',
            icon: const Icon(Icons.contact_page),
            onPressed: () => NavigationHelper.goToContact(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Main navigation icons (centered)
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 12,
                ),
                physics: const AlwaysScrollableScrollPhysics(),
                child: Wrap(
                  spacing: 28,
                  runSpacing: 28,
                  alignment: WrapAlignment.center,
                  children: [
                    _iconButton(
                      context,
                      icon: Icons.person,
                      label: 'Customers',
                      onTap: () => NavigationHelper.goToCustomerLogin(context),
                    ),
                    _iconButton(
                      context,
                      icon: Icons.badge,
                      label: 'Employees',
                      onTap: () => NavigationHelper.goToEmployeeLogin(context),
                    ),
                    _iconButton(
                      context,
                      icon: Icons.admin_panel_settings,
                      label: 'Managers',
                      onTap: () => NavigationHelper.goToManagerLogin(context),
                    ),
                    _iconButton(
                      context,
                      icon: Icons.security,
                      label: 'Supervisors',
                      onTap:
                          () => NavigationHelper.gotoSupervisorLogin(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Small app version label
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Text(
              'Version 1.27',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Icon(icon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 140,
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
