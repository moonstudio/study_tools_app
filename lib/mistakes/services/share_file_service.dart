import 'dart:io';

import 'package:flutter/services.dart';

class ShareFileService {
  const ShareFileService();

  static const _shareChannel = MethodChannel('study_tools_app/email_sender');

  Future<void> sharePdf({
    required File file,
    required String subject,
    required String body,
  }) {
    return _shareChannel.invokeMethod('shareFile', {
      'subject': subject,
      'body': body,
      'attachmentPath': file.path,
      'attachmentName': file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'mistakes.pdf',
    });
  }
}
