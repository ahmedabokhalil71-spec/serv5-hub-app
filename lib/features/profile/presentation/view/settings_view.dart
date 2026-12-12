import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/utils/constants/storage_keys.dart';
import '../../../../core/utils/extensions/context_extension.dart';
import '../../../../core/widgets/images/app_brand_icon.dart';
import '../../../../core/widgets/pickers/app_picker_sheets.dart';

Future<void> showLanguagePicker(BuildContext context) async {
  final String? language = await AppPickerSheets.showOptions<String>(
    context: context,
    title: 'settings.language'.tr(),
    subtitle: 'settings.languageSubtitle'.tr(),
    headerIcon: Icons.language_rounded,
    selectedValue: context.locale.languageCode,
    options: <AppPickerOption<String>>[
      AppPickerOption<String>(
        value: 'en',
        label: 'settings.english'.tr(),
        secondaryLabel: 'settings.englishNative'.tr(),
        icon: Icons.language_outlined,
      ),
      AppPickerOption<String>(
        value: 'ar',
        label: 'settings.arabic'.tr(),
        secondaryLabel: 'settings.arabicNative'.tr(),
        icon: Icons.language_outlined,
      ),
    ],
  );
  if (language != null && context.mounted) {
    await context.setLocale(Locale(language));
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.locale, language);
    await preferences.setBool(StorageKeys.hasSelectedLanguage, true);
  }
}

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  static const String _prefPrefix = 'notification_pref_';

  final Map<String, bool> _preferences = <String, bool>{
    'attendance': true,
    'tasks': true,
    'requests': false,
    'announcements': true,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadNotificationPreferences());
  }

  Future<void> _loadNotificationPreferences() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final String key in _preferences.keys.toList(growable: false)) {
        final bool? stored = preferences.getBool('$_prefPrefix$key');
        if (stored != null) {
          _preferences[key] = stored;
        }
      }
    });
  }

  Future<void> _setNotificationPreference(String key, bool value) async {
    setState(() => _preferences[key] = value);
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setBool('$_prefPrefix$key', value);
  }

  Future<void> _selectLanguage() async {
    await showLanguagePicker(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('profile.settings'.tr())),
      body: ListView(
        padding: EdgeInsets.all(20.w),
        children: <Widget>[
          _heading(context, 'settings.language'),
          _tile(
            context,
            Icons.language_rounded,
            'settings.language',
            trailing: _selectedLanguageLabel(context),
            onTap: _selectLanguage,
          ),
          context.gapH(22),
          _heading(context, 'profile.notificationPreferences'),
          for (final (String key, String title) in <(String, String)>[
            ('attendance', 'settings.attendance'),
            ('tasks', 'settings.tasks'),
            ('requests', 'settings.requests'),
            ('announcements', 'settings.announcements'),
          ])
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(title.tr(), style: FontStyles.body(context)),
              value: _preferences[key]!,
              onChanged: (bool value) => _setNotificationPreference(key, value),
            ),
          context.gapH(22),
          _heading(context, 'profile.aboutApp'),
          _tile(
            context,
            Icons.info_outline_rounded,
            'settings.appName',
            leading: AppBrandIcon(
              size: 28.r,
              borderRadius: 8.r,
              showShadow: false,
            ),
            trailing: 'Serv5 Hub',
          ),
          _tile(
            context,
            Icons.tag_rounded,
            'settings.version',
            trailing: '1.0.0 (1)',
          ),
          _tile(
            context,
            Icons.build_outlined,
            'settings.build',
            trailing: 'Flutter',
          ),
        ],
      ),
    );
  }

  String _selectedLanguageLabel(BuildContext context) =>
      switch (context.locale.languageCode) {
        'ar' => 'settings.arabic'.tr(),
        _ => 'settings.english'.tr(),
      };

  Widget _heading(BuildContext context, String text) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Text(text.tr(), style: FontStyles.sectionTitle(context)),
  );

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title, {
    Widget? leading,
    String? trailing,
    VoidCallback? onTap,
  }) => ListTile(
    contentPadding: EdgeInsets.symmetric(horizontal: 4.w),
    leading: leading ?? Icon(icon, color: context.colors.primary),
    title: Text(title.tr(), style: FontStyles.body(context)),
    trailing: trailing == null
        ? Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
          )
        : Text(trailing, style: FontStyles.caption(context)),
    onTap: onTap,
  );
}
