import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../utilities/app_button.dart';
import '../../../utilities/app_color.dart';
import '../../../utilities/app_constant.dart';
import '../../../utilities/app_font.dart';
import '../../../utilities/app_language.dart';
import '../../provider/darkmode_provider.dart';
import '../../provider/post_api_provider.dart';
import '../../utilities/app_validation.dart';
import '../../utilities/app_image.dart';
import '../../utilities/app_text_field.dart';
import 'forgot_otp_verify_screen.dart';
import '../../utilities/firebase_otp_service.dart';

class ForgotPassword extends StatefulWidget {
  static String routeName = './ForgotPassword';
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  TextEditingController pinputInputController = TextEditingController();
  TextEditingController mobileNumberTextEditingController =
      TextEditingController();
  @override
  void initState() {
    super.initState();
  }

  void nextField(String value, FocusNode focusNode) {
    if (value.length == 1) {
      focusNode.requestFocus();
    }
  }

  void previousField(String value, FocusNode focusNode) {
    focusNode.requestFocus();
  }

  bool _isEmailInput(String value) {
    return value.contains('@');
  }

  Future<void> forgotPasswordValidation() async {
    final input = mobileNumberTextEditingController.text.trim();
    if (Validation.isFieldEmpty(
      context,
      value: input,
      fieldName: AppLanguage.usernameemailIdPhonenumberText1[language],
    )) {
      return;
    }

    final isEmail = _isEmailInput(input);
    if (isEmail) {
      if (!Validation.isEmailValid(context, input)) return;
    } else {
      if (!Validation.isMobileNumericOnly(context, input)) return;
      if (!Validation.isMobilValid(context, input)) return;
    }

    if (!isEmail) {
      // ✅ Use Firebase Phone Auth for phone OTP
      FirebaseOtpService.reset();
      await FirebaseOtpService.sendOtp(
        phoneNumber: input,
        context: context,
        onError: (err) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
        },
        onCodeSent: () {
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ForgotOtpverify(isEmail: false, identifier: input),
            ),
          );
        },
      );
      return;
    }

    // Email OTP via backend
    final apiProvider = Provider.of<PostApiProvider>(context, listen: false);
    final res = await apiProvider.forgotPasswordApiCalling(
      context,
      email: input,
      phoneNumber: null,
    );

    if (!mounted) return;
    if (res != null && res['success'] == true) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ForgotOtpverify(isEmail: true, identifier: input),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light, // iOS
      ),
      child: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Scaffold(
          body: Container(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height * 100 / 100,
            decoration: BoxDecoration(
                gradient: AppColor.backgroundGradientcolor(context)),
            child: Column(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 6 / 100,
                ),

                //! App Header
                SizedBox(
                  width: MediaQuery.of(context).size.width * 90 / 100,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: SizedBox(
                          width: MediaQuery.of(context).size.width * 5 / 100,
                          height: MediaQuery.of(context).size.width * 5 / 100,
                          child: Image.asset(
                            AppImage.backarrow,
                            color: AppColor.secondryColor(context),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: MediaQuery.of(context).size.width * 2 / 100,
                      ),
                      Text(
                        AppLanguage.forgotPasswordText[language],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColor.secondryColor(context),
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          fontFamily: AppFont.fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: MediaQuery.of(context).size.height * 10 / 100,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          alignment: Alignment.center,
                          width: MediaQuery.of(context).size.width * 90 / 100,
                          child: Text(
                            AppLanguage.forgotPasswordHeader[language],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColor.lightGreyColor(context),
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              fontFamily: AppFont.fontFamily,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 10 / 100,
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: MediaQuery.of(context).size.width * 0.075,
                          ),
                          child: AppTextField(
                            controller: mobileNumberTextEditingController,
                            label: AppLanguage.enterPhonenoAndenteremailidText[language],
                            hint: 'Enter email or phone number',
                            maxLength: 50,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                          ),
                        ),
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 3 / 100,
                        ),
                      ],
                    ),
                  ),
                ),
                Consumer<PostApiProvider>(
                  builder: (context, apiProvider, child) {
                    return AppButton(
                      text: AppLanguage.continueText[language],
                      isLoading: apiProvider.loading,
                      onPress: forgotPasswordValidation,
                    );
                  },
                ),
                // ✅ FIX: safe area bottom padding — audit #02
                SizedBox(
                  height: MediaQuery.of(context).padding.bottom + 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
