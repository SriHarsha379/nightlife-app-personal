import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:night_life/commonWidget/booking_success_dialog.dart';
import 'package:night_life/utilities/app_button.dart';
import 'package:night_life/utilities/app_font.dart';
import 'package:night_life/utilities/app_language.dart';
import 'package:night_life/utilities/page_transition.dart';
import 'package:provider/provider.dart';
import '../../../../controller/book_venue/book_venue_controller.dart';
import '../../../../controller/venues/venues_details_controller.dart';
import '../../../../provider/darkmode_provider.dart';
import '../../../../utilities/app_color.dart';
import '../../../../utilities/app_config_provider.dart';
import '../../../../utilities/app_constant.dart';
import '../../../../utilities/app_footer.dart';
import '../../../../utilities/app_image.dart';
import '../../../../utilities/app_snack_bar_toast_message.dart';

class CompletePayment2 extends StatefulWidget {
  final String selectedDateApi;
  final String selectedDateLabel;
  final String selectedSlotTime;
  final int selectedGuests;
  final bool coverChargeApplied;
  final String fullName;
  final String countryCode;
  final String phoneNumber;
  final String email;
  final String cityName;
  final String specialRequest;
  final String transactionId;
  final List<String> selectedFriendIds;
  const CompletePayment2({
    super.key,
    this.selectedDateApi = '',
    this.selectedDateLabel = '',
    this.selectedSlotTime = '',
    this.selectedGuests = 2,
    required this.coverChargeApplied,
    this.fullName = '',
    this.countryCode = '+91',
    this.phoneNumber = '',
    this.email = '',
    this.cityName = '',
    this.specialRequest = '',
    this.transactionId = '',
    this.selectedFriendIds = const [],
  });

  @override
  State<CompletePayment2> createState() => _CompletePayment2State();
}

class _CompletePayment2State extends State<CompletePayment2>
    with TickerProviderStateMixin {
  bool isCouponSelected = false;
  bool isBookingFeeExpanded = false;
  final TextEditingController couponController = TextEditingController();
  double discountAmount = 0;

  // ── Coupon popup animations ──
  late AnimationController _popupController;
  late AnimationController _checkmarkController;
  late Animation<double> _popupScaleAnimation;
  late Animation<double> _popupFadeAnimation;
  late Animation<double> _checkmarkAnimation;

  bool _showCouponPopup = false;
  String _appliedCouponCode = '';
  double _appliedDiscountPercent = 0;

  @override
  void initState() {
    super.initState();

    // Coupon popup
    _popupController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _checkmarkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _popupScaleAnimation =
        CurvedAnimation(parent: _popupController, curve: Curves.elasticOut);
    _popupFadeAnimation =
        CurvedAnimation(parent: _popupController, curve: Curves.easeIn);
    _checkmarkAnimation = CurvedAnimation(
        parent: _checkmarkController, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    couponController.dispose();
    _popupController.dispose();
    _checkmarkController.dispose();
    super.dispose();
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  num _toApiAmount(double value) {
    return value % 1 == 0
        ? value.toInt()
        : double.parse(value.toStringAsFixed(2));
  }

  String _formatAmount(double value) {
    if (value % 1 == 0) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  String get bookingSummary {
    final String date = widget.selectedDateLabel.trim();
    final String slot = widget.selectedSlotTime.trim();
    final String guests = '${widget.selectedGuests} guests';
    if (date.isEmpty && slot.isEmpty) return '\u00B7 $guests';
    if (date.isEmpty) return '$slot \u00B7 $guests';
    if (slot.isEmpty) return '$date \u00B7 $guests';
    return '$date at $slot \u00B7 $guests';
  }

  // ── Coupon popup logic ──
  void _showCouponSuccessPopup(
      String code, double discountPercent, double savedAmount) {
    setState(() {
      _showCouponPopup = true;
      _appliedCouponCode = code;
      _appliedDiscountPercent = discountPercent;
    });
    _popupController.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _checkmarkController.forward(from: 0);
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) _dismissCouponPopup();
    });
  }

  void _dismissCouponPopup() {
    _popupController.reverse().then((_) {
      if (mounted) setState(() => _showCouponPopup = false);
    });
  }

  // ── Booking success dialog popup ──
  void _showBookingSuccess(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => BookingSuccessDialog(
        message: message,
        onDone: () {
          Navigator.push(
            context,
            PageTransition(
              type: PageTransitionType.rightToLeftWithFade,
              child: const MyAppFooter(initialIndex: 0),
              duration: const Duration(milliseconds: 400),
            ),
          );
        },
      ),
    );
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
