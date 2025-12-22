import 'package:flutter/material.dart';
import 'package:optiflow/utils/navigation_helper.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  // TODO: BACKEND INTEGRATION - Replace with actual user data from authentication
  String? customerName = "John Asante"; // Set this after login/backend

  // TODO: BACKEND INTEGRATION - These would be fetched from backend APIs
  List<Map<String, dynamic>>? availableWaterProducts;
  List<Map<String, dynamic>>? customerOrders;
  Map<String, dynamic>? customerProfile;

  bool _loadingProducts = false;
  bool _loadingOrders = false;

  @override
  void initState() {
    super.initState();
    _fetchAvailableProducts();
    _fetchCustomerOrders();
  }

  // TODO: BACKEND INTEGRATION - Replace with actual API call to fetch available water products
  Future<void> _fetchAvailableProducts() async {
    setState(() => _loadingProducts = true);

    // MOCK DATA - Replace with actual API call from
    // Example: final response = await ApiService.getAvailableWaterProducts();
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {
      availableWaterProducts = [
        {
          'id': '1',
          'name': 'Pure Water Sachet',
          'price': 0.50,
          'unit': 'sachet',
          'available': 500,
          'image': null, // TODO: Add product images
        },
        {
          'id': '2',
          'name': 'Pure Water Bag (30 sachets)',
          'price': 12.00,
          'unit': 'bag',
          'available': 50,
          'image': null,
        },
        {
          'id': '3',
          'name': 'Bottled Water 500ml',
          'price': 2.00,
          'unit': 'bottle',
          'available': 200,
          'image': null,
        },
        {
          'id': '4',
          'name': 'Bottled Water 1.5L',
          'price': 4.50,
          'unit': 'bottle',
          'available': 100,
          'image': null,
        },
      ];
      _loadingProducts = false;
    });
  }

  // TODO: BACKEND INTEGRATION - Replace with actual API call to fetch customer orders
  Future<void> _fetchCustomerOrders() async {
    setState(() => _loadingOrders = true);

    // MOCK DATA - Replace with actual API call
    // Example: final response = await ApiService.getCustomerOrders();
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() {
      customerOrders = [
        {
          'id': 'ORD001',
          'date': '2024-07-29',
          'status': 'Delivered',
          'total': 24.00,
          'items': 2,
        },
        {
          'id': 'ORD002',
          'date': '2024-07-28',
          'status': 'Pending',
          'total': 12.00,
          'items': 1,
        },
      ];
      _loadingOrders = false;
    });
  }

  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Water Store',
                style: TextStyle(
                  color: Color(0xFF0066CC),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (customerName != null)
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder:
                        (context) =>
                            _CustomerProfileDialog(name: customerName!),
                  );
                },
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF0066CC),
                  child: Text(
                    _getInitials(customerName!),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0066CC), Color(0xFF4A90E2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back,',
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: (0.9 * 255).toDouble(),
                      ),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    customerName?.split(' ').first ?? 'Customer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Stay hydrated with our fresh water products',
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: (0.8 * 255).toDouble(),
                      ),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Order Water Section
            const Text(
              'Order Water',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Color(0xFF0066CC),
              ),
            ),
            const SizedBox(height: 16),

            // Water Products Grid
            _loadingProducts
                ? const Center(child: CircularProgressIndicator())
                : availableWaterProducts == null ||
                    availableWaterProducts!.isEmpty
                ? const Center(
                  child: Text('No products available at the moment.'),
                )
                : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: availableWaterProducts!.length,
                  itemBuilder: (context, index) {
                    final product = availableWaterProducts![index];
                    return _WaterProductCard(
                      product: product,
                      onOrder: () => _showOrderDialog(product),
                    );
                  },
                ),

            const SizedBox(height: 32),

            // Recent Orders Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Orders',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Color(0xFF0066CC),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // TODO: BACKEND INTEGRATION - Navigate to all orders screen
                    // Example: Navigator.push(context, MaterialPageRoute(builder: (context) => AllOrdersScreen()));
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            _loadingOrders
                ? const Center(child: CircularProgressIndicator())
                : customerOrders == null || customerOrders!.isEmpty
                ? const Center(child: Text('No recent orders.'))
                : Column(
                  children:
                      customerOrders!
                          .take(3) // Show only last 3 orders
                          .map((order) => _OrderCard(order: order))
                          .toList(),
                ),
          ],
        ),
      ),
    );
  }

  void _showOrderDialog(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder:
          (context) => _OrderDialog(
            product: product,
            onOrderPlaced: (quantity) {
              // TODO: BACKEND INTEGRATION - Place order
              // Example: await ApiService.placeOrder(productId, quantity);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Order placed for $quantity ${product['unit']}(s) of ${product['name']}',
                  ),
                ),
              );
              _fetchCustomerOrders(); // Refresh orders
            },
          ),
    );
  }
}

// Customer Profile Dialog Widget
class _CustomerProfileDialog extends StatelessWidget {
  final String name;
  const _CustomerProfileDialog({required this.name});

  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Profile Picture Section
            Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFF0066CC),
                  // TODO: BACKEND INTEGRATION - Replace with actual profile image
                  // backgroundImage: NetworkImage(userProfileImageUrl),
                  child: Text(
                    _getInitials(name),
                    style: const TextStyle(
                      fontSize: 36,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.camera_alt,
                        color: Color(0xFF0066CC),
                        size: 20,
                      ),
                      onPressed: () {
                        // TODO: BACKEND INTEGRATION - Handle profile picture upload
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Profile picture update coming soon!',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Full Name
            Text(
              name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
            const SizedBox(height: 8),

            // Role/Title
            Text(
              'Customer',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Profile Options
            _ProfileOption(
              icon: Icons.person_outline,
              title: 'View Profile',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to profile view
              },
            ),
            _ProfileOption(
              icon: Icons.edit_outlined,
              title: 'Edit Profile',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to profile edit
              },
            ),
            _ProfileOption(
              icon: Icons.shopping_bag_outlined,
              title: 'Order History',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to order history
              },
            ),
            _ProfileOption(
              icon: Icons.location_on_outlined,
              title: 'Delivery Addresses',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to addresses
              },
            ),
            _ProfileOption(
              icon: Icons.payment_outlined,
              title: 'Payment Methods',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to payment methods
              },
            ),
            _ProfileOption(
              icon: Icons.lock_outline,
              title: 'Change Password',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to password change
              },
            ),
            _ProfileOption(
              icon: Icons.help_outline,
              title: 'Help & Support',
              onTap: () {
                Navigator.pop(context);
                // TODO: BACKEND INTEGRATION - Navigate to help
              },
            ),

            const SizedBox(height: 16),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showLogoutDialog(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[50],
                  foregroundColor: Colors.red,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  NavigationHelper.logoutCustomer(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logged out successfully')),
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Logout'),
              ),
            ],
          ),
    );
  }
}

// Profile Option Widget
class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0066CC), size: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

// Water Product Card Widget
class _WaterProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onOrder;

  const _WaterProductCard({required this.product, required this.onOrder});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image Placeholder
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child:
                  product['image'] != null
                      ? Image.network(product['image'], fit: BoxFit.cover)
                      : const Icon(
                        Icons.water_drop,
                        size: 48,
                        color: Color(0xFF0066CC),
                      ),
            ),
          ),

          // Product Details
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'GHS ${product['price'].toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFF0066CC),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${product['available']} available',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: product['available'] > 0 ? onOrder : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066CC),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: const Text(
                        'Order',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Order Card Widget
class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    Color statusColor =
        order['status'] == 'Delivered'
            ? Colors.green
            : order['status'] == 'Pending'
            ? Colors.orange
            : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(
            alpha: (0.18 * 255).toDouble(),
          ),
          child: Icon(
            order['status'] == 'Delivered'
                ? Icons.check_circle
                : Icons.access_time,
            color: statusColor,
          ),
        ),
        title: Text('Order #${order['id']}'),
        subtitle: Text('${order['date']} • ${order['items']} items'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'GHS ${order['total'].toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
            Text(
              order['status'],
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        onTap: () {
          // TODO: BACKEND INTEGRATION - Navigate to order details
          // Example: Navigator.push(context, MaterialPageRoute(builder: (context) => OrderDetailsScreen(orderId: order['id'])));
        },
      ),
    );
  }
}

// Order Dialog Widget
class _OrderDialog extends StatefulWidget {
  final Map<String, dynamic> product;
  final Function(int) onOrderPlaced;

  const _OrderDialog({required this.product, required this.onOrderPlaced});

  @override
  State<_OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<_OrderDialog> {
  int quantity = 1;

  @override
  Widget build(BuildContext context) {
    final double totalPrice = widget.product['price'] * quantity;

    return AlertDialog(
      title: Text('Order ${widget.product['name']}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Price: GHS ${widget.product['price'].toStringAsFixed(2)} per ${widget.product['unit']}',
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Quantity:'),
              Row(
                children: [
                  IconButton(
                    onPressed:
                        quantity > 1 ? () => setState(() => quantity--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text('$quantity'),
                  IconButton(
                    onPressed:
                        quantity < widget.product['available']
                            ? () => setState(() => quantity++)
                            : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Total: GHS ${totalPrice.toStringAsFixed(2)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            widget.onOrderPlaced(quantity);
          },
          child: const Text('Place Order'),
        ),
      ],
    );
  }
}
