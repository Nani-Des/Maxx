import 'package:flutter/material.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/widgets/app_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'About Us',
          style: TextStyle(
            color: Color(0xFF0066CC),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        leading: AppBackButton(fallbackRoute: Routes.landing),
        elevation: 2,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Image/Section
            Container(
              width: double.infinity,
              height: 200,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0066CC), Color(0xFF00B4D8)],
                ),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppLogo(size: 120),
                    SizedBox(height: 16),
                    Text(
                      'MAXX Natural Mineral Water',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Content Sections
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSection(
                    'Our Story',
                    'Founded in 2020, MAXX Natural Mineral Water has been at the forefront of revolutionizing water delivery services in Ghana. We started with a simple mission: to make pure, safe  water accessible to everyone.',
                  ),
                  const SizedBox(height: 32),
                  _buildSection(
                    'Our Mission',
                    'To provide high-quality, purified water through an efficient delivery system while maintaining the highest standards of customer service and environmental responsibility.',
                  ),
                  const SizedBox(height: 32),
                  _buildSection(
                    'Quality Assurance',
                    'Every drop of water we deliver undergoes rigorous purification and quality testing processes. We maintain strict adherence to national and international water quality standards.',
                  ),
                  const SizedBox(height: 32),
                  // Stats section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Our Impact',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0066CC),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStat('5K+', 'Happy Customers'),
                            _buildStat('100K+', 'Deliveries'),
                            _buildStat('99.9%', 'Satisfaction'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0066CC),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black87,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStat(String number, String label) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0066CC),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
      ],
    );
  }
}
