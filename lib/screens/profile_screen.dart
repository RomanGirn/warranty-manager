import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/auth/auth_bloc.dart';
import '../core/bloc/media/media_upload_bloc.dart';
import '../core/bloc/profile/profile_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/l10n/app_localizations.dart';
import '../core/repositories/auth_repository.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _regDateController;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();

  static const List<String> _presetAvatars = [
    'https://api.dicebear.com/7.x/avataaars/png?seed=Roman',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Alex',
    'https://api.dicebear.com/7.x/avataaars/png?seed=Sofia',
    'https://api.dicebear.com/7.x/bottts/png?seed=SafeBox1',
    'https://api.dicebear.com/7.x/bottts/png?seed=SafeBox2',
  ];

  @override
  void initState() {
    super.initState();
    final state = context.read<ProfileBloc>().state;
    _firstName = TextEditingController(text: state.firstName);
    _lastName = TextEditingController(text: state.lastName);
    _email = TextEditingController(text: state.email);
    _phone = TextEditingController(text: state.phone);
    _regDateController = TextEditingController(text: state.registrationDate);
    context.read<ProfileBloc>().add(const LoadProfileEvent());
  }

  void _syncControllers(ProfileState state) {
    if (_firstName.text != state.firstName) _firstName.text = state.firstName;
    if (_lastName.text != state.lastName) _lastName.text = state.lastName;
    if (_email.text != state.email) _email.text = state.email;
    if (_phone.text != state.phone) _phone.text = state.phone;
    if (_regDateController.text != state.registrationDate) {
      _regDateController.text = state.registrationDate;
    }
  }

  String _fullNameDisplay(BuildContext context) {
    final full = '${_firstName.text.trim()} ${_lastName.text.trim()}'.trim();
    return full.isNotEmpty ? full : context.tr('common.user_default');
  }

  String get _initialsDisplay {
    final f = _firstName.text.trim();
    final l = _lastName.text.trim();
    if (f.isNotEmpty && l.isNotEmpty) {
      return '${f[0]}${l[0]}'.toUpperCase();
    } else if (f.isNotEmpty) {
      return f[0].toUpperCase();
    }
    return 'ОК';
  }

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _lastName,
      _email,
      _phone,
      _regDateController,
      _currentPassword,
      _newPassword,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _showAvatarPickerDialog(String? currentPhotoUrl) async {
    String selectedUrl = currentPhotoUrl ?? _presetAvatars.first;
    final customUrlController =
        TextEditingController(text: currentPhotoUrl ?? '');

    final chosenUrl = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final l10n = ctx.l10n;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(l10n.get('profile.avatar.title')),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Center(
                      child: CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.infoBgOf(ctx),
                        backgroundImage: selectedUrl.startsWith('https://')
                            ? NetworkImage(selectedUrl)
                            : null,
                        child: !selectedUrl.startsWith('https://')
                            ? Text(_initialsDisplay,
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold))
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final file = await FilePicker.pickFile(
                            type: FileType.image,
                          );
                          if (file != null) {
                            final bytes = await file.readAsBytes();
                            final uid =
                                AuthRepository.instance.currentUser?.uid ??
                                    'guest';
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              context.read<MediaUploadBloc>().add(
                                    UploadAvatarFileEvent(
                                      userId: uid,
                                      bytes: bytes,
                                      fileName: file.name,
                                    ),
                                  );
                            }
                          }
                        },
                        icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: const Text(
                            'Завантажити власне фото (Supabase Storage)'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(l10n.get('profile.avatar.presets'),
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _presetAvatars.map((url) {
                        final isSelected = selectedUrl == url;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedUrl = url;
                              customUrlController.text = url;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 26,
                              backgroundColor: AppColors.field,
                              backgroundImage: NetworkImage(url),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: customUrlController,
                      decoration: InputDecoration(
                        labelText: l10n.get('profile.avatar.custom_label'),
                        hintText: 'https://example.com/avatar.png',
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        if (val.trim().startsWith('https://')) {
                          setDialogState(() => selectedUrl = val.trim());
                        }
                      },
                    ),
                  ],
                ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.get('common.cancel')),
                ),
                ElevatedButton(
                  onPressed: () {
                    final url = customUrlController.text.trim();
                    if (!url.startsWith('https://')) {
                      showAppToast(
                        context,
                        l10n.get('profile.avatar.https_err'),
                        type: ToastType.error,
                      );
                      return;
                    }
                    Navigator.pop(ctx, url);
                  },
                  child: Text(l10n.get('common.apply')),
                ),
              ],
            );
          },
        );
      },
    );

    if (chosenUrl != null && chosenUrl.isNotEmpty && mounted) {
      context.read<ProfileBloc>().add(UpdateAvatarEvent(chosenUrl));
    }
  }

  void _handleSaveProfile() {
    if (!_profileFormKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
          UpdateProfileInfoEvent(
            firstName: _firstName.text,
            lastName: _lastName.text,
            phone: _phone.text,
          ),
        );
  }

  void _handleUpdatePassword() {
    if (!_passwordFormKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
          ChangePasswordEvent(
            currentPassword: _currentPassword.text,
            newPassword: _newPassword.text,
          ),
        );
  }

  void _handleSignOut() {
    context.read<WarrantyBloc>().add(const StopWatchingWarrantiesEvent());
    context.read<AuthBloc>().add(const AuthLogoutSubmitted());
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  void _confirmDelete() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final l10n = ctx.l10n;
        return AlertDialog(
          title: Text(l10n.get('profile.delete_dialog.title')),
          content: Text(l10n.get('profile.delete_dialog.body')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.get('common.cancel'))),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context
                    .read<WarrantyBloc>()
                    .add(const StopWatchingWarrantiesEvent());
                context
                    .read<AuthBloc>()
                    .add(const AuthDeleteAccountSubmitted());
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (_) => false);
              },
              child: Text(l10n.get('common.delete'),
                  style: const TextStyle(color: AppColors.danger)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<MediaUploadBloc, MediaUploadState>(
      listener: (context, mediaState) {
        if (mediaState is AvatarUploadSuccessState) {
          context.read<MediaUploadBloc>().add(const ResetMediaUploadEvent());
          context
              .read<ProfileBloc>()
              .add(UpdateAvatarEvent(mediaState.publicUrl));
        } else if (mediaState is MediaUploadErrorState) {
          showAppToast(context, mediaState.message, type: ToastType.error);
          context.read<MediaUploadBloc>().add(const ResetMediaUploadEvent());
        }
      },
      child: BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (!state.isLoading && !state.isSaving) {
          _syncControllers(state);
        }
        if (state.successMessage != null) {
          showAppToast(context, state.successMessage!);
          if (state.successMessage ==
              AppLocalizations.tr('bloc.profile.password_updated')) {
            FocusScope.of(context).unfocus();
            setState(() {
              _currentPassword.clear();
              _newPassword.clear();
              _passwordFormKey.currentState?.reset();
            });
          }
        } else if (state.errorMessage != null) {
          showAppToast(context, state.errorMessage!, type: ToastType.error);
        }
      },
      builder: (context, state) {
        const gap = 20.0;
        return AppShell(
          currentIndex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTitle(
                  title: l10n.get('profile.title'),
                  subtitle: l10n.get('profile.subtitle')),
              _header(state),
              const SizedBox(height: gap),
              _personalInfo(),
              const SizedBox(height: gap),
              _settings(state),
              const SizedBox(height: gap),
              _security(state),
              const SizedBox(height: gap),
              _accountActions(),
              const SizedBox(height: gap),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SuccessButton(
                      text: state.isSaving
                          ? l10n.get('profile.saving')
                          : l10n.get('common.save_changes'),
                      icon: Icons.save_outlined,
                      onPressed: state.isSaving ? () {} : _handleSaveProfile,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SecondaryButton(
                      text: l10n.get('common.cancel'),
                      onPressed: () {
                        context
                            .read<ProfileBloc>()
                            .add(const LoadProfileEvent());
                        showAppToast(
                            context, l10n.get('profile.changes_cancelled'));
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
    );
  }

  Widget _header(ProfileState state) {
    return AppCard(
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showAvatarPickerDialog(state.photoUrl),
            child: state.photoUrl != null &&
                    state.photoUrl!.startsWith('https://')
                ? Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.infoBg,
                        backgroundImage: NetworkImage(state.photoUrl!),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_outlined,
                            size: 16, color: Colors.white),
                      ),
                    ],
                  )
                : UserAvatar(
                    initials: _initialsDisplay, size: 88, showCamera: true),
          ),
          const SizedBox(height: 12),
          Text(_fullNameDisplay(context),
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryOf(context))),
          const SizedBox(height: 2),
          Text(_email.text,
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecondaryOf(context))),
        ],
      ),
    );
  }

  Widget _personalInfo() {
    final l10n = context.l10n;
    return Form(
      key: _profileFormKey,
      child: SectionCard(
        title: l10n.get('profile.sec.personal'),
        icon: Icons.badge_outlined,
        children: [
          FormRow(children: [
            AppTextField(
              label: l10n.get('profile.field.first_name'),
              controller: _firstName,
              onChanged: (_) => setState(() {}),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.get('profile.field.first_name_err')
                  : null,
            ),
            AppTextField(
              label: l10n.get('profile.field.last_name'),
              controller: _lastName,
              onChanged: (_) => setState(() {}),
            ),
          ]),
          AppTextField(
            label: l10n.get('profile.field.email'),
            controller: _email,
            readOnly: true,
          ),
          AppTextField(
              label: l10n.get('profile.field.phone'), controller: _phone),
          AppTextField(
            label: l10n.get('profile.field.reg_date'),
            controller: _regDateController,
            prefixIcon: Icons.calendar_today_outlined,
            readOnly: true,
            bottomSpacing: 0,
          ),
        ],
      ),
    );
  }

  Widget _settings(ProfileState state) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.get('profile.sec.settings'),
      icon: Icons.tune,
      children: [
        AppDropdown(
          icon: Icons.language,
          label: l10n.get('profile.field.language'),
          value: AppLanguage.normalize(state.language),
          options: AppLanguage.supported,
          onChanged: (v) => context
              .read<ProfileBloc>()
              .add(UpdateAppSettingsEvent(language: v)),
        ),
        SegmentedSelector(
          label: l10n.get('profile.field.theme'),
          options: [
            l10n.get('profile.theme.light'),
            l10n.get('profile.theme.dark'),
            l10n.get('profile.theme.auto'),
          ],
          icons: const [
            Icons.light_mode_outlined,
            Icons.dark_mode_outlined,
            Icons.brightness_auto_outlined
          ],
          selected: state.themeIndex,
          onChanged: (i) => context
              .read<ProfileBloc>()
              .add(UpdateAppSettingsEvent(themeIndex: i)),
        ),
        Text(l10n.get('profile.sec.notifications'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SettingSwitchTile(
          title: l10n.get('profile.switch.push'),
          subtitle: l10n.get('profile.switch.push_sub'),
          value: state.pushEnabled,
          onChanged: (v) => context
              .read<ProfileBloc>()
              .add(UpdateAppSettingsEvent(pushEnabled: v)),
        ),
        SettingSwitchTile(
          title: l10n.get('profile.switch.email'),
          subtitle: l10n.get('profile.switch.email_sub'),
          value: state.emailReminders,
          onChanged: (v) => context
              .read<ProfileBloc>()
              .add(UpdateAppSettingsEvent(emailReminders: v)),
        ),
        SettingSwitchTile(
          title: l10n.get('profile.switch.monthly'),
          subtitle: l10n.get('profile.switch.monthly_sub'),
          value: state.monthlyReport,
          onChanged: (v) => context
              .read<ProfileBloc>()
              .add(UpdateAppSettingsEvent(monthlyReport: v)),
        ),
      ],
    );
  }

  Widget _security(ProfileState state) {
    final l10n = context.l10n;
    return Form(
      key: _passwordFormKey,
      child: SectionCard(
        title: l10n.get('profile.sec.security'),
        icon: Icons.shield_outlined,
        children: [
          AppTextField(
            label: l10n.get('profile.field.curr_pass'),
            hint: l10n.get('profile.field.curr_pass_hint'),
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            controller: _currentPassword,
            validator: (v) => (v == null || v.isEmpty)
                ? l10n.get('profile.field.curr_pass_err')
                : null,
          ),
          AppTextField(
            label: l10n.get('profile.field.new_pass'),
            hint: l10n.get('profile.field.new_pass_hint'),
            prefixIcon: Icons.lock_reset,
            isPassword: true,
            controller: _newPassword,
            onChanged: (_) => setState(() {}),
            bottomSpacing: 12,
            validator: (v) {
              if (v == null || v.isEmpty) {
                return l10n.get('profile.field.new_pass_err_empty');
              }
              if (v.length < 8) {
                return l10n.get('profile.field.new_pass_err_short');
              }
              return null;
            },
          ),
          PasswordStrengthBar(password: _newPassword.text),
          const SizedBox(height: 12),
          PasswordRequirements(password: _newPassword.text),
          const SizedBox(height: 16),
          SecondaryButton(
            text: state.isUpdatingPassword
                ? l10n.get('profile.btn.updating_pass')
                : l10n.get('profile.btn.update_pass'),
            icon: Icons.key,
            onPressed:
                state.isUpdatingPassword ? () {} : _handleUpdatePassword,
          ),
        ],
      ),
    );
  }

  Widget _accountActions() {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SecondaryButton(
            text: l10n.get('profile.btn.export'),
            icon: Icons.ios_share_outlined,
            onPressed: () => Navigator.pushNamed(context, '/export'),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            text: l10n.get('profile.btn.sign_out'),
            icon: Icons.logout,
            onPressed: _handleSignOut,
          ),
          const SizedBox(height: 12),
          DangerButton(
            text: l10n.get('profile.btn.delete_account'),
            icon: Icons.delete_outline,
            onPressed: _confirmDelete,
          ),
        ],
      ),
    );
  }
}
