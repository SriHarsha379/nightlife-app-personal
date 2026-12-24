import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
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
import '../../utilities/app_constant.dart';
import '../../utilities/app_footer.dart';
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

class _SplashState extends State<Splash> with TickerProviderStateMixin {
  // Guard: ensures navigation only happens once, even if async tasks overlap.
  bool _hasNavigated = false;

  // FIXED (round 3): replaced our hand-made splash video with Hii's official
  // launch animation (brand deliverable from CHLEAR) — a Lottie file so it
  // plays identically on every device, with no hardware-decoder compatibility
  // issues like the earlier video had. "First open" is the fuller 2.4s
  // animation shown once on a person's very first launch; "Every open" is
  // the quicker 1.4s cut used on every return visit after that. Persisted
  // via CacheHelper so the distinction survives app restarts.
  static const String _hasLaunchedKey = 'hii_has_launched';
  static const Color _night = Color(0xFF080409);

  String? _lottieAsset;
  late final AnimationController _controller;
  final Completer<void> _animationDoneCompleter = Completer<void>();
  bool _animationDone = false;

  // Safety net: if the Lottie file somehow fails to report back (corrupt
  // asset, unexpected player state), don't block the app forever — fall
  // through after a short wait, same spirit as the reduced-motion timing.
  Timer? _safetyTimer;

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
    _controller = AnimationController(vsync: this);
    _resolveLaunchAnimation();
    _checkLoginStatus();
  }

  Future<void> _resolveLaunchAnimation() async {
    final hasLaunchedBefore =
        await CacheHelper.get(_hasLaunchedKey) == 'true';
    if (!hasLaunchedBefore) {
      await CacheHelper.save(_hasLaunchedKey, 'true');
    }
    if (!mounted) return;
    setState(() {
      _lottieAsset = hasLaunchedBefore
          ? 'assets/hii/hii-launch-dark.json'
          : 'assets/hii/hii-launch-first-dark.json';
    });
    // Safety net — see field comment above.
    _safetyTimer = Timer(const Duration(seconds: 4), _completeAnimation);
  }

  void _onLottieLoaded(LottieComposition composition) {
    _controller.duration = composition.duration;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Reduced motion: hold the last frame as a still instead of playing.
      _controller.value = 1;
      Future.delayed(const Duration(milliseconds: 400), _completeAnimation);
    } else {
      _controller.forward().whenComplete(_completeAnimation);
    }
  }

  void _completeAnimation() {
    _safetyTimer?.cancel();
    if (!_animationDoneCompleter.isCompleted) {
      _animationDoneCompleter.complete();
    }
    if (mounted) setState(() => _animationDone = true);
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    // Waits for the launch animation to actually finish playing (or hold,
    // under reduced motion) before deciding where to go — matches the
    // brand spec's "exit time = the later of animation end and app ready".
    await _animationDoneCompleter.future;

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
        systemNavigationBarColor: _night,
        systemNavigationBarIconBrightness: Brightness.light,
        statusBarColor: _night,
        statusBarIconBrightness: Brightness.light));
    return Scaffold(
      backgroundColor: _night,
      body: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: AbsorbPointer(
          // Nothing tappable during the launch animation, per the brand spec.
          child: _lottieAsset == null
              // Determining First-open vs Every-open reads local storage —
              // near-instant, but the brand spec itself calls for a plain
              // background colour (no logo, no icon) for this instant, so
              // there is nothing else to show here.
              ? const SizedBox.expand()
              : Lottie.asset(
                  _lottieAsset!,
                  controller: _controller,
                  onLoaded: _onLottieLoaded,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    // Asset failed to load for any reason — don't block
                    // the app waiting on an animation that will never
                    // report back.
                    if (!_animationDone) {
                      WidgetsBinding.instance
                          .addPostFrameCallback((_) => _completeAnimation());
                    }
                    return const SizedBox.expand();
                  },
                ),
        ),
      ),
    );
  }
}
