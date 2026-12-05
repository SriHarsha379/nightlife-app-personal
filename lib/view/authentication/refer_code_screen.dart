import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utilities/app_color.dart';
import '../../utilities/app_font.dart';

class UseReferCodeScreen extends StatelessWidget {
  static String routeName = "./UseReferCodeScreen";
  const UseReferCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: AppColor.backgroundGradientcolor1,
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // Background blobs
                Positioned(
                  top: -60, left: -60,
                  child: Container(
                    width: size.width * 0.7,
                    height: size.width * 0.7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        const Color(0xFFFF1E8E).withOpacity(0.15),
                        Colors.transparent,
                      ]),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -60, right: -60,
                  child: Container(
                    width: size.width * 0.6,
                    height: size.width * 0.6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        const Color(0xFF9B1FFF).withOpacity(0.15),
                        Colors.transparent,
                      ]),
                    ),
                  ),
                ),
                Column(
                  children: [
                    // Back button
                    Padding(
                      padding: EdgeInsets.only(
                        top: size.height * 0.02,
                        left: size.width * 0.04,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.arrow_back_ios,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.08),
                    // Rocket icon with glow
                    Container(
                      width: size.width * 0.28,
                      height: size.width * 0.28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF1E8E), Color(0xFF9B1FFF)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF1E8E).withOpacity(0.4),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.card_giftcard_rounded,
                        size: size.width * 0.14,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: size.height * 0.04),
                    // Coming Soon pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF1E8E), Color(0xFF9B1FFF)],
                        ),
                      ),
                      child: const Text(
                        'Coming Soon',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.03),
                    Text(
                      'Referral Rewards',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: size.width * 0.07,
                        fontWeight: FontWeight.w800,
                        fontFamily: AppFont.fontFamily,
                      ),
                    ),
                    SizedBox(height: size.height * 0.02),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: size.width * 0.1),
                      child: Text(
                        'Our referral rewards program is launching soon! Invite friends and earn exclusive rewards together.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: size.width * 0.038,
                          height: 1.6,
                          fontFamily: AppFont.fontFamily,
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.05),
                    // Back button
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        margin: EdgeInsets.symmetric(
                            horizontal: size.width * 0.1),
                        padding: EdgeInsets.symmetric(
                            vertical: size.height * 0.018),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: const Text(
                          'Go Back',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
