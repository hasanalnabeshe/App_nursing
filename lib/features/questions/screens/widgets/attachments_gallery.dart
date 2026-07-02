import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/models/attachment.dart';
import '../../../../core/utils/extensions.dart';

class AttachmentsGallery extends StatelessWidget {
  const AttachmentsGallery({super.key, required this.attachments});

  final List<Attachment> attachments;

  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(
          child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Future<void> _openPdf(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: attachments.map((a) {
        if (a.fileType == AttachmentFileType.image) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: GestureDetector(
              onTap: () => _openImage(context, a.fileUrl),
              child: CachedNetworkImage(
                imageUrl: a.fileUrl,
                width: 110,
                height: 110,
                fit: BoxFit.cover,
              ),
            ),
          );
        }
        return InkWell(
          onTap: () => _openPdf(a.fileUrl),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 110,
            height: 110,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.picture_as_pdf_rounded,
                  color: context.colors.error,
                  size: 32,
                ),
                const SizedBox(height: 6),
                Text(
                  a.fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.textStyles.bodySmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
