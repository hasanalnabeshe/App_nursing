import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/gen/app_localizations.dart';

class AttachmentPicker extends StatelessWidget {
  const AttachmentPicker({
    super.key,
    required this.files,
    required this.onChanged,
  });

  final List<File> files;
  final ValueChanged<List<File>> onChanged;

  Future<void> _pickFiles() async {
    if (files.length >= AppConstants.maxAttachmentsPerPost) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      allowMultiple: true,
    );
    if (result == null) return;
    final picked = result.paths.whereType<String>().map(File.new).toList();
    final combined = [
      ...files,
      ...picked,
    ].take(AppConstants.maxAttachmentsPerPost).toList();
    onChanged(combined);
  }

  void _remove(File file) {
    onChanged(files.where((f) => f.path != file.path).toList());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: _pickFiles,
          icon: const Icon(Icons.attach_file_rounded),
          label: Text(l10n.questionAddAttachment),
        ),
        if (files.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: files.map((file) {
              final isPdf = file.path.toLowerCase().endsWith('.pdf');
              return Chip(
                avatar: Icon(
                  isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                  size: 18,
                ),
                label: Text(
                  file.path.split('/').last,
                  overflow: TextOverflow.ellipsis,
                ),
                onDeleted: () => _remove(file),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
