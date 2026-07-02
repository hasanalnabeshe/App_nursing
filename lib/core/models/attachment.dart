enum AttachmentFileType { image, pdf }

AttachmentFileType attachmentTypeFromString(String value) =>
    value == 'pdf' ? AttachmentFileType.pdf : AttachmentFileType.image;

class Attachment {
  const Attachment({
    required this.id,
    required this.fileUrl,
    required this.fileName,
    required this.fileType,
  });

  final String id;
  final String fileUrl;
  final String fileName;
  final AttachmentFileType fileType;

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      id: json['id'] as String,
      fileUrl: json['file_url'] as String,
      fileName: json['file_name'] as String,
      fileType: attachmentTypeFromString(json['file_type'] as String),
    );
  }
}
