import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../../../../provider/darkmode_provider.dart';
import '/controller/bookingEvent/booking_event_controller.dart';
import '/utilities/app_constant.dart';
import '/utilities/app_language.dart';
import '/view/other/MySplashSection/VenuesSection/reviewbooking_details_screen.dart';
import 'package:night_life/utilities/page_transition.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../controller/eventDetails/events_details_controller.dart';
import '../../../../utilities/app_button.dart';
import '../../../../utilities/app_color.dart';
import '../../../../utilities/app_config_provider.dart';
import '../../../../utilities/url_utils.dart';
import '../../../../utilities/app_font.dart';
import '../../../../utilities/app_image.dart';

class BookEvent extends StatefulWidget {
  const BookEvent({super.key, this.eventId});

  final String? eventId;

  @override
  State<BookEvent> createState() => _BookEventState();
}

class _BookEventState extends State<BookEvent> {
  Future<void> _openEventLocationInMaps(Map<String, dynamic> eventData) async {
    final latitude = eventData['latitude'];
    final longitude = eventData['longitude'];
    final address = (eventData['address'] ?? '').toString().trim();

    Uri? uri;
    if (latitude != null && longitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
    } else if (address.isNotEmpty) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
      );
    }

    if (uri == null) return;

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open location')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final homeController =
          Provider.of<BookingEventDetails>(context, listen: false);
      homeController.fetchPassesData(context, widget.eventId.toString());
    });
  }

  // Set<int> selectedIndexes = {};
  // List<dynamic> selectedTicketsAndCounts = [];
  int selectedPassIndex = 0;
  int selectedGuests = 2;

  // Track which containers are expanded
  bool isEventLayoutExpanded = false;
  bool isProhibitedItemsExpanded = false;
  bool isFAQExpanded = false;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size.width * 8 / 100),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: size.width * 28 / 100,
                height: size.width * 28 / 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF1E8E).withOpacity(0.1),
                  border: Border.all(color: const Color(0xFFFF1E8E).withOpacity(0.3), width: 1.5),
                ),
                child: Icon(Icons.rocket_launch_rounded, size: size.width * 12 / 100, color: const Color(0xFFFF1E8E)),
              ),
              SizedBox(height: size.height * 3 / 100),
              const Text('COMING SOON', style: TextStyle(color: Color(0xFFFF1E8E), fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 4)),
              SizedBox(height: size.height * 1.5 / 100),
              const Text('Online Booking & Payments', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, height: 1.2)),
              SizedBox(height: size.height * 2 / 100),
              Text('We are working hard to bring you a seamless booking experience. Stay tuned!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14, height: 1.6)),
              SizedBox(height: size.height * 4 / 100),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: size.height * 2 / 100),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF1E8E), Color(0xFF9B1FFF)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('Go Back', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
