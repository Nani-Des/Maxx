import 'package:flutter/material.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Contact Us',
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
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0066CC), Color(0xFF00B4D8)],
                ),
              ),
              child: const Column(
                children: [
                  Icon(Icons.contact_support, size: 60, color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Get in Touch',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "We're here to help and answer any questions you might have",
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            // Contact Methods
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Direct Contact Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Direct Contact',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0066CC),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Phone
                          ListTile(
                            leading: const Icon(
                              Icons.phone,
                              color: Colors.green,
                            ),
                            title: const Text('Phone'),
                            subtitle: const Text('+233 59 136 1905'),
                            onTap: () => _launchUrl('tel:+233591361905'),
                          ),
                          // Email
                          ListTile(
                            leading: const Icon(Icons.email, color: Colors.red),
                            title: const Text('Email'),
                            subtitle: const Text('eahene@gmail.com'),
                            onTap: () => _launchUrl('mailto:eahene@gmail.com'),
                          ),
                          // Location
                          const ListTile(
                            leading: Icon(
                              Icons.location_on,
                              color: Colors.blue,
                            ),
                            title: Text('Address'),
                            subtitle: Text('PMB, UPO, KNUST,'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Social Media Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Social Media & Messaging',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0066CC),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // WhatsApp
                          ListTile(
                            leading: FaIcon(
                              FontAwesomeIcons.whatsapp,
                              color: Colors.green,
                            ),
                            title: const Text('WhatsApp'),
                            subtitle: const Text('+233 59 136 1905'),
                            onTap:
                                () => _launchUrl('https://wa.me/233591361905'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Business Hours Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Business Hours',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0066CC),
                            ),
                          ),
                          SizedBox(height: 16),
                          ListTile(
                            leading: Icon(
                              Icons.access_time,
                              color: Color(0xFF0066CC),
                            ),
                            title: Text('Monday - Saturday'),
                            subtitle: Text('6:00 AM - 5:00 PM'),
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.access_time,
                              color: Color(0xFF0066CC),
                            ),
                            title: Text('Sunday & Holidays'),
                            subtitle: Text('Closed'),
                          ),
                        ],
                      ),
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
}
