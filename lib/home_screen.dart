import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'colors.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  // Tracking state for Orders tab
  final Set<Marker> _trackingMarkers = {};
  final Set<Polyline> _routePolylines = {};
  final List<LatLng> _routePoints = [];
  int _currentRoutePointIndex = 0;
  Timer? _trackingTimer;

  // Chat state
  final List<ChatMessage> _chatMessages = <ChatMessage>[
    ChatMessage(text: 'Hi! I am your Easy Fuel Assistant. How can I help you today?', isFromUser: false),
  ];
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  // Fuel stations UI state
  bool _showAllStations = false;
  static const List<String> _baseStationNames = [
    'GOIL GHANA',
    'TOTAL ENERGY',
    'STAR OIL',
    'SHELL GHANA',
  ];
  static const List<String> _extraStationNames = [
    'PUMA ENERGY',
    'FRIMPS OIL',
    'ENGEN GHANA',
    'GASO OIL',
    'GOODNESS ENERGY',
    'GLORY OIL',
  ];

  // Fuel prices data with real-time simulation
  final List<Map<String, dynamic>> _fuelPrices = [
    {
      'station': 'GOIL GHANA',
      'petrol': 13.45,
      'diesel': 12.80,
      'lpg': 8.90,
      'lastUpdated': DateTime.now(),
      'trend': 'up', // up, down, stable
    },
    {
      'station': 'TOTAL ENERGY',
      'petrol': 13.52,
      'diesel': 12.85,
      'lpg': 8.95,
      'lastUpdated': DateTime.now(),
      'trend': 'stable',
    },
    {
      'station': 'STAR OIL',
      'petrol': 13.38,
      'diesel': 12.75,
      'lpg': 8.85,
      'lastUpdated': DateTime.now(),
      'trend': 'down',
    },
    {
      'station': 'SHELL',
      'petrol': 13.60,
      'diesel': 12.90,
      'lpg': 9.00,
      'lastUpdated': DateTime.now(),
      'trend': 'up',
    },
    {
      'station': 'PUMA ENERGY',
      'petrol': 13.42,
      'diesel': 12.78,
      'lpg': 8.88,
      'lastUpdated': DateTime.now(),
      'trend': 'stable',
    },
    {
      'station': 'ZEN',
      'petrol': 13.55,
      'diesel': 12.88,
      'lpg': 8.93,
      'lastUpdated': DateTime.now(),
      'trend': 'up',
    },
    {
      'station': 'PETROSOL',
      'petrol': 13.33,
      'diesel': 12.68,
      'lpg': 8.78,
      'lastUpdated': DateTime.now(),
      'trend': 'down',
    },
    {
      'station': 'ALLIED OIL',
      'petrol': 13.47,
      'diesel': 12.81,
      'lpg': 8.89,
      'lastUpdated': DateTime.now(),
      'trend': 'stable',
    },
    {
      'station': 'FRIMPS OIL',
      'petrol': 13.35,
      'diesel': 12.70,
      'lpg': 8.80,
      'lastUpdated': DateTime.now(),
      'trend': 'down',
    },
    {
      'station': 'ENGEN GHANA',
      'petrol': 13.48,
      'diesel': 12.82,
      'lpg': 8.92,
      'lastUpdated': DateTime.now(),
      'trend': 'up',
    },
    {
      'station': 'GASO OIL',
      'petrol': 13.30,
      'diesel': 12.65,
      'lpg': 8.75,
      'lastUpdated': DateTime.now(),
      'trend': 'stable',
    },
  ];
  
  // Initial camera position (Accra, Ghana)
  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(5.5600, -0.2057), // Accra coordinates
    zoom: 12.0,
  );
  
  // Fuel station locations in Accra, Ghana
  final List<Map<String, dynamic>> _fuelStations = [
    {
      'name': 'GOIL GHANA',
      'position': const LatLng(5.5600, -0.2057),
      'address': 'Accra Central',
    },
    {
      'name': 'TOTAL ENERGY',
      'position': const LatLng(5.5700, -0.2157),
      'address': 'Osu, Accra',
    },
    {
      'name': 'STAR OIL',
      'position': const LatLng(5.5500, -0.1957),
      'address': 'East Legon, Accra',
    },
    {
      'name': 'SHELL GHANA',
      'position': const LatLng(5.5800, -0.2257),
      'address': 'Airport Residential, Accra',
    },
  ];

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
    _createFuelStationMarkers();
    _startPriceUpdates();
  }

  @override
  void dispose() {
    _stopTrackingSimulation();
    _chatController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  // Simulate real-time price updates
  void _startPriceUpdates() {
    Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        setState(() {
          for (var price in _fuelPrices) {
            // Simulate small price fluctuations
            final random = (DateTime.now().millisecondsSinceEpoch % 100) / 1000;
            if (price['trend'] == 'up') {
              price['petrol'] = (price['petrol'] + random).toDouble();
              price['diesel'] = (price['diesel'] + random).toDouble();
              price['lpg'] = (price['lpg'] + random).toDouble();
            } else if (price['trend'] == 'down') {
              price['petrol'] = (price['petrol'] - random).toDouble();
              price['diesel'] = (price['diesel'] - random).toDouble();
              price['lpg'] = (price['lpg'] - random).toDouble();
            }
            price['lastUpdated'] = DateTime.now();
          }
        });
      }
    });
  }
  
  Future<void> _requestLocationPermission() async {
    final status = await Permission.location.request();
    if (status.isGranted) {
      setState(() {});
    }
  }
  
  void _createFuelStationMarkers() {
    _markers.clear();
    for (int i = 0; i < _fuelStations.length; i++) {
      final station = _fuelStations[i];
      _markers.add(
        Marker(
          markerId: MarkerId('station_$i'),
          position: station['position'],
          infoWindow: InfoWindow(
            title: station['name'],
            snippet: station['address'],
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        ),
      );
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Widget bodyContent;
    if (_selectedIndex == 0) {
      bodyContent = SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            children: [
              _buildAddressBar(),
              _buildMapSection(),
              _buildWelcomeSection(),
              _buildPlaceOrderButton(),
              _buildFuelStationsSection(),
              const SizedBox(height: 12),
              _buildRecentOrdersSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      );
    } else if (_selectedIndex == 1) {
      bodyContent = _buildChatTab();
    } else if (_selectedIndex == 2) {
      bodyContent = _buildTrackOrderTab();
    } else if (_selectedIndex == 3) {
      bodyContent = _buildFuelPricesTab();
    } else {
      bodyContent = _buildProfileTab();
    }
    return Scaffold(
      backgroundColor: AppColors.white,
      body: bodyContent,
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildAddressBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.send, color: AppColors.primaryOrange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'C-4/456, Janakpuri, New-Delhi-58',
              style: TextStyle(
                color: AppColors.darkGrey,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(Icons.favorite_border, color: AppColors.grey, size: 20),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return Container(
      height: 200,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
              child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: GoogleMap(
            initialCameraPosition: _initialPosition,
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
            },
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
        ),
    );
  }

  Widget _buildWelcomeSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Welcome to Easy Fuel',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primaryOrange,
            child: const Icon(
              Icons.person,
              color: AppColors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceOrderButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ElevatedButton(
        onPressed: () {
          // Handle place order action
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryOrange,
          foregroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Place an order',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFuelStationsSection() {
    final List<String> stationNames = [
      ..._baseStationNames,
      if (_showAllStations) ..._extraStationNames,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Fuel Stations',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _showAllStations = !_showAllStations;
                  });
                },
                child: Text(
                  _showAllStations ? 'See less' : 'See more',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _showAllStations
                ? GridView.builder(
                    key: const ValueKey('grid'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: stationNames.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.6,
                    ),
                    itemBuilder: (context, index) {
                      return _buildFuelStationCard(
                        stationNames[index],
                        Icons.local_gas_station,
                      );
                    },
                  )
                : SizedBox(
                    key: const ValueKey('list'),
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: stationNames.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        return _buildFuelStationCard(
                          stationNames[index],
                          Icons.local_gas_station,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFuelStationCard(String name, IconData icon) {
    return Container(
      width: 120,
      decoration: BoxDecoration(
        color: AppColors.darkGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: AppColors.primaryOrange,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrdersSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Orders',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  'See more',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildRecentOrderCard(),
          const SizedBox(height: 8),
          _buildRecentOrderCard2(),
        ],
      ),
    );
  }

  Widget _buildRecentOrderCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primaryOrange),
            ),
            child: Icon(
              Icons.local_gas_station,
              color: AppColors.primaryOrange,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '10 litre Petrol',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '₹6700',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Delivered',
                    style: TextStyle(
                      color: AppColors.success,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            color: AppColors.grey,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrderCard2() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.warning),
            ),
            child: Icon(
              Icons.local_gas_station,
              color: AppColors.warning,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '15 litre Diesel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '₹8900',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'In Progress',
                    style: TextStyle(
                      color: AppColors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            color: AppColors.grey,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onBottomNavTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.primaryOrange,
        unselectedItemColor: AppColors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'AI',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_gas_station),
            label: 'Fuel Prices',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 2) {
      _startTrackingSimulation();
    } else {
      _stopTrackingSimulation();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildProfileTab() {
    return Container(
      color: const Color(0xFFF6F9F4),
      child: ListView(
        padding: const EdgeInsets.all(0),
        children: [
          // Profile Header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE8F5E9), Color(0xFFF6F9F4)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            padding: const EdgeInsets.only(top: 48, left: 24, right: 24, bottom: 24),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage: AssetImage('assets/images/profile.png'), // Add a profile image asset if available
                  backgroundColor: AppColors.primaryOrange,
                  child: Icon(Icons.person, color: AppColors.white, size: 40),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('McKenzie', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('mckenzie@gmail.com', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Colors.black),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildProfileSectionTitle('General'),
          _buildProfileListTile(Icons.credit_card, 'Payment Method', onTap: () {}),
          _buildProfileListTile(Icons.location_on_outlined, 'Location', onTap: () {}),
          _buildProfileListTile(Icons.language, 'Language', onTap: () {}),
          _buildProfileListTile(
            Icons.notifications_none,
            'Notification',
            trailing: Switch(
              value: true,
              onChanged: (val) {},
              activeColor: AppColors.primaryOrange,
            ),
          ),
          const SizedBox(height: 16),
          _buildProfileSectionTitle('Support'),
          _buildProfileListTile(Icons.feedback_outlined, 'Feedback', onTap: () {}),
          _buildProfileListTile(Icons.share_outlined, 'Share', onTap: () {}),
          _buildProfileListTile(Icons.help_outline, 'Help', onTap: () {}),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.logout),
              label: const Text('Log Out'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryOrange,
                elevation: 0,
                side: BorderSide(color: AppColors.primaryOrange),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildProfileSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );
  }

  Widget _buildProfileListTile(IconData icon, String title, {Widget? trailing, VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryOrange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      tileColor: Colors.white,
      minLeadingWidth: 32,
      shape: const Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
    );
  }

  Widget _buildTrackOrderTab() {
    // Ensure we have a route to display
    if (_routePoints.isEmpty) {
      _initRouteForTracking();
    }
    final CameraPosition camera = CameraPosition(
      target: _routePoints.isNotEmpty ? _routePoints[_currentRoutePointIndex] : _initialPosition.target,
      zoom: 14.0,
    );

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: camera,
          onMapCreated: (controller) {
            _mapController = controller;
          },
          markers: _trackingMarkers,
          polylines: _routePolylines,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
        ),
        Positioned(
          top: 40,
          left: 16,
          right: 16,
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on, color: AppColors.primaryOrange, size: 36),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pilot Travel Centers LLC', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('5508 Lonas Drive, Knoxville, TN 37909, USA', style: TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                  ),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('8 min', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('4.9 km', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Center(
            child: ElevatedButton(
              onPressed: _stopTrackingSimulation,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(32),
                ),
                elevation: 4,
              ),
              child: const Text('End Route', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatTab() {
    return SafeArea(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
            child: const Text(
              'Assistant',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Container(
              color: const Color(0xFFF7F7F7),
              child: ListView.builder(
                controller: _chatScrollController,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                itemCount: _chatMessages.length,
                itemBuilder: (context, index) {
                  final msg = _chatMessages[index];
                  final isUser = msg.isFromUser;
                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(
                        color: isUser ? AppColors.primaryOrange : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(isUser ? 16 : 4),
                          bottomRight: Radius.circular(isUser ? 4 : 16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        msg.text,
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black87,
                          fontSize: 15,
                          height: 1.3,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onSubmitted: (_) => _handleSendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppColors.primaryOrange,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _handleSendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleSendMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatMessages.add(ChatMessage(text: text, isFromUser: true));
      _chatController.clear();
    });
    _scrollChatToBottom();

    // Simulate AI reply
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _chatMessages.add(ChatMessage(text: _generateAiReply(text), isFromUser: false));
      });
      _scrollChatToBottom();
    });
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _generateAiReply(String userText) {
    final text = userText.toLowerCase();
    if (text.contains('order') || text.contains('track')) {
      return 'You can track your order in the Orders tab. I can also notify you when it reaches your location.';
    }
    if (text.contains('price') || text.contains('petrol') || text.contains('diesel')) {
      return 'Today’s indicative prices: Petrol ₹134/L, Diesel ₹120/L. Prices may vary by station.';
    }
    if (text.contains('hello') || text.contains('hi')) {
      return 'Hello! How can I help you with Easy Fuel today?';
    }
    return "I'm here to help with orders, stations, and app support. Ask me anything!";
  }

  void _initRouteForTracking() {
    _routePoints.clear();
    // Simple demo route near Accra
    _routePoints.addAll(const [
      LatLng(5.5600, -0.2057),
      LatLng(5.5615, -0.2070),
      LatLng(5.5630, -0.2090),
      LatLng(5.5650, -0.2110),
      LatLng(5.5670, -0.2130),
      LatLng(5.5690, -0.2150),
      LatLng(5.5710, -0.2165),
    ]);

    // Create polyline
    _routePolylines
      ..clear()
      ..add(Polyline(
        polylineId: const PolylineId('route'),
        points: _routePoints,
        color: AppColors.primaryOrange,
        width: 4,
      ));

    // Create markers
    _trackingMarkers
      ..clear()
      ..add(Marker(
        markerId: const MarkerId('destination'),
        position: _routePoints.last,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Destination'),
      ))
      ..add(Marker(
        markerId: const MarkerId('vehicle'),
        position: _routePoints.first,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Vehicle'),
      ));

    _currentRoutePointIndex = 0;
    setState(() {});
  }

  void _startTrackingSimulation() {
    if (_routePoints.isEmpty) {
      _initRouteForTracking();
    }
    _trackingTimer?.cancel();
    _trackingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentRoutePointIndex >= _routePoints.length - 1) {
        _stopTrackingSimulation();
        return;
      }
      _currentRoutePointIndex += 1;
      final LatLng next = _routePoints[_currentRoutePointIndex];

      // Update vehicle marker
      final markersWithoutVehicle = _trackingMarkers.where((m) => m.markerId.value != 'vehicle').toSet();
      markersWithoutVehicle.add(Marker(
        markerId: const MarkerId('vehicle'),
        position: next,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Vehicle'),
      ));
      _trackingMarkers
        ..clear()
        ..addAll(markersWithoutVehicle);

      // Follow camera
      _mapController?.animateCamera(CameraUpdate.newLatLng(next));

      if (mounted) {
        setState(() {});
      }
    });
  }

  void _stopTrackingSimulation() {
    _trackingTimer?.cancel();
    _trackingTimer = null;
  }

  // New Fuel Prices Tab
  Widget _buildFuelPricesTab() {
    return SafeArea(
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.local_gas_station, color: AppColors.primaryOrange, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fuel Prices',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        'Real-time prices across all stations',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      // Refresh prices
                      for (var price in _fuelPrices) {
                        price['lastUpdated'] = DateTime.now();
                      }
                    });
                  },
                  icon: Icon(Icons.refresh, color: AppColors.primaryOrange),
                ),
              ],
            ),
          ),
          
                      // Price Summary Cards
            Container(
              height: 120,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildPriceSummaryCard('Petrol', _getAveragePrice('petrol').toStringAsFixed(2), '₵/L', Colors.blue),
                  _buildPriceSummaryCard('Diesel', _getAveragePrice('diesel').toStringAsFixed(2), '₵/L', Colors.green),
                  _buildPriceSummaryCard('LPG', _getAveragePrice('lpg').toStringAsFixed(2), '₵/L', Colors.orange),
                ],
              ),
            ),
          
          // Station Prices List - Scrollable
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _fuelPrices.length,
              itemBuilder: (context, index) {
                final price = _fuelPrices[index];
                return _buildStationPriceCard(price);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSummaryCard(String fuelType, String price, String unit, Color color) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            fuelType,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStationPriceCard(Map<String, dynamic> price) {
    final trend = price['trend'] as String;
    final lastUpdated = price['lastUpdated'] as DateTime;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Station Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.local_gas_station,
                  color: AppColors.primaryOrange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      price['station'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      'Last updated: ${_formatTime(lastUpdated)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              _buildTrendIndicator(trend),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Price Details
          Row(
            children: [
              Expanded(
                child: _buildFuelPriceItem('Petrol', price['petrol'], '₵/L', Colors.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFuelPriceItem('Diesel', price['diesel'], '₵/L', Colors.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFuelPriceItem('LPG', price['lpg'], '₵/L', Colors.orange),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFuelPriceItem(String fuelType, double price, String unit, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            fuelType,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            price.toStringAsFixed(2),
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            unit,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendIndicator(String trend) {
    IconData icon;
    Color color;
    
    switch (trend) {
      case 'up':
        icon = Icons.trending_up;
        color = Colors.green;
        break;
      case 'down':
        icon = Icons.trending_down;
        color = Colors.red;
        break;
      default:
        icon = Icons.trending_flat;
        color = Colors.grey;
    }
    
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  // Calculate average price for a fuel type across all stations
  double _getAveragePrice(String fuelType) {
    if (_fuelPrices.isEmpty) return 0.0;
    
    double total = 0.0;
    int count = 0;
    
    for (var price in _fuelPrices) {
      if (price[fuelType] != null) {
        total += price[fuelType];
        count++;
      }
    }
    
    return count > 0 ? total / count : 0.0;
  }
}

class ChatMessage {
  final String text;
  final bool isFromUser;
  const ChatMessage({required this.text, required this.isFromUser});
} 