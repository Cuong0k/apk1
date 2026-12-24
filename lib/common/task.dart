import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';

Future<T> decodeJSONTask<T>(String data) async {
  return compute<String, T>(_decodeJSON, data);
}

Future<T> _decodeJSON<T>(String content) async {
  return json.decode(content);
}

Future<String> encodeJSONTask<T>(T data) async {
  return compute<T, String>(_encodeJSON, data);
}

Future<String> _encodeJSON<T>(T content) async {
  return json.encode(content);
}

Future<String> encodeYamlTask<T>(T data) async {
  return compute<T, String>(_encodeYaml, data);
}

Future<String> _encodeYaml<T>(T content) async {
  return yaml.encode(content);
}

Future<String> encodeMD5Task(String data) async {
  return compute<String, String>(_encodeMD5, data);
}

Future<String> _encodeMD5<T>(String content) async {
  return content.toMd5();
}

Future<List<Group>> toGroupsTask(ComputeGroupsState data) async {
  return compute<ComputeGroupsState, List<Group>>(_toGroupsTask, data);
}

Future<List<Group>> _toGroupsTask(ComputeGroupsState state) async {
  final proxiesData = state.proxiesData;
  final all = proxiesData.all;
  final sortType = state.sortType;
  final delayMap = state.delayMap;
  final selectedMap = state.selectedMap;
  final defaultTestUrl = state.defaultTestUrl;
  final proxies = proxiesData.proxies;
  if (proxies.isEmpty) return [];
  final groupsRaw = all
      .where((name) {
        final proxy = proxies[name] ?? {};
        return GroupTypeExtension.valueList.contains(proxy['type']);
      })
      .map((groupName) {
        final group = proxies[groupName];
        group['all'] = ((group['all'] ?? []) as List)
            .map((name) => proxies[name])
            .where((proxy) => proxy != null)
            .toList();
        return group;
      })
      .toList();
  final groups = groupsRaw.map((e) => Group.fromJson(e)).toList();
  return computeSort(
    groups: groups,
    sortType: sortType,
    delayMap: delayMap,
    selectedMap: selectedMap,
    defaultTestUrl: defaultTestUrl,
  );
}

Future<VM2<String, String>> makeRealProfileTask(
  MakeRealProfileState data,
) async {
  return compute<MakeRealProfileState, VM2<String, String>>(
    _makeRealProfileTask,
    data,
  );
}

Future<VM2<String, String>> _makeRealProfileTask(
  MakeRealProfileState data,
) async {
  final rawConfig = Map.from(data.rawConfig);
  final realPatchConfig = data.realPatchConfig;
  final profilesPath = data.profilesPath;
  final profileId = data.profileId;
  final overrideDns = data.overrideDns;
  final addedRules = data.addedRules;
  final appendSystemDns = data.appendSystemDns;
  final defaultUA = data.defaultUA;
  String getProvidersFilePathInner(String type, String url) {
    return join(
      profilesPath,
      'providers',
      profileId.toString(),
      type,
      url.toMd5(),
    );
  }

  rawConfig['external-controller'] = realPatchConfig.externalController.value;
  rawConfig['external-ui'] = '';
  rawConfig['interface-name'] = '';
  rawConfig['external-ui-url'] = '';
  rawConfig['tcp-concurrent'] = realPatchConfig.tcpConcurrent;
  rawConfig['unified-delay'] = true;
  rawConfig['ipv6'] = realPatchConfig.ipv6;
  rawConfig['log-level'] = realPatchConfig.logLevel.name;
  rawConfig['port'] = 0;
  rawConfig['socks-port'] = 0;
  rawConfig['keep-alive-interval'] = realPatchConfig.keepAliveInterval;
  rawConfig['mixed-port'] = realPatchConfig.mixedPort;
  rawConfig['port'] = realPatchConfig.port;
  rawConfig['socks-port'] = realPatchConfig.socksPort;
  rawConfig['redir-port'] = realPatchConfig.redirPort;
  rawConfig['tproxy-port'] = realPatchConfig.tproxyPort;
  rawConfig['find-process-mode'] = realPatchConfig.findProcessMode.name;
  rawConfig['allow-lan'] = realPatchConfig.allowLan;
  rawConfig['mode'] = realPatchConfig.mode.name;
  if (rawConfig['tun'] == null) {
    rawConfig['tun'] = {};
  }
  rawConfig['tun']['enable'] = realPatchConfig.tun.enable;
  rawConfig['tun']['device'] = realPatchConfig.tun.device;
  rawConfig['tun']['dns-hijack'] = realPatchConfig.tun.dnsHijack;
  rawConfig['tun']['stack'] = realPatchConfig.tun.stack.name;
  rawConfig['tun']['route-address'] = realPatchConfig.tun.routeAddress;
  rawConfig['tun']['auto-route'] = realPatchConfig.tun.autoRoute;
  rawConfig['geodata-loader'] = realPatchConfig.geodataLoader.name;
  rawConfig['geodata-mode'] = false;
  if (rawConfig['sniffer']?['sniff'] != null) {
    for (final value in (rawConfig['sniffer']?['sniff'] as Map).values) {
      if (value['ports'] != null && value['ports'] is List) {
        value['ports'] =
            value['ports']?.map((item) => item.toString()).toList() ?? [];
      }
    }
  }
  if (rawConfig['profile'] == null) {
    rawConfig['profile'] = {};
  }
  if (rawConfig['proxy-providers'] != null) {
    final proxyProviders = rawConfig['proxy-providers'] as Map;
    for (final key in proxyProviders.keys) {
      final proxyProvider = proxyProviders[key];
      if (proxyProvider['type'] != 'http') {
        continue;
      }
      if (proxyProvider['url'] != null) {
        proxyProvider['path'] = getProvidersFilePathInner(
          'proxies',
          proxyProvider['url'],
        );
      }
    }
  }
  if (rawConfig['rule-providers'] != null) {
    final ruleProviders = rawConfig['rule-providers'] as Map;
    for (final key in ruleProviders.keys) {
      final ruleProvider = ruleProviders[key];
      if (ruleProvider['type'] != 'http') {
        continue;
      }
      if (ruleProvider['url'] != null) {
        ruleProvider['path'] = getProvidersFilePathInner(
          'rules',
          ruleProvider['url'],
        );
      }
    }
  }
  rawConfig['profile']['store-selected'] = false;
  rawConfig['geox-url'] = realPatchConfig.geoXUrl.toJson();
  rawConfig['global-ua'] = defaultUA; // luôn "VPNStore/..." (xem state.dart ua)
  if (rawConfig['hosts'] == null) {
    rawConfig['hosts'] = {};
  }
  for (final host in realPatchConfig.hosts.entries) {
    rawConfig['hosts'][host.key] = host.value.splitByMultipleSeparators;
  }
  if (rawConfig['dns'] == null) {
    rawConfig['dns'] = {};
  }
  final isEnableDns = rawConfig['dns']['enable'] == true;
  const systemDns = 'system://';
  if (overrideDns || !isEnableDns) {
    final dns = switch (!isEnableDns) {
      true => realPatchConfig.dns.copyWith(
        nameserver: [...realPatchConfig.dns.nameserver, systemDns],
      ),
      false => realPatchConfig.dns,
    };
    rawConfig['dns'] = dns.toJson();
    rawConfig['dns']['nameserver-policy'] = {};
    for (final entry in dns.nameserverPolicy.entries) {
      rawConfig['dns']['nameserver-policy'][entry.key] =
          entry.value.splitByMultipleSeparators;
    }
  }
  // Force fake-ip so subscription DNS modes (redir-host/normal) don't crash Go core
  if (rawConfig['dns']['enhanced-mode'] != 'fake-ip') {
    rawConfig['dns']['enhanced-mode'] = 'fake-ip';
    rawConfig['dns']['fake-ip-range'] ??= '198.18.0.1/16';
  }
  // Ensure fake-ip-filter exists to prevent proxy servers and system domains from getting fake IPs
  rawConfig['dns']['fake-ip-filter'] ??= [
    '*.lan',
    '*.local',
    'localhost',
    '+.stun.*.*',
    '+.stun.*.*.*',
    'time.windows.com',
    'time.nist.gov',
    'time.apple.com',
    'time.cloudflare.com',
    'pool.ntp.org',
    '+.ntp.org',
    'dns.google',
    '*.msftncsi.com',
    'connectivitycheck.gstatic.com',
    'captive.apple.com',
  ];
  // ── Tối ưu cho mạng Trung Quốc ───────────────────────────────────────────
  // DNS nội địa TQ (DoH theo IP, không bị đầu độc, không cần bootstrap).
  // Với fake-ip, tên miền nước ngoài được phân giải ở phía máy chủ VPN nên
  // không cần DNS nước ngoài (8.8.8.8/1.1.1.1 bị chặn → gây chậm/timeout).
  const cnDoh = [
    'https://223.5.5.5/dns-query',
    'https://120.53.53.53/dns-query',
  ];
  rawConfig['dns']['enable'] = true;
  rawConfig['dns']['ipv6'] = false;
  rawConfig['dns']['default-nameserver'] = ['223.5.5.5', '119.29.29.29'];
  rawConfig['dns']['nameserver'] = cnDoh;
  // Phân giải tên miền máy chủ VPN bằng DNS nội địa → kết nối nhanh, không lỗi
  rawConfig['dns']['proxy-server-nameserver'] = cnDoh;
  rawConfig['dns'].remove('fallback');
  rawConfig['dns'].remove('fallback-filter');
  // nameserver-policy của gói có thể trỏ DNS nước ngoài (8.8.8.8, tls://1.1.1.1…)
  // → bị chặn ở TQ, gây treo phân giải. Bỏ policy, dùng DNS nội địa ở trên.
  rawConfig['dns']['nameserver-policy'] = {};
  // Sniffer: lấy tên miền từ TLS/HTTP/QUIC để rule theo tên miền chạy đúng
  if (rawConfig['sniffer'] == null || rawConfig['sniffer']['enable'] != true) {
    rawConfig['sniffer'] = {
      'enable': true,
      'force-dns-mapping': true,
      'parse-pure-ip': true,
      'override-destination': true,
      'sniff': {
        'HTTP': {
          'ports': ['80', '8080-8880'],
          'override-destination': true,
        },
        'TLS': {
          'ports': ['443', '8443'],
        },
        'QUIC': {
          'ports': ['443', '8443'],
        },
      },
    };
  }
  // GFW hay cắt kết nối "im lặng" → keep-alive ngắn giữ kết nối ổn định
  rawConfig['keep-alive-interval'] = 15;
  rawConfig['keep-alive-idle'] = 15;
  // Không dò tiến trình cho từng kết nối → giảm độ trễ & pin trên Android
  rawConfig['find-process-mode'] = 'off';
  rawConfig['ipv6'] = false;
  rawConfig['tcp-concurrent'] = realPatchConfig.tcpConcurrent;
  rawConfig['unified-delay'] = true;
  // Bảo mật: tắt cứng bộ điều khiển ngoài (API đọc được cấu hình/kết nối)
  rawConfig['external-controller'] = '';
  rawConfig.remove('external-controller-tls');
  rawConfig.remove('external-controller-unix');
  rawConfig.remove('external-controller-pipe');
  rawConfig.remove('secret');

  if (appendSystemDns) {
    final List<String> nameserver = List<String>.from(
      rawConfig['dns']['nameserver'] ?? [],
    );
    if (!nameserver.contains(systemDns)) {
      rawConfig['dns']['nameserver'] = [...nameserver, systemDns];
    }
  }
  List<String> rules = [];
  if (data.rules.isEmpty) {
    if (rawConfig['rules'] != null) {
      rules = List<String>.from(rawConfig['rules']);
    }
    if (addedRules.isNotEmpty) {
      final hasMatchPlaceholder = addedRules.any(
        (item) => item.ruleTarget?.toUpperCase() == 'MATCH',
      );
      String? replacementTarget;

      if (hasMatchPlaceholder) {
        for (int i = rules.length - 1; i >= 0; i--) {
          final parsed = Rule.parse(rules[i]);
          if (parsed.ruleAction == RuleAction.MATCH) {
            final target = parsed.ruleTarget;
            if (target != null && target.isNotEmpty) {
              replacementTarget = target;
              break;
            }
          }
        }
      }
      final List<String> finalAddedRules;

      if (replacementTarget?.isNotEmpty == true) {
        finalAddedRules = [];
        for (int i = 0; i < addedRules.length; i++) {
          final parsed = addedRules[i];
          if (parsed.ruleTarget?.toUpperCase() == 'MATCH') {
            finalAddedRules.add(
              parsed.copyWith(ruleTarget: replacementTarget).rawValue,
            );
          } else {
            finalAddedRules.add(addedRules[i].rawValue);
          }
        }
      } else {
        finalAddedRules = addedRules.map((e) => e.rawValue).toList();
      }
      rules = [...finalAddedRules, ...rules];
    }
  } else {
    rules = data.rules.map((item) => item.rawValue).toList();
  }
  if (data.proxyGroups.isNotEmpty) {
    rawConfig['proxy-groups'] = data.proxyGroups;
  }
  rules = _applyChinaToVietnamRouting(rawConfig, rules);
  rules = _applyAntiDpi(rawConfig, rules);
  rawConfig['rules'] = rules;
  final yaml = await _encodeYaml(Map<String, dynamic>.from(rawConfig));
  return VM2(yaml, yaml.toMd5());
}

// ─── Định tuyến cho khách ở Trung Quốc dùng dịch vụ Việt Nam ──────────────────
// Ưu tiên cao nhất (chèn trước luật của gói đăng ký):
//  1. Trang/app Việt Nam (.vn, Zalo, ngân hàng, báo, TMĐT, GEOIP VN)
//     → luôn qua VPN, đúng node người dùng đang chọn.
//  2. Mạng xã hội / dịch vụ quốc tế bị chặn ở TQ (Facebook, TikTok, YouTube,
//     Google, Telegram…) → luôn qua VPN, đúng node người dùng đang chọn.
//  3. Trang/app Trung Quốc → đi thẳng (nhanh, không bị app TQ chặn IP nước ngoài).
//  4. Còn lại → theo luật gói, cuối cùng MATCH → VPN.
// Tránh trường hợp gói có luật "Bypass VN" (GEOIP,VN,DIRECT) làm trang VN
// đi thẳng từ TQ → chậm hoặc bị chặn.

const _vnDomainSuffixes = [
  'vn',
  // Zalo / VNG
  'zalo.me', 'zaloapp.com', 'zadn.vn', 'zdn.vn', 'zmdcdn.me', 'zingmp3.vn',
  'vng.com.vn', 'zalopay.vn', 'zalopay.com.vn',
  // Ví / ngân hàng (tên miền không phải .vn)
  'momo.vn', 'mservice.io', 'momocdn.net', 'techcombank.com', 'sacombank.com',
  'vib.com.vn', 'tpb.vn', 'cake.vn', 'timo.vn',
  // Báo / nội dung
  'vnexpress.net', 'baomoi.com', 'nhaccuatui.com', 'cafef.vn',
  'webtretho.com', 'coccoc.com', 'voz.vn',
  // TMĐT / dịch vụ
  'chotot.com', 'thegioididong.com', 'dienmayxanh.com', 'bachhoaxanh.com',
  'xanhsm.com', 'be.com.vn', 'garena.vn',
];

const _globalBlockedInChina = [
  // Meta
  'facebook.com', 'fb.com', 'fb.me', 'fbcdn.net', 'fbsbx.com', 'messenger.com',
  'instagram.com', 'cdninstagram.com', 'threads.net', 'whatsapp.com',
  'whatsapp.net',
  // TikTok (bản quốc tế)
  'tiktok.com', 'tiktokv.com', 'tiktokcdn.com', 'tiktokcdn-us.com',
  'tiktokv.us', 'byteoversea.com', 'ibytedtos.com', 'ibyteimg.com',
  'ttwstatic.com', 'muscdn.com',
  // Google / YouTube
  'google.com', 'google.com.vn', 'googleapis.com', 'gstatic.com',
  'googlevideo.com', 'googleusercontent.com', 'ggpht.com', 'youtube.com',
  'youtu.be', 'ytimg.com', 'gmail.com', 'gvt1.com', 'gvt2.com',
  // Khác
  'telegram.org', 't.me', 'x.com', 'twitter.com', 'twimg.com',
  'discord.com', 'discord.gg', 'discordapp.com', 'line.me', 'line-scdn.net',
  'netflix.com', 'nflxvideo.net', 'spotify.com', 'wikipedia.org',
];

List<String> _applyChinaToVietnamRouting(
  Map rawConfig,
  List<String> rules,
) {
  // Nhóm chính = nhóm chọn node hiện trên màn hình (nhóm "select" đầu tiên).
  // Nếu không có thì lấy đích của MATCH.
  String? mainTarget;
  final groupsList = rawConfig['proxy-groups'];
  if (groupsList is List) {
    for (final g in groupsList) {
      if (g is Map &&
          g['name'] != null &&
          g['hidden'] != true &&
          g['type']?.toString().toLowerCase() == 'select') {
        mainTarget = g['name'].toString();
        break;
      }
    }
  }
  for (int i = rules.length - 1; i >= 0 && mainTarget == null; i--) {
    final parts = rules[i].split(',');
    if (parts.length >= 2 && parts[0].trim().toUpperCase() == 'MATCH') {
      mainTarget = parts[1].trim();
      break;
    }
  }
  final groups = rawConfig['proxy-groups'];
  if ((mainTarget == null ||
          mainTarget.toUpperCase() == 'DIRECT' ||
          mainTarget.toUpperCase() == 'REJECT') &&
      groups is List &&
      groups.isNotEmpty) {
    final first = groups.first;
    if (first is Map && first['name'] != null) {
      mainTarget = first['name'].toString();
    }
  }
  if (mainTarget == null || mainTarget.isEmpty) return rules;

  // Mọi lưu lượng qua VPN đều đi đúng node người dùng đang chọn (mainTarget).
  // (Trước đây trang VN + mạng xã hội bị ép sang nhóm 🇻🇳 tự động → chọn node
  //  Nhật vẫn ra IP Việt Nam. Đã bỏ theo yêu cầu 2026-12-19.)
  final forced = <String>[
    for (final d in _vnDomainSuffixes) 'DOMAIN-SUFFIX,$d,$mainTarget',
    for (final d in _globalBlockedInChina) 'DOMAIN-SUFFIX,$d,$mainTarget',
    'GEOIP,VN,$mainTarget',
    'GEOSITE,cn,DIRECT',
    'GEOIP,CN,DIRECT',
  ];
  // Bỏ các luật cũ trùng (vd. GEOIP,VN,DIRECT của gói "Bypass VN"),
  // và chuyển mọi luật đi VPN của gói về đúng nhóm người dùng đang chọn.
  final cleaned = rules
      .where((r) {
        final up = r.replaceAll(' ', '').toUpperCase();
        return !up.startsWith('GEOIP,VN,') &&
            !up.startsWith('DOMAIN-SUFFIX,VN,');
      })
      .map((r) => _retargetRule(r, mainTarget!))
      .toList();
  final hasMatch = cleaned.any(
    (r) => r.trim().toUpperCase().startsWith('MATCH,'),
  );
  return [
    ...forced,
    ...cleaned,
    if (!hasMatch) 'MATCH,$mainTarget',
  ];
}

// Đổi đích của 1 luật sang [target], trừ khi đích là DIRECT / REJECT* / PASS
// (giữ nguyên các luật đi thẳng hoặc chặn của gói).
String _retargetRule(String rule, String target) {
  final parts = rule.split(',');
  if (parts.length < 2) return rule;
  // SUB-RULE: phần đuôi là tên bộ luật con, không phải nhóm node
  if (parts[0].trim().toUpperCase() == 'SUB-RULE') return rule;
  // Tham số đuôi không phải đích: no-resolve, src
  int idx = parts.length - 1;
  while (idx > 0) {
    final p = parts[idx].trim().toLowerCase();
    if (p == 'no-resolve' || p == 'src') {
      idx--;
    } else {
      break;
    }
  }
  final current = parts[idx].trim();
  final up = current.toUpperCase();
  if (up == 'DIRECT' ||
      up.startsWith('REJECT') ||
      up == 'PASS' ||
      up == 'COMPATIBLE' ||
      current == target ||
      current.endsWith(')')) {
    return rule;
  }
  parts[idx] = target;
  return parts.join(',');
}

// ─── Ngụy trang chống DPI (chạy ngầm, không có tuỳ chọn trên giao diện) ───────
// 1. Dấu vân tay TLS giống Chrome (uTLS) cho mọi node TLS/REALITY → ClientHello
//    không lộ là Go/VPN, DPI thấy như trình duyệt vào web HTTPS bình thường.
// 2. Chặn QUIC (UDP/443) tới đích ngoài TQ → app tự lùi về TCP/TLS, đi gọn
//    trong đường REALITY (nhà mạng TQ bóp/chặn UDP rất mạnh).
List<String> _applyAntiDpi(Map rawConfig, List<String> rules) {
  rawConfig['global-client-fingerprint'] = 'chrome';
  final proxies = rawConfig['proxies'];
  if (proxies is List) {
    for (final p in proxies) {
      if (p is! Map) continue;
      final isTls = p['tls'] == true || p['reality-opts'] != null;
      final type = p['type']?.toString().toLowerCase();
      if (isTls || type == 'trojan') {
        final fp = p['client-fingerprint']?.toString() ?? '';
        if (fp.isEmpty || fp == 'none' || fp == 'golang') {
          p['client-fingerprint'] = 'chrome';
        }
      }
      // TFO dễ bị middlebox TQ chặn/đánh dấu
      p.remove('tfo');
    }
  }
  return [
    'AND,((NETWORK,UDP),(DST-PORT,443),(NOT,((GEOSITE,cn)))),REJECT',
    ...rules,
  ];
}

Future<List<String>> shakingProfileTask(
  VM2<Iterable<int>, Iterable<int>> data,
) async {
  return compute<
    VM3<Iterable<int>, Iterable<int>, RootIsolateToken>,
    List<String>
  >(_shakingProfileTask, VM3(data.a, data.b, RootIsolateToken.instance!));
}

Future<List<String>> _shakingProfileTask(
  VM3<Iterable<int>, Iterable<int>, RootIsolateToken> data,
) async {
  final profileIds = data.a;
  final scriptIds = data.b;
  final token = data.c;
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);
  final profilesDir = Directory(await appPath.profilesPath);
  final scriptsDir = Directory(await appPath.scriptsDirPath);
  final providersDir = Directory(await appPath.getProvidersRootPath());
  final List<String> targets = [];
  void scanDirectory(
    Directory dir,
    Iterable<int> baseNames, {
    bool skipProvidersFolder = false,
  }) {
    if (!dir.existsSync()) return;
    final entities = dir.listSync(recursive: false, followLinks: false);

    for (final entity in entities) {
      if (entity is File) {
        final id = basenameWithoutExtension(entity.path);
        if (!baseNames.contains(int.tryParse(id))) {
          targets.add(entity.path);
        }
      } else if (skipProvidersFolder && entity is Directory) {
        if (basename(entity.path) == 'providers') {
          continue;
        }
      }
    }
  }

  scanDirectory(profilesDir, profileIds, skipProvidersFolder: true);
  scanDirectory(providersDir, profileIds);
  scanDirectory(scriptsDir, scriptIds);
  return targets;
}

Future<String> encodeLogsTask(List<Log> data) async {
  return compute<List<Log>, String>(_encodeLogsTask, data);
}

Future<String> _encodeLogsTask(List<Log> data) async {
  final logsRaw = data.map((item) => item.toString());
  final logsRawString = logsRaw.join('\n');
  return logsRawString;
}

Future<MigrationData> oldToNowTask(Map<String, Object?> data) async {
  final homeDir = await appPath.homeDirPath;
  return compute<
    VM3<Map<String, Object?>, String, String>,
    MigrationData
  >(_oldToNowTask, VM3(data, homeDir, homeDir));
}

Future<MigrationData> _oldToNowTask(
  VM3<Map<String, Object?>, String, String> data,
) async {
  final configMap = data.a;
  final sourcePath = data.b;
  final targetPath = data.c;

  final accessControlMap = configMap['accessControl'];
  final isAccessControl = configMap['isAccessControl'];
  if (accessControlMap != null) {
    (accessControlMap as Map)['enable'] = isAccessControl;
    if (configMap['vpnProps'] != null) {
      final vpnPropsRaw = configMap['vpnProps'] as Map;
      vpnPropsRaw['accessControl'] = accessControlMap;
    }
  }
  if (configMap['vpnProps'] != null) {
    final vpnPropsRaw = configMap['vpnProps'] as Map;
    vpnPropsRaw['accessControlProps'] = vpnPropsRaw['accessControl'];
  }
  configMap['davProps'] = configMap['dav'];
  final appSettingProps =
      configMap['appSetting'] as Map<String, dynamic>? ?? {};
  appSettingProps['restoreStrategy'] = appSettingProps['recoveryStrategy'];
  configMap['appSettingProps'] = appSettingProps;
  configMap['proxiesStyleProps'] = configMap['proxiesStyle'];
  configMap['proxiesStyleProps'] = configMap['proxiesStyle'];
  // final overwriteMap = configMap['overwrite'] as Map? ?? {};
  // configMap['overwriteType'] = overwriteMap['type'];
  // configMap['scriptId'] = overwriteMap['scriptOverwrite'];
  List rawScripts = configMap['scripts'] as List<dynamic>? ?? [];
  if (rawScripts.isEmpty) {
    final scriptPropsJson = configMap['scriptProps'] as Map<String, dynamic>?;
    if (scriptPropsJson != null) {
      rawScripts = scriptPropsJson['scripts'] as List<dynamic>? ?? [];
    }
  }
  final Map<String, int> idMap = {};
  final List<Script> scripts = [];
  for (final rawScript in rawScripts) {
    final id = rawScript['id'] as String?;
    final content = rawScript['content'] as String?;
    final label = rawScript['label'] as String?;
    if (id == null || content == null || label == null) {
      continue;
    }
    final newId = idMap.updateCacheValue(rawScript['id'], () => snowflake.id);
    final path = _getScriptPath(targetPath, newId.toString());
    final file = File(path);
    await file.safeWriteAsString(content);
    scripts.add(
      Script(id: newId, label: label, lastUpdateTime: DateTime.now()),
    );
  }
  final List rawRules = configMap['rules'] as List<dynamic>? ?? [];
  final List<Rule> rules = [];
  final List<ProfileRuleLink> links = [];
  for (final rawRule in rawRules) {
    final id = idMap.updateCacheValue(rawRule['id'], () => snowflake.id);
    rawRule['id'] = id;
    final value = rawRule['value'] ?? '';
    rules.add(Rule.parse(value, id: id));
    links.add(ProfileRuleLink(ruleId: id));
  }
  final List rawProfiles = configMap['profiles'] as List<dynamic>? ?? [];
  final List<Profile> profiles = [];
  for (final rawProfile in rawProfiles) {
    final rawId = rawProfile['id'] as String?;
    if (rawId == null) {
      continue;
    }
    final profileId = idMap.updateCacheValue(rawId, () => snowflake.id);
    rawProfile['id'] = profileId;
    final overwrite = rawProfile['overwrite'] as Map?;
    if (overwrite != null) {
      final standardOverwrite = overwrite['standardOverwrite'] as Map?;
      if (standardOverwrite != null) {
        final addedRules = standardOverwrite['addedRules'] as List? ?? [];
        for (final addRule in addedRules) {
          final id = idMap.updateCacheValue(addRule['id'], () => snowflake.id);
          final value = addRule['value'] ?? '';
          rules.add(Rule.parse(value, id: id));
          links.add(
            ProfileRuleLink(
              profileId: profileId,
              ruleId: id,
              scene: RuleScene.added,
            ),
          );
        }
        final disabledRuleIds = standardOverwrite['disabledRuleIds'] as List?;
        if (disabledRuleIds != null) {
          for (final disabledRuleId in disabledRuleIds) {
            final newDisabledRuleId = idMap[disabledRuleId];
            if (newDisabledRuleId != null) {
              links.add(
                ProfileRuleLink(
                  profileId: profileId,
                  ruleId: newDisabledRuleId,
                  scene: RuleScene.disabled,
                ),
              );
            }
          }
        }
      }
      final scriptOverwrite = overwrite['scriptOverwrite'] as Map?;
      if (scriptOverwrite != null) {
        final scriptId = scriptOverwrite['scriptId'] as String?;
        rawProfile['scriptId'] = scriptId != null ? idMap[scriptId] : null;
      }
      rawProfile['overwriteType'] = overwrite['type'];
    }

    final sourceFile = File(_getProfilePath(sourcePath, rawId));
    final targetFilePath = _getProfilePath(targetPath, profileId.toString());
    await sourceFile.safeCopy(targetFilePath);
    profiles.add(Profile.fromJson(rawProfile));
  }
  final currentProfileId = configMap['currentProfileId'];
  configMap['currentProfileId'] = currentProfileId != null
      ? idMap[currentProfileId]
      : null;
  return MigrationData(
    configMap: configMap,
    profiles: profiles,
    rules: rules,
    scripts: scripts,
    links: links,
  );
}

Future<String> backupTask(
  Map<String, dynamic> configMap,
  Iterable<String> fileNames,
) async {
  return compute<
    VM3<Map<String, dynamic>, Iterable<String>, RootIsolateToken>,
    String
  >(_backupTask, VM3(configMap, fileNames, RootIsolateToken.instance!));
}

Future<String> _backupTask<T>(
  VM3<Map<String, dynamic>, Iterable<String>, RootIsolateToken> args,
) async {
  final configMap = args.a;
  final fileNames = args.b;
  final token = args.c;
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);
  final dbPath = await appPath.databasePath;
  final configStr = json.encode(configMap);
  final profilesDir = Directory(await appPath.profilesPath);
  final scriptsDir = Directory(await appPath.scriptsDirPath);
  final tempZipFilePath = await appPath.tempFilePath;
  final tempDBFile = File(await appPath.tempFilePath);
  final tempConfigFile = File(await appPath.tempFilePath);
  final dbFile = File(dbPath);
  if (await dbFile.exists()) {
    await dbFile.copy(tempDBFile.path);
  }
  final encoder = ZipFileEncoder();
  encoder.create(tempZipFilePath);
  await tempConfigFile.writeAsString(configStr);
  await encoder.addFile(tempDBFile, backupDatabaseName);
  await encoder.addFile(tempConfigFile, configJsonName);
  if (await profilesDir.exists()) {
    await encoder.addDirectory(
      profilesDir,
      filter: (file, _) {
        if (!fileNames.contains(basename(file.path))) {
          return ZipFileOperation.skip;
        }
        return ZipFileOperation.include;
      },
    );
  }
  if (await scriptsDir.exists()) {
    await encoder.addDirectory(
      scriptsDir,
      filter: (file, _) {
        if (!fileNames.contains(basename(file.path))) {
          return ZipFileOperation.skip;
        }
        return ZipFileOperation.include;
      },
    );
  }
  encoder.close();
  await tempConfigFile.safeDelete();
  await tempDBFile.safeDelete();
  return tempZipFilePath;
}

Future<MigrationData> restoreTask() async {
  return compute<RootIsolateToken, MigrationData>(
    _restoreTask,
    RootIsolateToken.instance!,
  );
}

Future<MigrationData> _restoreTask(RootIsolateToken token) async {
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);
  final backupFilePath = await appPath.backupFilePath;
  final restoreDirPath = await appPath.restoreDirPath;
  final homeDirPath = await appPath.homeDirPath;
  final zipDecoder = ZipDecoder();
  final input = InputFileStream(backupFilePath);
  final archive = zipDecoder.decodeStream(input);
  final dir = Directory(restoreDirPath);
  await dir.create(recursive: true);
  for (final file in archive.files) {
    final outPath = join(restoreDirPath, posix.normalize(file.name));
    final outputStream = OutputFileStream(outPath);
    file.writeContent(outputStream);
    await outputStream.close();
  }
  await input.close();
  final restoreConfigFile = File(join(restoreDirPath, configJsonName));
  if (!await restoreConfigFile.exists()) {
    throw currentAppLocalizations.invalidBackupFile;
  }
  final restoreConfigMap =
      json.decode(await restoreConfigFile.readAsString())
          as Map<String, Object?>?;
  final version = restoreConfigMap?['version'] ?? 0;
  MigrationData migrationData = MigrationData(configMap: restoreConfigMap);
  if (version == 0 && restoreConfigMap != null) {
    migrationData = await _oldToNowTask(
      VM3(restoreConfigMap, restoreDirPath, homeDirPath),
    );
    return migrationData;
  }
  final backupDatabaseFile = File(join(restoreDirPath, backupDatabaseName));
  if (!await backupDatabaseFile.exists()) {
    return migrationData;
  }
  final database = Database(
    driftDatabase(
      name: 'database',
      native: DriftNativeOptions(
        databaseDirectory: () async => Directory(restoreDirPath),
      ),
    ),
  );
  final results = await Future.wait([
    database.profilesDao.query().get(),
    database.scriptsDao.query().get(),
    database.rules.all().map((item) => item.toRule()).get(),
    database.profileRuleLinks.all().map((item) => item.toLink()).get(),
    database.proxyGroups.all().map((item) => item.toProxyGroup()).get(),
  ]);
  final profiles = results[0].cast<Profile>();
  final scripts = results[1].cast<Script>();
  final profilesMigration = profiles.map(
    (item) => VM2(
      _getProfilePath(restoreDirPath, item.id.toString()),
      _getProfilePath(homeDirPath, item.id.toString()),
    ),
  );
  final scriptsMigration = scripts.map(
    (item) => VM2(
      _getScriptPath(restoreDirPath, item.id.toString()),
      _getScriptPath(homeDirPath, item.id.toString()),
    ),
  );
  await _copyWithMapList([...profilesMigration, ...scriptsMigration]);
  migrationData = migrationData.copyWith(
    profiles: profiles,
    scripts: scripts,
    rules: results[2].cast<Rule>(),
    links: results[3].cast<ProfileRuleLink>(),
    proxyGroups: results[4].cast<ProxyGroup>(),
  );
  await database.close();
  return migrationData;
}

Future<void> _copyWithMapList(List<VM2<String, String>> copyMapList) async {
  await Future.wait(
    copyMapList.map((item) => File(item.a).safeCopy(item.b)).toList(),
  );
}

String _getScriptPath(String root, String fileName) {
  return join(root, 'scripts', '$fileName.js');
}

String _getProfilePath(String root, String fileName) {
  return join(root, 'profiles', '$fileName.yaml');
}

Future<List<T>> mapListTask<T, S>(List<S> results, T Function(S) mapper) async {
  return compute<VM2<List<S>, T Function(S)>, List<T>>(
    _mapListTask,
    VM2(results, mapper),
  );
}

Future<List<T>> _mapListTask<T, S>(VM2<List<S>, T Function(S)> vm2) async {
  final results = vm2.a;
  final mapper = vm2.b;
  return results.map((item) => mapper(item)).toList();
}
