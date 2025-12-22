import 'package:flutter/material.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/widgets/app_back_button.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Our Services',
          style: TextStyle(
            color: Color(0xFF0066CC),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        leading: AppBackButton(fallbackRoute: Routes.landing),
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0066CC), Color(0xFF00B4D8)],
                ),
              ),
              child: const Column(
                children: [
                  Text(
                    'Premium Water Services',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Experience excellence in water delivery and management',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            // Services Grid
            Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  _buildServiceCard(
                    'Water Delivery',
                    'Regular delivery of pure water to your doorstep',
                    Icons.local_shipping,
                  ),
                  _buildServiceCard(
                    'Quality Testing',
                    'Regular water quality checks and certifications',
                    Icons.science,
                  ),
                  _buildServiceCard(
                    'Bulk Supply',
                    'Large volume water supply for events and businesses',
                    Icons.inventory_2,
                  ),
                  _buildServiceCard(
                    '24/7 Support',
                    'Round-the-clock customer service and support',
                    Icons.support_agent,
                  ),
                  _buildServiceCard(
                    'Subscription Plans',
                    'Flexible water delivery subscription options',
                    Icons.assignment,
                  ),
                  _buildServiceCard(
                    'Emergency Delivery',
                    'Quick response emergency water delivery service',
                    Icons.emergency,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(String title, String description, IconData icon) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: const Color(0xFF0066CC)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
