import 'dart:io';
import 'package:night_life/utilities/app_snack_bar_toast_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:night_life/utilities/page_transition.dart';
import 'package:provider/provider.dart';

import '../../commonWidget/city_bottomsheet.dart';
import '../../controller/city/city_preference.dart';
import '../../provider/darkmode_provider.dart';
import '../../provider/post_api_provider.dart';
import '../../provider/user_controller.dart';
import '../../utilities/app_button.dart';
import '../../utilities/app_color.dart';
import '../../utilities/app_constant.dart';
import '../../utilities/app_config_provider.dart';
import '../../utilities/app_font.dart';
import '../../utilities/app_header.dart';
import '../../utilities/app_image.dart';
import '../../utilities/app_language.dart';
import '../../utilities/app_validation.dart';
import '../../utilities/profile_completion_navigation.dart';
import '../../utilities/widgets.dart';
import '../other/edit_hobbies.dart';
import 'package:night_life/utilities/name_formatter.dart';

class EditProfile extends StatefulWidget {
  static String routeName = './EditProfile';
  // Set when arriving here from a "your profile is X% complete" prompt
  // (notification tap or the post-save "what's next" chain) — 'bio' or
  // 'instagram' scrolls to and highlights that field on load.
  final String? focusField;
  const EditProfile({super.key, this.focusField});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController bioController = TextEditingController();
  final TextEditingController instagramController = TextEditingController();
  final TextEditingController snapchatController = TextEditingController();
  final TextEditingController spotifyController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController cityController = TextEditingController();

  final List<String> genderOptions = ['Male', 'Female', 'Other'];
  String selectedGender = 'Male';
  String? selectedCityId;
  String profileImage = '';
  XFile? _selectedProfileImage;
  String fullName = '';
  String dob = '';

  String hobbiesText = '';
  bool hasHobbies = false;
  bool _isLoading = true;

  // "Take him there" support: scroll to + briefly highlight whichever
  // field the member was sent here to fix.
  final GlobalKey _bioFieldKey = GlobalKey();
  final GlobalKey _instagramFieldKey = GlobalKey();
  final FocusNode _bioFocusNode = FocusNode();
  String? _highlightedField;
  bool _hasHandledInitialFocus = false;

  void _scrollToAndHighlightFocusField() {
    final field = widget.focusField;
    if (field != 'bio' && field != 'instagram') return;

    final key = field == 'bio' ? _bioFieldKey : _instagramFieldKey;
    setState(() => _highlightedField = field);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final fieldContext = key.currentContext;
      if (fieldContext != null) {
        await Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          alignment: 0.2,
        );
      }
      if (field == 'bio' && mounted) {
        _bioFocusNode.requestFocus();
      }
    });

    // Fade the highlight out after a few seconds rather than leaving it
    // on indefinitely.
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _highlightedField = null);
    });
  }

  BoxDecoration _highlightableDecoration(
      BuildContext context, String field, BoxDecoration base) {
    if (_highlightedField != field) return base;
    return base.copyWith(
      border: Border.all(color: AppColor.pinkColor, width: 2),
      boxShadow: [
        BoxShadow(
          color: AppColor.pinkColor.withValues(alpha: 0.35),
          blurRadius: 10,
          spreadRadius: 1,
        ),
      ],
    );
  }

  String _profileImageUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '${AppConfigProvider.imageUrl}$trimmed';
  }

  bool _isLocalPath(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('file://')) return true;
    if (trimmed.startsWith('/') || trimmed.startsWith('\\')) return true;
    if (trimmed.contains(':\\') || trimmed.contains(':/')) return true;
    return false;
  }

  String _localFilePath(String value) {
    final trimmed = value.trim();
    if (trimmed.startsWith('file://')) {
      return Uri.parse(trimmed).toFilePath();
    }
    return trimmed;
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CityPreferenceController>().fetchCityList(context);
    });
  }

  Future<void> _loadUserData() async {
    final userController = Provider.of<UserController>(context, listen: false);
    await userController.getUserDetails();

    final firstName = userController.getFirstName.trim();
    final lastName = userController.getLastName.trim();
    final loadedFullName = userController.getUserName.trim();
    final loadedDob = userController.getBirthdate.trim();

    final hobbies = userController.getHobbies
        .map((hobby) {
      if (hobby is Map) {
        return (hobby['name'] ?? hobby['title'] ?? '').toString().trim();
      }
      return hobby.toString().trim();
    })
        .where((hobby) => hobby.isNotEmpty)
        .toList();

    if (!mounted) return;
    setState(() {
      firstNameController.text = firstName;
      lastNameController.text = lastName;
      dob = loadedDob;

      usernameController.text = userController.getUserNameId;
      bioController.text = userController.getUserBio;
      instagramController.text = userController.getInstagramAccount;
      snapchatController.text = userController.getSnapchatAccount;
      spotifyController.text = userController.getSpotifyAccount;
      emailController.text = userController.getUserEmail;
      mobileController.text = userController.getUserMobile;
      selectedGender = userController.getUserGender.isNotEmpty
          ? userController.getUserGender
          : selectedGender;
      final userCity = userController.getCityData;
      selectedCityId = (userCity['_id'] ?? userCity['id'] ?? '').toString();
      cityController.text = (userCity['city_name'] ?? '').toString();
      profileImage = userController.getUserImage;
      fullName = loadedFullName.isNotEmpty
          ? loadedFullName
          : '$firstName $lastName'.trim();
      hasHobbies = hobbies.isNotEmpty;
      hobbiesText = hasHobbies ? hobbies.join(' · ') : 'No hobbies added';
      _isLoading = false;
    });

    if (!_hasHandledInitialFocus) {
      _hasHandledInitialFocus = true;
      _scrollToAndHighlightFocusField();
    }
  }

  bool _isUpdating = false;

  Future<void> _updateProfile() async {
    if (_isUpdating) return;
    final firstName = NameFormatter.capitalizeWords(firstNameController.text);
    final lastName = NameFormatter.capitalizeWords(lastNameController.text);

    if (Validation.isFieldEmpty(context,
        value: firstName, fieldName: AppLanguage.firstNameText[language])) {
      return;
    }

    if (Validation.isFieldEmpty(context,
        value: lastName, fieldName: AppLanguage.lastNameText[language])) {
      return;
    }
    if (!Validation.isOptionalSocialValueValid(
      context,
      value: instagramController.text,
      fieldName: "Instagram",
      usernameMinLength: 1,
      usernameMaxLength: 30,
    )) {
      return;
    }
    if (!Validation.isOptionalSocialValueValid(
      context,
      value: spotifyController.text,
      fieldName: "Spotify",
      usernameMinLength: 2,
      usernameMaxLength: 100,
    )) {
      return;
    }
    if (!Validation.isOptionalSocialValueValid(
      context,
      value: snapchatController.text,
      fieldName: "Snapchat",
      usernameMinLength: 3,
      usernameMaxLength: 15,
    )) {
      return;
    }

    final combinedName = '$firstName $lastName'.trim();

    _isUpdating = true;
    try {
    await Provider.of<PostApiProvider>(context, listen: false).editProfileApi(
      context,
      firstNameController.text.trim(),
      lastNameController.text.trim(),
      usernameController.text.trim(),
      bioController.text.trim(),
      instagramController.text.trim(),
      snapchatController.text.trim(),
      spotifyController.text.trim(),
      emailController.text.trim(),
      mobileController.text.trim(),
      selectedGender,
      selectedCityId ?? '',
      _selectedProfileImage,
    );
    } finally {
      _isUpdating = false;
    }

    if (!mounted) return;
    final userController = Provider.of<UserController>(context, listen: false);
    userController.setUserFromMap({
      ...userController.getUserData,
      'first_name': firstName,
      'last_name': lastName,
      'name': combinedName,
      'username': usernameController.text.trim(),
      'gender': selectedGender,
      'email': emailController.text.trim(),
      'phone_number': mobileController.text.trim(),
      'bio': bioController.text.trim(),
      'instagram_account': instagramController.text.trim(),
      'snapchat_account': snapchatController.text.trim(),
      'spotify_account': spotifyController.text.trim(),
      'city_id': selectedCityId,
      'profile_image': _selectedProfileImage?.path ?? profileImage,
    });

    if (!mounted) return;
    setState(() {
      fullName = combinedName;
    });

    SnackBarToastMessage.success(context, "Profile updated successfully");

    if (widget.focusField != null) {
      await continueToNextMissingProfileField(
        context,
        cameFromCompletionPrompt: true,
        justCompletedField: widget.focusField,
      );
    }
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(
      source: source,
      imageQuality: 90,
    );
    if (pickedFile == null || !mounted) return;
    setState(() {
      _selectedProfileImage = pickedFile;
      profileImage = pickedFile.path;
    });
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: AppColor.textfieldcontainercolor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Select Photo Source',
                    style: TextStyle(color: AppColor.secondryColor(context),
                      fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                const Divider(color: Colors.white12),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 20),
                  ),
                  title: Text('Take a Photo', style: TextStyle(color: AppColor.secondryColor(context), fontWeight: FontWeight.w600)),
                  subtitle: Text('Use your camera', style: TextStyle(color: AppColor.hinttextcolor(context), fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _pickProfileImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                  leading: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 20),
                  ),
                  title: Text('Choose from Gallery', style: TextStyle(color: AppColor.secondryColor(context), fontWeight: FontWeight.w600)),
                  subtitle: Text('Select an existing photo', style: TextStyle(color: AppColor.hinttextcolor(context), fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _pickProfileImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    instagramController.dispose();
    snapchatController.dispose();
    spotifyController.dispose();
    emailController.dispose();
    mobileController.dispose();
    cityController.dispose();
    _bioFocusNode.dispose();
    super.dispose();
  }

  void _showCitySelectionSheet(BuildContext context) {
    final cityPreferenceController = context.read<CityPreferenceController>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: CitySelectionBottomSheet(
          cities: cityPreferenceController.getCityList,
          selectedCityId: selectedCityId,
          onCitySelected: (cityId, cityName) {
            setState(() {
              selectedCityId = cityId;
              cityController.text = cityName;
            });
          },
        ),
      ),
    );
  }

  Widget _buildFieldBox({
    required BuildContext context,
    required Widget child,
  }) {
    return Container(
      width: MediaQuery.of(context).size.width * 90 / 100,
      height: MediaQuery.of(context).size.height * 6 / 100,
      decoration: BoxDecoration(
        color: AppColor.textfieldcontainercolor(context),
        boxShadow: [
          BoxShadow(
            color: AppColor.grayColor.withValues(alpha: 0.4),
            blurRadius: 2,
            offset: const Offset(2, 2),
          ),
        ],
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(26),
          top: Radius.circular(26),
        ),
      ),
      child: child,
    );
  }

  OutlineInputBorder _profileFieldBorder(BuildContext context) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(40),
      borderSide: BorderSide(
        color: AppColor.textfieldcontainercolor(context),
        width: 1,
      ),
    );
  }

  InputDecoration _profileFieldDecoration(
      BuildContext context, {
        required String hintText,
        Widget? suffixIcon,
      }) {
    return InputDecoration(
      border: _profileFieldBorder(context),
      enabledBorder: _profileFieldBorder(context),
      focusedBorder: _profileFieldBorder(context),
      disabledBorder: _profileFieldBorder(context),
      errorBorder: _profileFieldBorder(context),
      focusedErrorBorder: _profileFieldBorder(context),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 14,
      ),
      filled: true,
      fillColor: AppColor.textfieldcontainercolor(context),
      hintText: hintText,
      hintStyle: AppConstant.textFilledStyle(context),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final screenTheme = Theme.of(context).copyWith(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      inputDecorationTheme: Theme.of(context).inputDecorationTheme.copyWith(
        border: _profileFieldBorder(context),
        enabledBorder: _profileFieldBorder(context),
        focusedBorder: _profileFieldBorder(context),
        disabledBorder: _profileFieldBorder(context),
        errorBorder: _profileFieldBorder(context),
        focusedErrorBorder: _profileFieldBorder(context),
        fillColor: AppColor.textfieldcontainercolor(context),
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light, // iOS
      ),
      child: Theme(
        data: screenTheme,
        child: Scaffold(
          backgroundColor: AppColor.primaryColor(context),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(
                    height: MediaQuery.of(context).size.height * 4 / 100),
                AppHeader(
                  onPress: () => Navigator.pop(context),
                  text: AppLanguage.editDetailsText[language],
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          height: MediaQuery.of(context).size.height *
                              6 /
                              100),
                      SizedBox(
                        width:
                        MediaQuery.of(context).size.width * 34 / 100,
                        height:
                        MediaQuery.of(context).size.height * 18 / 100,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTap: _showImagePickerSheet,
                              child: Container(
                                width: MediaQuery.of(context).size.width *
                                    34 /
                                    100,
                                height:
                                MediaQuery.of(context).size.height *
                                    18 /
                                    100,
                                decoration: const BoxDecoration(
                                  borderRadius: BorderRadius.vertical(
                                    bottom: Radius.circular(30),
                                    top: Radius.circular(30),
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  const BorderRadius.vertical(
                                    bottom: Radius.circular(30),
                                    top: Radius.circular(30),
                                  ),
                                  child: profileImage.isNotEmpty
                                      ? (_selectedProfileImage != null
                                      ? Image.file(
                                    File(_selectedProfileImage!
                                        .path),
                                    fit: BoxFit.cover,
                                  )
                                      : _isLocalPath(profileImage)
                                      ? Image.file(
                                    File(_localFilePath(
                                        profileImage)),
                                    fit: BoxFit.cover,
                                  )
                                      : Image.network(
                                    _profileImageUrl(
                                        profileImage),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context,
                                        error, stackTrace) {
                                      return Image.asset(
                                        AppImage
                                            .placeHolder2Icon,
                                        fit: BoxFit.cover,
                                      );
                                    },
                                  ))
                                      : Image.asset(
                                    AppImage.placeHolder2Icon,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -5,
                              right: -5,
                              child: GestureDetector(
                                onTap: _showImagePickerSheet,
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: AppColor.buttonColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Image.asset(
                                      AppImage.pencilIcon,
                                      width: 14,
                                      height: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                          width: MediaQuery.of(context).size.width *
                              3 /
                              100),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                                height:
                                MediaQuery.of(context).size.height *
                                    1 /
                                    100),
                            Text(
                              fullName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                                fontFamily: AppFont.fontFamily,
                                color: AppColor.textcolor,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColor.textcolor,
                              ),
                            ),
                            SizedBox(
                                height:
                                MediaQuery.of(context).size.height *
                                    0.2 /
                                    100),
                            Text(
                              dob,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                fontFamily: AppFont.fontFamily,
                                color: AppColor.textcolor,
                              ),
                            ),
                            SizedBox(
                                height:
                                MediaQuery.of(context).size.height *
                                    1 /
                                    100),
                            GestureDetector(
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  PageTransition(
                                    type: PageTransitionType
                                        .rightToLeftWithFade,
                                    child: const EditHobbiesScreen(),
                                    duration:
                                    const Duration(milliseconds: 400),
                                  ),
                                );
                                await _loadUserData();
                              },
                              child: Row(
                                children: [
                                  Text(
                                    hasHobbies
                                        ? AppLanguage
                                        .edityourHobbiesText[language]
                                        : 'Add',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      fontFamily: AppFont.fontFamily,
                                      color:
                                      AppColor.secondryColor(context),
                                    ),
                                  ),
                                  SizedBox(
                                      width: MediaQuery.of(context)
                                          .size
                                          .width *
                                          0.6 /
                                          100),
                                  Image.asset(
                                    AppImage.pencilIcon,
                                    height: size.height * 3 / 100,
                                    width: size.width * 3 / 100,
                                    color:
                                    AppColor.secondryColor(context),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                                height:
                                MediaQuery.of(context).size.height *
                                    0.4 /
                                    100),
                            Text(
                              hobbiesText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                fontFamily: AppFont.fontFamily,
                                color: AppColor.buttonColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 89 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.firstNameText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText: AppLanguage.firstNameText[language],
                    maxLength: AppConstant.fullNameText,
                    keyboardType: TextInputType.name,
                    controller: firstNameController,
                    textCapitalization: TextCapitalization.words,
                    fillColor: AppColor.textfieldcontainercolor(context),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 89 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.lastNameText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText: AppLanguage.lastNameText[language],
                    maxLength: AppConstant.fullNameText,
                    keyboardType: TextInputType.name,
                    controller: lastNameController,
                    textCapitalization: TextCapitalization.words,
                    fillColor: AppColor.textfieldcontainercolor(context),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 89 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.username[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText: AppLanguage.enterUserandEmailId[language],
                    maxLength: AppConstant.fullNameText,
                    keyboardType: TextInputType.name,
                    controller: usernameController,
                    fillColor: AppColor.textfieldcontainercolor(context),
                    readOnly: true,
                  ),
                ),
                SizedBox(
                    height:
                    MediaQuery.of(context).size.height * 1.5 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.87,
                  child: Text(
                    AppLanguage.aboutYouText[language],
                    style: const TextStyle(
                      color: AppColor.buttonColor,
                      fontFamily: AppFont.fontFamily,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.bioText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                Container(
                  key: _bioFieldKey,
                  width: MediaQuery.of(context).size.width * 90 / 100,
                  decoration: _highlightableDecoration(
                    context,
                    'bio',
                    BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.grayColor.withValues(alpha: 0.4),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: TextFormField(
                    style:
                    TextStyle(color: AppColor.secondryColor(context)),
                    keyboardType: TextInputType.multiline,
                    controller: bioController,
                    focusNode: _bioFocusNode,
                    maxLines: 2,
                    minLines: 2,
                    maxLength: AppConstant.describeLength,
                    decoration: InputDecoration(
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color:
                          AppColor.textfieldcontainercolor(context),
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color:
                          AppColor.textfieldcontainercolor(context),
                          width: 1.5,
                        ),
                      ),
                      fillColor:
                      AppColor.textfieldcontainercolor(context),
                      filled: true,
                      counterText: '',
                      hintText: 'Add about yourself..',
                      hintStyle: AppConstant.textFilledStyle(context),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 15,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.instagramText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                Container(
                  key: _instagramFieldKey,
                  decoration: _highlightableDecoration(
                    context,
                    'instagram',
                    const BoxDecoration(),
                  ),
                  child: _buildFieldBox(
                    context: context,
                    child: CustomTextFieldInput(
                      hintText:
                      AppLanguage.yourInstagramProfileText[language],
                      maxLength: AppConstant.fullNameText,
                      keyboardType: TextInputType.name,
                      controller: instagramController,
                      fillColor:
                      AppColor.textfieldcontainercolor(context),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Snapchat",
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText:
                    AppLanguage.yourSnapchataccountText[language],
                    maxLength: AppConstant.fullNameText,
                    keyboardType: TextInputType.name,
                    controller: snapchatController,
                    fillColor: AppColor.textfieldcontainercolor(context),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.spotifyText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText:
                    AppLanguage.yourSpotifyaccountText[language],
                    maxLength: AppConstant.fullNameText,
                    keyboardType: TextInputType.name,
                    controller: spotifyController,
                    fillColor: AppColor.textfieldcontainercolor(context),
                  ),
                ),
                SizedBox(
                    height:
                    MediaQuery.of(context).size.height * 1.5 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.87,
                  child: Text(
                    AppLanguage.privateinformationText[language],
                    style: const TextStyle(
                      color: AppColor.buttonColor,
                      fontFamily: AppFont.fontFamily,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 26.0),
                      child: Text(
                        AppLanguage.emailText[language],
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          fontFamily: AppFont.fontFamily,
                          color: AppColor.textcolor,
                        ),
                      ),
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Row(
                        children: [
                          Text(
                            AppLanguage.verifiedText[language],
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              fontFamily: AppFont.fontFamily,
                              color: AppColor.secondryColor(context),
                            ),
                          ),
                          SizedBox(
                              width: MediaQuery.of(context).size.width *
                                  2 /
                                  100),
                          Image.asset(
                            AppImage.verifiedIcon,
                            height: size.height * 3 / 100,
                            width: size.width * 5 / 100,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText: AppLanguage.enteremailidText[language],
                    maxLength: AppConstant.emailMaxLength,
                    keyboardType: TextInputType.emailAddress,
                    controller: emailController,
                    fillColor: AppColor.textfieldcontainercolor(context),
                    readOnly: true,
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 26.0),
                      child: Text(
                        AppLanguage.mobileNumberText[language],
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          fontFamily: AppFont.fontFamily,
                          color: AppColor.textcolor,
                        ),
                      ),
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Row(
                        children: [
                          Text(
                            AppLanguage.verifiedText[language],
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              fontFamily: AppFont.fontFamily,
                              color: AppColor.secondryColor(context),
                            ),
                          ),
                          SizedBox(
                              width: MediaQuery.of(context).size.width *
                                  2 /
                                  100),
                          Image.asset(
                            AppImage.verifiedIcon,
                            height: size.height * 3 / 100,
                            width: size.width * 5 / 100,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: CustomTextFieldInput(
                    hintText: AppLanguage.mobileNumberText[language],
                    maxLength: AppConstant.mobileMaxLenth,
                    keyboardType: TextInputType.phone,
                    controller: mobileController,
                    fillColor: AppColor.textfieldcontainercolor(context),
                    readOnly: true,
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppLanguage.genderText[language],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      builder: (ctx) => Container(
                        decoration: BoxDecoration(
                          color: AppColor.textfieldcontainercolor(context),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        child: SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 12, bottom: 8),
                                width: 40, height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text('Select Gender',
                                  style: TextStyle(color: AppColor.secondryColor(context), fontSize: 16, fontWeight: FontWeight.w700)),
                              ),
                              const Divider(color: Colors.white12),
                              ...genderOptions.map((g) => ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                                title: Text(g, style: TextStyle(
                                  color: AppColor.secondryColor(context),
                                  fontSize: 16,
                                  fontFamily: AppFont.fontFamily,
                                  fontWeight: selectedGender == g ? FontWeight.w700 : FontWeight.w400,
                                )),
                                trailing: selectedGender == g
                                    ? const Icon(Icons.check_circle_rounded, color: AppColor.buttonColor)
                                    : null,
                                onTap: () {
                                  setState(() => selectedGender = g);
                                  Navigator.pop(ctx);
                                },
                              )),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  child: _buildFieldBox(
                    context: context,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              selectedGender,
                              style: TextStyle(
                                color: AppColor.secondryColor(context),
                                fontFamily: AppFont.fontFamily,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Icon(Icons.keyboard_arrow_down_rounded,
                              color: AppColor.secondryColor(context)),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 87 / 100,
                  child: const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "City",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppFont.fontFamily,
                        color: AppColor.textcolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 1 / 100),
                _buildFieldBox(
                  context: context,
                  child: TextFormField(
                    readOnly: true,
                    controller: cityController,
                    cursorColor: Colors.transparent,
                    onTap: () {
                      final cityProvider =
                      context.read<CityPreferenceController>();
                      if (cityProvider.getCityList.isEmpty) {
                        cityProvider.fetchCityList(context).then((_) {
                          if (!mounted) return;
                          _showCitySelectionSheet(context);
                        });
                        return;
                      }
                      _showCitySelectionSheet(context);
                    },
                    style: TextStyle(
                      color: AppColor.secondryColor(context),
                      fontFamily: AppFont.fontFamily,
                      fontSize: 14,
                    ),
                    decoration: _profileFieldDecoration(
                      context,
                      hintText: "Select City",
                      suffixIcon: Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColor.secondryColor(context),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 4 / 100),
                Consumer<PostApiProvider>(
                    builder: (context, apiprovider, child) {
                      return apiprovider.loading
                          ? const CircularProgressIndicator(
                          color: AppColor.pinkColor)
                          : AppButton(
                        text: AppLanguage.updateText[language],
                        onPress: _updateProfile,
                      );
                    }),
                SizedBox(
                    height: MediaQuery.of(context).size.height * 4 / 100),
              ],
            ),
          ),
        ),
      ),
    );
  }
}