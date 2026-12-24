import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:night_life/view/authentication/login_screen.dart';
import 'package:night_life/view/welcomescreens/app_onboarding_screen.dart';
import 'package:night_life/utilities/page_transition.dart';
import 'package:provider/provider.dart';

import '../../provider/socket_provider.dart';
import '../../view/authentication/otp_verify_screen.dart';
import '../../view/other/city_Preference/citypreference_screen.dart';
import '../../view/other/city_Preference/music_genres.dart';
import '../../view/other/city_Preference/stay_connected_otp_verification.dart';
import '../../view/other/city_Preference/stay_connected_screen.dart';
import '../../utilities/app_color.dart';
import '../../utilities/app_constant.dart';
import '../../utilities/app_footer.dart';
import '../../utilities/app_image.dart';
import '../../utilities/auth_session_service.dart';
import '../../utilities/session_manager.dart';
import '../../provider/common_sharedpreferences.dart';
import '../../provider/user_controller.dart';
import '../../controller/home/home_controller.dart';
import '../../controller/my_profile/get_my_profile.dart';
import '../../controller/my_profile/get_my_swipe_profile_controller.dart';

class Splash extends StatefulWidget {
  static String routeName = './Splash';

  const Splash({super.key});

  @override
  _SplashState createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  // Guard: ensures navigation only happens once, even if async tasks overlap.
  bool _hasNavigated = false;

  // FIXED: splash now plays a real video instead of the old GIF. The
  // controller's own duration drives how long we wait before navigating
  // away, so it stays correctly timed even if the video length changes
  // later — no more hardcoded milliseconds tied to one specific asset.
  late final VideoPlayerController _videoController;
  late final Future<void> _videoInitFuture;

  // FIXED (round 2): the logo now stays visible underneath for the whole
  // splash, so there's no blank gap while the video is still loading. Once
  // the video is ready, it fades in on top over the logo instead of
  // popping in abruptly — no flash, no gap, on any device. _videoReady
  // gates whether the video layer exists in the tree at all (it can't be
  // built before the controller initializes); _videoVisible is flipped a
  // frame later so AnimatedOpacity has an actual 0→1 transition to
  // animate, rather than appearing already at full opacity.
  bool _videoReady = false;
  bool _videoVisible = false;

  bool _isTokenExpired(String token) {
    return SessionManager.isTokenExpired(token);
  }

  int _parseSignupStep(dynamic stepValue) {
    if (stepValue is int) return stepValue;
    if (stepValue is String) return int.tryParse(stepValue) ?? 0;
    return 0;
  }

  // Safe navigate — only navigates once, guards against mounted + double-nav.
  void _safeNavigate(Widget child) {
    if (_hasNavigated) return;
    if (!mounted) return;
    _hasNavigated = true;
    Navigator.pushReplacement(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeftWithFade,
        child: child,
        duration: const Duration(milliseconds: 400),
      ),
    );
  }

  Future<void> _clearSessionAndNavigateUnauthenticated(
      UserController userController,
      HomeController homeController,
      ProfileController profileController,
      GetMySwipeProfileController swipeProfileController,
      ) async {
    AppConstant.token = '';
    userController.reset();
    homeController.clearAllData();
    profileController.clearProfileData();
    swipeProfileController.resetState();
    await SessionManager.clearAuthSession(signOutFromFirebase: true);
    await _navigateToUnauthenticatedEntry();
  }

  void _navigateForAuthenticatedUser(Map<String, dynamic> userData) {
    final bool isVerified =
        userData['is_verified'] ?? userData['isEmailVerified'] ?? false;
    final bool isProfileCompleted = userData['is_profile_completed'] ??
        userData['isProfileCompleted'] ??
        false;
    final bool isAnotherEmailVerify =
        userData['is_another_email_verify'] == true;
    final String anotherEmail = (userData['another_email'] ?? '').toString();
    final int signupStep = _parseSignupStep(userData['signup_step']);

    if (signupStep >= 3 &&
        anotherEmail.trim().isNotEmpty &&
        !isAnotherEmailVerify) {
      _safeNavigate(StayConnectedOTPVerify(
        isEmail: true,
        email: anotherEmail,
      ));
      return;
    }
    if (isProfileCompleted) {
      _safeNavigate(const MyAppFooter(initialIndex: 0));
      return;
    }
    if (signupStep >= 3) {
      _safeNavigate(StayConnectedScreen());
      return;
    }
    if (signupStep == 2) {
      _safeNavigate(const MusicGenresScreen());
      return;
    }
    if (signupStep == 1 && isVerified) {
      _safeNavigate(const CityPreference());
      return;
    }
    if (signupStep == 1 && !isVerified) {
      _safeNavigate(OtpVerify(
        mobile: userData['phone_number']?.toString() ?? '',
      ));
      return;
    }
    _safeNavigate(const LoginScreen());
  }

  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.asset(AppImage.splashVideo);
    _videoInitFuture = _videoController.initialize().then((_) async {
      if (!mounted) return;
      setState(() => _videoReady = true);
      // Let the video layer enter the tree at opacity 0 first, then flip
      // it visible on the next frame — this is what gives AnimatedOpacity
      // an actual transition to animate instead of appearing pre-faded-in.
      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;
      setState(() => _videoVisible = true);
      _videoController.play();
    }).catchError((_) {
      // Video failed to initialize — _videoReady stays false, so the logo
      // underneath simply remains the whole splash, nothing else to do.
    });
    _checkLoginStatus();
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    // Was a hardcoded 2.2s delay, timed to match the old GIF's exact
    // runtime. Now waits for the real splash video to finish loading and
    // playing out, so the delay always matches whatever video is actually
    // bundled, instead of a number tied to a specific old animation.
    await _videoInitFuture;
    final videoDuration = _videoController.value.duration;
    await Future.delayed(
      videoDuration > Duration.zero
          ? videoDuration
          : const Duration(milliseconds: 2200),
    );

    if (!mounted) return;

    final cachedData = await SessionManager.readCachedUserDetailsMap();
    final cachedToken = SessionManager.extractToken(cachedData);
    print('🔍 CACHE CHECK  → keys: ${cachedData.keys.toList()}');
    print('🔍 HAS AUTH USER → ${SessionManager.hasAuthenticatedUser}');
    print('🔍 TOKEN IN CACHE → ${cachedToken.isEmpty ? "EMPTY ❌" : "${cachedToken.substring(0, cachedToken.length.clamp(0, 20))}... ✅"}');
    print('🔍 TOKEN EXPIRED? → ${cachedToken.isEmpty ? "N/A" : SessionManager.isTokenExpired(cachedToken)}');

    final userController = Provider.of<UserController>(context, listen: false);
    final homeController = Provider.of<HomeController>(context, listen: false);
    final profileController =
    Provider.of<ProfileController>(context, listen: false);
    final swipeProfileController =
    Provider.of<GetMySwipeProfileController>(context, listen: false);

    try {
      // Email/password members have NO Firebase user (anonymous Firebase sign-in
      // is disabled in the Firebase project) but a valid backend login. Only
      // treat as logged out when BOTH are missing - this used to log every
      // email-login member out on every app launch.
      final hasBackendSession =
          cachedToken.isNotEmpty && !SessionManager.isTokenExpired(cachedToken);
      if (!SessionManager.hasAuthenticatedUser && !hasBackendSession) {
        print('🔍 DECISION → No Firebase user and no valid login, going to unauthenticated ❌');
        await _clearSessionAndNavigateUnauthenticated(
          userController,
          homeController,
          profileController,
          swipeProfileController,
        );
        return;
      }

      if (SessionManager.hasAuthenticatedUser) {
        print('🔍 DECISION → Firebase user found, refreshing token...');
        try {
          await SessionManager.getFreshFirebaseIdToken(forceRefresh: true);
          print('🔍 TOKEN REFRESH → Success ✅');
        } on SessionExpiredAuthException {
          print('🔍 TOKEN REFRESH → SessionExpiredAuthException ❌');
          if (!mounted) return; // ← GUARD: stop if already navigated away
          await _clearSessionAndNavigateUnauthenticated(
            userController,
            homeController,
            profileController,
            swipeProfileController,
          );
          return;
        }
      } else {
        print('🔍 DECISION → Valid backend login (no Firebase user), continuing ✅');
      }

      if (!mounted) return; // ← GUARD after async Firebase call

      Map<String, dynamic> data =
      await SessionManager.readCachedUserDetailsMap();

      if (data.isNotEmpty) {
        log("userdetails$data");
        String token = SessionManager.extractToken(data);
        print('🔍 EXTRACTED TOKEN → ${token.isEmpty ? "EMPTY ❌" : "Present ✅ (${token.length} chars)"}');

        if (token.isEmpty) {
          print('🔍 DECISION → Token empty after cache read, going unauthenticated ❌');
          if (!mounted) return;
          await _clearSessionAndNavigateUnauthenticated(
            userController,
            homeController,
            profileController,
            swipeProfileController,
          );
          return;
        }

        final isInitiallyExpired = _isTokenExpired(token);
        print('🔍 TOKEN INITIALLY EXPIRED? → $isInitiallyExpired');
        var isStillExpired = isInitiallyExpired;

        if (isInitiallyExpired) {
          print('🔍 Attempting session refresh...');
          final didRefresh = await SessionManager.tryRefreshSession();
          print('🔍 SESSION REFRESH → ${didRefresh ? "Success ✅" : "Failed ❌"}');
          if (didRefresh) {
            data = await SessionManager.readCachedUserDetailsMap();
            token = SessionManager.extractToken(data);
            isStillExpired = _isTokenExpired(token);
            print('🔍 TOKEN AFTER REFRESH EXPIRED? → $isStillExpired');
          }
        }

        if (!mounted) return; // ← GUARD after all async refresh calls

        if (token.isEmpty || isStillExpired) {
          print('🔍 DECISION → Token still expired/empty, going unauthenticated ❌');
          await _clearSessionAndNavigateUnauthenticated(
            userController,
            homeController,
            profileController,
            swipeProfileController,
          );
          return;
        }

        await SessionManager.captureSessionFromAuthPayload(data);
        log("app token----->>>>${AppConstant.token}");

        final authUserId =
        ((data['user'] is Map ? data['user']['_id'] : data['_id']) ?? '')
            .toString()
            .trim();

        if (!mounted) return; // ← GUARD before Provider/context access

        Provider.of<SocketProvider>(context, listen: false)
            .setToken(AppConstant.token, authUserId: authUserId);

        if (data['player_id'] != null) {
          AppConstant.playerID = data['player_id'].toString();
        }

        final Map<String, dynamic> userData =
        (data['user'] is Map<String, dynamic>)
            ? Map<String, dynamic>.from(data['user'])
            : data;

        if (!mounted) return; // ← GUARD before navigation

        print('🔍 DECISION → Session valid, routing to Home ✅');
        userController.setUserFromMap(userData);
        _navigateForAuthenticatedUser(userData);
        return; // ← explicit return — nothing runs after navigation
      }

      // Cache was empty but Firebase user exists — go to home
      if (!mounted) return; // ← GUARD before navigation
      print('🔍 DECISION → Cache empty but Firebase user exists, routing to Home footer ✅');
      _safeNavigate(const MyAppFooter(initialIndex: 0));
      return; // ← explicit return — nothing runs after navigation

    } catch (e, stack) {
      print('🔍 ERROR in _checkLoginStatus → $e');
      print('🔍 STACK → $stack');

      // ── CRITICAL FIX ──
      // Only navigate to unauthenticated if we haven't already navigated
      // somewhere else. Without this guard, a dispose exception after a
      // successful navigation would bounce the user back to login.
      if (_hasNavigated) return;
      if (!mounted) return;
    }

    // Only reached if catch block didn't already return
    if (_hasNavigated) return;

    userController.reset();
    homeController.clearAllData();
    profileController.clearProfileData();
    swipeProfileController.resetState();

    print('🔍 DECISION → Fell through to unauthenticated (catch block) ❌');
    await _navigateToUnauthenticatedEntry();
  }

  Future<void> _navigateToUnauthenticatedEntry() async {
    final hasCompletedOnboarding =
        await CacheHelper.get(AppOnboardingScreen.completionStorageKey) ==
            'true';

    if (!mounted) return;
    if (_hasNavigated) return; // ← don't double-navigate

    _safeNavigate(hasCompletedOnboarding
        ? const LoginScreen()
        : const AppOnboardingScreen());
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        systemNavigationBarColor: AppColor.transparentColor,
        systemNavigationBarIconBrightness: Brightness.light,
        statusBarColor: AppColor.transparentColor,
        statusBarIconBrightness: Brightness.light));
    return Scaffold(
      backgroundColor: AppColor.transparentColor,
      body: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // FIXED: on hardware that can't decode this video (confirmed
            // on a budget Android device — the chip flagged the format as
            // exceeding its capabilities), the player silently produced
            // no visible frames at all for the whole splash duration,
            // leaving a blank black screen instead of anything branded.
            // This logo is always underneath as a safety net — visible
            // immediately (no load-time gap), then smoothly covered by
            // the video fading in on top rather than popping in abruptly,
            // so there's no visible "flash" between the two on devices
            // where the video does play.
            Center(
              child: Image.asset(
                AppImage.hiilogo,
                width: MediaQuery.of(context).size.width * 0.4,
              ),
            ),
            if (_videoReady)
              AnimatedOpacity(
                opacity: _videoVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeIn,
                child: ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _videoController.value.size.width,
                      height: _videoController.value.size.height,
                      child: VideoPlayer(_videoController),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}