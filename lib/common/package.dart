import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import 'common.dart';

extension PackageInfoExtension on PackageInfo {
  // UA gửi lên web khi tải gói đăng ký. Chữ đầu tiên PHẢI là "VPNStore" (liền, không dấu cách):
  // web dùng chữ đầu để nhận diện ứng dụng (khoá link "Dùng 1 lần" + danh sách thiết bị).
  // Giữ "clash.meta" để web trả cấu hình Clash; "Platform/android" để web biết hệ điều hành.
  String get ua => [
        'VPNStore/v$version',
        'clash.meta',
        'Platform/${Platform.operatingSystem}',
      ].join(' ');
}
