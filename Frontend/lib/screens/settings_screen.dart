import 'package:flutter/material.dart';
import 'package:optiflow/widgets/theme_provider.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.themeMode == ThemeMode.dark;
    
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(
          color: isDark ? Colors.white : const Color(0xFF0066CC),
        ),
        title: const Text('Settings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: Column(
                children: [
                  Consumer<ThemeProvider>(
                    builder: (context, theme, _) {
                      final isDark = theme.themeMode == ThemeMode.dark;
                      return SwitchListTile(
                        title: const Text("Dark Mode"),
                        subtitle: Text(
                          isDark 
                            ? "Dark theme enabled" 
                            : "Light theme enabled"
                        ),
                        secondary: Icon(
                          isDark 
                            ? Icons.dark_mode 
                            : Icons.light_mode,
                        ),
                        value: isDark,
                        onChanged: (value) => theme.toggleTheme(value),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  // Logout and go to landing
                  NavigationHelper.logout(context);
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.info),
                    title: Text("About"),
                    subtitle: Text("Version 1.0.0"),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text("Privacy Policy"),
                    onTap: () {
                      // TODO: Implement privacy policy view
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text("Terms of Service"),
                    onTap: () {
                      // TODO: Implement terms of service view
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
