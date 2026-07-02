import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/category_localizer.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/providers/auth_provider.dart';
import '../../categories/providers/categories_providers.dart';
import 'widgets/attachment_picker.dart';
import 'widgets/tag_input.dart';
import '../providers/questions_providers.dart';

class CreateQuestionScreen extends ConsumerStatefulWidget {
  const CreateQuestionScreen({super.key});

  @override
  ConsumerState<CreateQuestionScreen> createState() =>
      _CreateQuestionScreenState();
}

class _CreateQuestionScreenState extends ConsumerState<CreateQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String? _categoryId;
  List<String> _tags = [];
  List<File> _attachments = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = ref.read(currentProfileProvider).valueOrNull;
    if (profile == null) return;

    setState(() => _isSubmitting = true);
    try {
      final question = await ref
          .read(questionsRepositoryProvider)
          .createQuestion(
            authorId: profile.id,
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            categoryId: _categoryId,
            language: profile.locale,
            tagNames: _tags,
            attachments: _attachments,
          );
      if (mounted) {
        context.pushReplacement(Routes.questionDetail(question.id));
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar(
          AppLocalizations.of(context).errorGeneric,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.questionNew)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _titleController,
                  label: l10n.questionTitleHint,
                  validator: (v) => Validators.required(l10n, v),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _bodyController,
                  label: l10n.questionBodyHint,
                  maxLines: 8,
                  validator: (v) => Validators.required(l10n, v),
                ),
                const SizedBox(height: 14),
                categoriesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => const SizedBox.shrink(),
                  data: (categories) => DropdownButtonFormField<String>(
                    value: _categoryId,
                    decoration: InputDecoration(
                      labelText: l10n.questionSelectCategory,
                    ),
                    items: categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(localizedCategoryName(l10n, c.slug)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                ),
                const SizedBox(height: 16),
                TagInput(
                  tags: _tags,
                  onChanged: (tags) => setState(() => _tags = tags),
                ),
                const SizedBox(height: 16),
                AttachmentPicker(
                  files: _attachments,
                  onChanged: (files) => setState(() => _attachments = files),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: l10n.questionPublish,
                  isLoading: _isSubmitting,
                  onPressed: _publish,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
