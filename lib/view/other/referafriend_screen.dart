import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../provider/content_service.dart';
import '../../provider/darkmode_provider.dart';
import '../../provider/user_controller.dart';
import '../../utilities/app_color.dart';
import '../../utilities/app_constant.dart';
import '../../utilities/app_font.dart';
import '../../utilities/app_image.dart';

class ReferAFriend extends StatefulWidget {
  static String routeName = "./ReferAFriendScreen";
  const ReferAFriend({super.key});

  @override
  State<ReferAFriend> createState() => _ReferAFriendState();
}

class _ReferAFriendState extends State<ReferAFriend> {
  String referralCode = "";
  String shareAppUrl = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadShareAppUrl();
    });
  }

  Future<void> _loadShareAppUrl() async {
    fetchAllContent((List data) {
      String url = "";
      for (final item in data) {
        if (AppConstant.deviceType == 'ios' && item['content_type'] == 3) {
          url = (item['content'] ?? item['content_url'] ?? '').toString();
          break;
        }
        if (AppConstant.deviceType == 'android' && item['content_type'] == 4) {
          url = (item['content'] ?? item['content_url'] ?? '').toString();
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        shareAppUrl = url.trim();
      });
    });
  }

  String _buildShareMessage() {
    final code = referralCode.isEmpty ? "Hii" : referralCode;
    final appUrl = shareAppUrl.isEmpty ? "" : "\nDownload app: $shareAppUrl";
    return "Hey! Join me on Hii app.\n"
        "Use my referral code: $code\n"
        "You and I both can get exclusive rewards.$appUrl";
  }

  Future<void> _copyReferralCode() async {
    final code = referralCode.isEmpty ? "" : referralCode;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Referral code copied")),
    );
  }

  Future<void> _shareReferral() async {
    final message = _buildShareMessage();
    await Share.share(message);
  }

  void _openShareBottomSheet() {
    final size = MediaQuery.of(context).size;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            gradient: AppColor.backgroundGradientcolor(context),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(32),
              topRight: Radius.circular(32),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            size.width * 0.06,
            size.height * 0.02,
            size.width * 0.06,
            size.height * 0.035,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Image.asset(
                  AppImage.dashIcon,
                  width: size.width * 0.14,
                  height: size.height * 0.008,
                ),
              ),
              SizedBox(height: size.height * 0.025),
              Text(
                "Invite a Friend",
                style: TextStyle(
                  color: AppColor.secondryColor(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  fontFamily: AppFont.fontFamily,
                ),
              ),
              SizedBox(height: size.height * 0.008),
              Text(
                "Share your referral code and invite friends to join Hii.",
                style: TextStyle(
                  color: AppColor.notificationtextColor(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  fontFamily: AppFont.fontFamily,
                ),
              ),
              SizedBox(height: size.height * 0.025),
              GestureDetector(
                onTap: () async {
                  Navigator.pop(context);
                  await _shareReferral();
                },
                child: Container(
                  width: double.infinity,
                  height: size.height * 0.065,
                  decoration: BoxDecoration(
                    color: AppColor.buttonColor,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "Share Invite",
                    style: TextStyle(
                      color: AppColor.secondryColor(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppFont.fontFamily,
                    ),
                  ),
                ),
              ),
              SizedBox(height: size.height * 0.012),
              GestureDetector(
                onTap: () async {
                  Navigator.pop(context);
                  await _copyReferralCode();
                },
                child: Container(
                  width: double.infinity,
                  height: size.height * 0.06,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(color: AppColor.textfieldfillColor),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "Copy Code",
                    style: TextStyle(
                      color: AppColor.secondryColor(context),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      fontFamily: AppFont.fontFamily,
                    ),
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
      body: Stack(
        children: [
          // Background gradient blobs
          Positioned(top: -80, right: -80,
            child: Container(width: 250, height: 250,
              decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFFFF1E8E).withOpacity(0.15), Colors.transparent])))),
          Positioned(bottom: -60, left: -60,
            child: Container(width: 200, height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFF9B1FFF).withOpacity(0.15), Colors.transparent])))),
          // Content
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size.width * 8 / 100),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon with glow
                  Container(
                    width: size.width * 32 / 100,
                    height: size.width * 32 / 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [const Color(0xFFFF1E8E).withOpacity(0.2), const Color(0xFF9B1FFF).withOpacity(0.2)]),
                      border: Border.all(color: const Color(0xFFFF1E8E).withOpacity(0.4), width: 1.5),
                      boxShadow: [BoxShadow(color: const Color(0xFFFF1E8E).withOpacity(0.2), blurRadius: 30, spreadRadius: 5)],
                    ),
                    child: Icon(Icons.rocket_launch_rounded, size: size.width * 14 / 100, color: const Color(0xFFFF1E8E)),
                  ),
                  SizedBox(height: size.height * 3 / 100),
                  // Coming Soon pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFF1E8E).withOpacity(0.5)),
                      color: const Color(0xFFFF1E8E).withOpacity(0.1),
                    ),
                    child: const Text('✦  COMING SOON  ✦',
                      style: TextStyle(color: Color(0xFFFF1E8E), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 3)),
                  ),
                  SizedBox(height: size.height * 2 / 100),
                  // Title
                  const Text('Rewards & Referrals', textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, height: 1.1,
                      shadows: [Shadow(color: Color(0xFFFF1E8E), blurRadius: 20)])),
                  SizedBox(height: size.height * 2 / 100),
                  // Divider
                  Container(height: 1, width: 60,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFFFF1E8E), Color(0xFF9B1FFF)]))),
                  SizedBox(height: size.height * 2 / 100),
                  // Description
                  Text('Refer your friends & earn exclusive rewards. Big things are coming, stay tuned!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 15, height: 1.6)),
                  SizedBox(height: size.height * 5 / 100),
                  // Go Back button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: size.height * 2 / 100),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFFF1E8E), Color(0xFF9B1FFF)]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: const Color(0xFFFF1E8E).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
                      ),
                      child: const Text('Go Back', textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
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
