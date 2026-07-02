import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _universityController = TextEditingController();
  final _countryController = TextEditingController();
  final _studyYearController = TextEditingController();
  File? _newAvatar;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _universityController.dispose();
    _countryController.dispose();
    _studyYearController.dispose();
    super.dispose();
  }

  void _initFromProfile(dynamic profile) {
    if (_initialized || profile == null) return;
    _nameController.text = profile.displayName ?? '';
    _bioController.text = profile.bio ?? '';
    _universityController.text = profile.university ?? '';
    _countryController.text = profile.country ?? '';
    _studyYearController.text = profile.studyYear?.toString() ?? '';
    _initialized = true;
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _newAvatar = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(editProfileControllerProvider.notifier)
        .save(
          displayName: _nameController.text.trim(),
          bio: _bioController.text.trim(),
          university: _universityController.text.trim(),
          country: _countryController.text.trim(),
          studyYear: int.tryParse(_studyYearController.text.trim()),
          newAvatar: _newAvatar,
        );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(currentProfileProvider);
    final saveState = ref.watch(editProfileControllerProvider);

    return profileAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.profileEdit)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.profileEdit)),
        body: Center(child: Text(l10n.errorLoadFailed)),
      ),
      data: (profile) {
        _initFromProfile(profile);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.profileEdit)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          _newAvatar != null
                              ? CircleAvatar(
                                  radius: 48,
                                  backgroundImage: FileImage(_newAvatar!),
                                )
                              : UserAvatar(
                                  avatarUrl: profile?.avatarUrl,
                                  displayName: profile?.displayName ?? '',
                                  radius: 48,
                                ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: _pickAvatar,
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: context.colors.primary,
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  size: 16,
                                  color: context.colors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppTextField(
                      controller: _nameController,
                      label: l10n.authFullName,
                      validator: (v) => Validators.required(l10n, v),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _bioController,
                      label: l10n.profileAbout,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _universityController,
                      label: l10n.authUniversity,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _studyYearController,
                      label: l10n.authStudyYear,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _countryController,
                      label: l10n.authCountry,
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: l10n.actionSave,
                      isLoading: saveState.isLoading,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
