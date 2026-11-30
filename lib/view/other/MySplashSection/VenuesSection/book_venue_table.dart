// ignore_for_file: must_be_immutable

import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:night_life/controller/venues/venues_details_controller.dart';
import 'package:night_life/controller/members/members_controller.dart';
import 'package:night_life/utilities/app_constant.dart';
import 'package:night_life/utilities/app_language.dart';
import 'package:night_life/view/other/MySplashSection/VenuesSection/venuedetails6_screen.dart';
import 'package:night_life/utilities/page_transition.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../provider/darkmode_provider.dart';
import '../../../../utilities/app_button.dart';
import '../../../../utilities/app_color.dart';
import '../../../../utilities/app_config_provider.dart';
import '../../../../utilities/app_font.dart';
import '../../../../utilities/app_image.dart';

class BookTable extends StatefulWidget {
  String? venueId;

  BookTable({
    super.key,
    this.venueId,
  });

  @override
  State<BookTable> createState() => _BookTableState();
}

class _BookTableState extends State<BookTable> {
  int selectedSlotIndex = -1;
  int dateindex = 0;
  bool coverChargeApplied = true;
  int selectedGuests = 2;
  bool showAllSlots = false;
  String selectedDate = '';
  final GlobalKey _guestDropdownAnchorKey = GlobalKey();

  // "Reservation with friends" — connection IDs invited to this table,
  // picked from the member's accepted connections (MembersController).
  final Set<String> selectedFriendIds = {};
  Offset? _guestTapPosition;
  String currentMonth = '';

  Future<void> _openVenueLocationInMaps(Map<String, dynamic> venueData) async {
    final latitude = venueData['latitude'];
    final longitude = venueData['longitude'];
    final address = (venueData['address'] ?? '').toString().trim();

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

  String _formatBookingDate(String fullDate) {
    try {
      final parsed = DateTime.parse(fullDate);
      return DateFormat('d MMM').format(parsed);
    } catch (_) {
      return fullDate;
    }
  }

  // Generate next 15 dates
  List<Map<String, String>> get dates {
    final now = DateTime.now();
    return List.generate(14, (index) {
      final date = now.add(Duration(days: index));
      final dayNum = DateFormat('dd').format(date);
      final dayName = DateFormat('EEE').format(date);
      final monthName = DateFormat('MMM').format(date).toUpperCase();
      return {
        'day': dayNum,
        'dayName': dayName,
        'month': monthName,
        'fullDate': DateFormat('yyyy-MM-dd').format(date),
      };
    });
  }

  @override
  void initState() {
    super.initState();
    selectedDate = dates[0]['fullDate']!;
    currentMonth = dates[0]['month']!;
    // Fetch venue details and slots for initial date
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.venueId != null && widget.venueId!.isNotEmpty) {
        final controller =
        Provider.of<VenuesDetailsController>(context, listen: false);
        controller.fetchVenuesDetail(context, venueId: widget.venueId!);
      }
      _fetchSlots();
      // For the "invite friends" picker below the guest count.
      Provider.of<MembersController>(context, listen: false)
          .fetchMyMembers(context, type: 'connected');
    });
  }

  void _fetchSlots() {
    if (widget.venueId != null && selectedDate.isNotEmpty) {
      final controller =
      Provider.of<VenuesDetailsController>(context, listen: false);
      controller.fetchVenueSlots(
        context,
        venueId: widget.venueId!,
        date: selectedDate,
      );
    }
  }

  Widget _buildInviteFriendsSection(Size size) {
    return Consumer<MembersController>(
      builder: (context, membersController, _) {
        final connections = membersController.connectedMembers;

        // Nothing to invite from — don't show an empty section.
        if (!membersController.isConnectedMembersLoading &&
            connections.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Invite friends",
                  style: TextStyle(
                    fontFamily: AppFont.fontFamily1,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: AppColor.secondryColor(context),
                  ),
                ),
                if (selectedFriendIds.isNotEmpty)
                  Text(
                    "${selectedFriendIds.length} selected",
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColor.pinkColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            SizedBox(height: size.height * 1.5 / 100),
            if (membersController.isConnectedMembersLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(color: AppColor.pinkColor),
                ),
              )
            else
              SizedBox(
                height: size.height * 11 / 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: connections.length,
                  separatorBuilder: (_, __) =>
                      SizedBox(width: size.width * 3 / 100),
                  itemBuilder: (context, index) {
                    final friend = connections[index];
                    final friendId = (friend is Map ? friend['_id'] : null)
                        ?.toString() ??
                        '';
                    final friendName =
                        (friend is Map ? friend['name'] : null)?.toString() ??
                            'Member';
                    final profileImage =
                        (friend is Map ? friend['profile_image'] : null)
                            ?.toString() ??
                            '';
                    final isSelected = selectedFriendIds.contains(friendId);

                    return GestureDetector(
                      onTap: () {
                        if (friendId.isEmpty) return;
                        setState(() {
                          if (isSelected) {
                            selectedFriendIds.remove(friendId);
                          } else {
                            selectedFriendIds.add(friendId);
                          }
                        });
                      },
                      child: SizedBox(
                        width: size.width * 18 / 100,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: size.width * 15 / 100,
                                  height: size.width * 15 / 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColor.pinkColor
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: profileImage.isNotEmpty
                                        ? Image.network(
                                      '${AppConfigProvider.imageUrl}$profileImage',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Image.asset(
                                            AppImage.userImage1,
                                            fit: BoxFit.cover,
                                          ),
                                    )
                                        : Image.asset(
                                      AppImage.userImage1,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColor.pinkColor,
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              friendName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColor.secondryColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildAdaptiveImage(String url,
      {BoxFit fit = BoxFit.cover, String? fallbackAsset}) {
    if (url.isEmpty) {
      return Image.asset(fallbackAsset ?? AppImage.dummyImageIcon, fit: fit);
    }
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(fallbackAsset ?? AppImage.dummyImageIcon, fit: fit);
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded /
                loadingProgress.expectedTotalBytes!
                : null,
            color: AppColor.buttonColor,
          ),
        );
      },
    );
  }

  void _showGuestSelector(BuildContext context) {
    final anchorContext = _guestDropdownAnchorKey.currentContext;
    if (anchorContext == null) return;
    final RenderBox anchorBox = anchorContext.findRenderObject() as RenderBox;
    final Offset anchorOffset = anchorBox.localToGlobal(Offset.zero);
    final Size anchorSize = anchorBox.size;
    final Size screen = MediaQuery.of(context).size;

    final double dropdownWidth = anchorSize.width;
    final double itemHeight = 35;
    final double maxHeight = screen.height * 0.4;
    final double dropdownHeight =
    ((15 * itemHeight) > maxHeight ? maxHeight : (15 * itemHeight));
    final double popupTop = (_guestTapPosition?.dy ?? anchorOffset.dy)
        .clamp(20.0, screen.height - dropdownHeight - 20.0);

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (dialogContext) {
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => Navigator.pop(dialogContext),
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox(),
                ),
              ),
              Positioned(
                left: anchorOffset.dx,
                top: anchorOffset.dy + anchorSize.height + -73,
                child: Container(
                  width: dropdownWidth,
                  height: dropdownHeight,
                  decoration: BoxDecoration(
                    color: AppColor.primaryColor(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColor.pinkColor.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: 15,
                    itemBuilder: (context, index) {
                      final guestCount = index + 1;
                      final isSelected = selectedGuests == guestCount;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            selectedGuests = guestCount;
                          });
                          Navigator.pop(dialogContext);
                        },
                        child: SizedBox(
                          height: itemHeight,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text(
                                '$guestCount',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontFamily: AppFont.fontFamily,
                                  color: isSelected
                                      ? AppColor.buttonColor
                                      : AppColor.secondryColor(context),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColor.buttonColor
                                        : AppColor.secondryColor(context),
                                    width: 2,
                                  ),
                                ),
                                child: isSelected
                                    ? Center(
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                      AppColor.secondryColor(context),
                                    ),
                                  ),
                                )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
