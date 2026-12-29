import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/path.dart';
import 'package:path/path.dart' show join;
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'custom_country_group_settings_v1';

class CountryGroupSpec {
  final String id;
  final String label;
  final String regexPattern;

  const CountryGroupSpec({
    required this.id,
    required this.label,
    required this.regexPattern,
  });
}

/// Built-in country/region matchers covering major airport naming formats.
/// All variants of the same country (e.g. US / US1 / US2 / LosAngeles / 美国)
/// are merged into the single group for that country.
const List<CountryGroupSpec> kCountryGroupSpecs = [
  CountryGroupSpec(
    id: 'US',
    label: '🇺🇸 美国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:us\d*|usa)(?:$|[\s\-_|】\])0-9])|美国|美区|洛杉矶|圣何塞|西雅图|纽约|达拉斯|芝加哥|硅谷|弗吉尼亚|凤凰城|波特兰|迈阿密|亚特兰大|拉斯维加斯|los\s*angeles|san\s*jose|seattle|new\s*york|dallas|chicago|silicon|ashburn|phoenix|miami|atlanta|united\s*states|america|🇺🇸',
  ),
  CountryGroupSpec(
    id: 'HK',
    label: '🇭🇰 香港',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:hk\d*|hkg)(?:$|[\s\-_|】\])0-9])|香港|hong\s*kong|🇭🇰',
  ),
  CountryGroupSpec(
    id: 'TW',
    label: '🇹🇼 台湾',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:tw\d*|twn)(?:$|[\s\-_|】\])0-9])|台湾|台北|新北|彰化|高雄|taiwan|taipei|🇹🇼',
  ),
  CountryGroupSpec(
    id: 'JP',
    label: '🇯🇵 日本',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:jp\d*|jpn)(?:$|[\s\-_|】\])0-9])|日本|东京|大阪|埼玉|名古屋|福冈|tokyo|osaka|japan|🇯🇵',
  ),
  CountryGroupSpec(
    id: 'KR',
    label: '🇰🇷 韩国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:kr\d*|kor)(?:$|[\s\-_|】\])0-9])|韩国|首尔|春川|釜山|仁川|seoul|korea|🇰🇷',
  ),
  CountryGroupSpec(
    id: 'SG',
    label: '🇸🇬 新加坡',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:sg\d*|sgp)(?:$|[\s\-_|】\])0-9])|新加坡|狮城|singapore|🇸🇬',
  ),
  CountryGroupSpec(
    id: 'GB',
    label: '🇬🇧 英国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:uk\d*|gb\d*|gbr)(?:$|[\s\-_|】\])0-9])|英国|伦敦|曼彻斯特|london|united\s*kingdom|britain|england|🇬🇧',
  ),
  CountryGroupSpec(
    id: 'DE',
    label: '🇩🇪 德国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:de\d*|deu)(?:$|[\s\-_|】\])0-9])|德国|法兰克福|柏林|慕尼黑|frankfurt|berlin|germany|🇩🇪',
  ),
  CountryGroupSpec(
    id: 'FR',
    label: '🇫🇷 法国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:fr\d*|fra)(?:$|[\s\-_|】\])0-9])|法国|巴黎|马赛|paris|france|🇫🇷',
  ),
  CountryGroupSpec(
    id: 'NL',
    label: '🇳🇱 荷兰',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:nl\d*|nld)(?:$|[\s\-_|】\])0-9])|荷兰|阿姆斯特丹|amsterdam|netherlands|🇳🇱',
  ),
  CountryGroupSpec(
    id: 'CA',
    label: '🇨🇦 加拿大',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ca\d*|can)(?:$|[\s\-_|】\])0-9])|加拿大|多伦多|温哥华|蒙特利尔|toronto|vancouver|montreal|canada|🇨🇦',
  ),
  CountryGroupSpec(
    id: 'AU',
    label: '🇦🇺 澳大利亚',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:au\d*|aus)(?:$|[\s\-_|】\])0-9])|澳大利亚|澳洲|悉尼|墨尔本|sydney|melbourne|australia|🇦🇺',
  ),
  CountryGroupSpec(
    id: 'IN',
    label: '🇮🇳 印度',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:in\d*|ind)(?:$|[\s\-_|】\])0-9])|印度|孟买|班加罗尔|新德里|mumbai|bangalore|india|🇮🇳',
  ),
  CountryGroupSpec(
    id: 'MY',
    label: '🇲🇾 马来西亚',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:my\d*|mys)(?:$|[\s\-_|】\])0-9])|马来西亚|马来|吉隆坡|kuala\s*lumpur|malaysia|🇲🇾',
  ),
  CountryGroupSpec(
    id: 'TH',
    label: '🇹🇭 泰国',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:th\d*|tha)(?:$|[\s\-_|】\])0-9])|泰国|曼谷|bangkok|thailand|🇹🇭',
  ),
  CountryGroupSpec(
    id: 'VN',
    label: '🇻🇳 越南',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:vn\d*|vnm)(?:$|[\s\-_|】\])0-9])|越南|胡志明|河内|vietnam|🇻🇳',
  ),
  CountryGroupSpec(
    id: 'PH',
    label: '🇵🇭 菲律宾',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ph\d*|phl)(?:$|[\s\-_|】\])0-9])|菲律宾|马尼拉|manila|philippines|🇵🇭',
  ),
  CountryGroupSpec(
    id: 'ID',
    label: '🇮🇩 印度尼西亚',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:id\d*|idn)(?:$|[\s\-_|】\])0-9])|印度尼西亚|印尼|雅加达|jakarta|indonesia|🇮🇩',
  ),
  CountryGroupSpec(
    id: 'RU',
    label: '🇷🇺 俄罗斯',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ru\d*|rus)(?:$|[\s\-_|】\])0-9])|俄罗斯|莫斯科|圣彼得堡|moscow|russia|🇷🇺',
  ),
  CountryGroupSpec(
    id: 'TR',
    label: '🇹🇷 土耳其',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:tr\d*|tur)(?:$|[\s\-_|】\])0-9])|土耳其|伊斯坦布尔|istanbul|turkey|🇹🇷',
  ),
  CountryGroupSpec(
    id: 'AR',
    label: '🇦🇷 阿根廷',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ar\d*|arg)(?:$|[\s\-_|】\])0-9])|阿根廷|布宜诺斯艾利斯|argentina|🇦🇷',
  ),
  CountryGroupSpec(
    id: 'CH',
    label: '🇨🇭 瑞士',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ch\d*|che)(?:$|[\s\-_|】\])0-9])|瑞士|苏黎世|日内瓦|zurich|switzerland|🇨🇭',
  ),
  CountryGroupSpec(
    id: 'BR',
    label: '🇧🇷 巴西',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:br\d*|bra)(?:$|[\s\-_|】\])0-9])|巴西|圣保罗|brazil|🇧🇷',
  ),
  CountryGroupSpec(
    id: 'IT',
    label: '🇮🇹 意大利',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:it\d*|ita)(?:$|[\s\-_|】\])0-9])|意大利|米兰|罗马|milan|italy|🇮🇹',
  ),
  CountryGroupSpec(
    id: 'ES',
    label: '🇪🇸 西班牙',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:es\d*|esp)(?:$|[\s\-_|】\])0-9])|西班牙|马德里|巴塞罗那|madrid|spain|🇪🇸',
  ),
  CountryGroupSpec(
    id: 'SE',
    label: '🇸🇪 瑞典',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:se\d*|swe)(?:$|[\s\-_|】\])0-9])|瑞典|斯德哥尔摩|stockholm|sweden|🇸🇪',
  ),
  CountryGroupSpec(
    id: 'IE',
    label: '🇮🇪 爱尔兰',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ie\d*|irl)(?:$|[\s\-_|】\])0-9])|爱尔兰|都柏林|dublin|ireland|🇮🇪',
  ),
  CountryGroupSpec(
    id: 'PL',
    label: '🇵🇱 波兰',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:pl\d*|pol)(?:$|[\s\-_|】\])0-9])|波兰|华沙|warsaw|poland|🇵🇱',
  ),
  CountryGroupSpec(
    id: 'UA',
    label: '🇺🇦 乌克兰',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ua\d*|ukr)(?:$|[\s\-_|】\])0-9])|乌克兰|基辅|ukraine|🇺🇦',
  ),
  CountryGroupSpec(
    id: 'AE',
    label: '🇦🇪 阿联酋',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:ae\d*|are)(?:$|[\s\-_|】\])0-9])|阿联酋|迪拜|dubai|uae|🇦🇪',
  ),
  CountryGroupSpec(
    id: 'ZA',
    label: '🇿🇦 南非',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:za\d*|zaf)(?:$|[\s\-_|】\])0-9])|南非|约翰内斯堡|south\s*africa|🇿🇦',
  ),
  CountryGroupSpec(
    id: 'MX',
    label: '🇲🇽 墨西哥',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:mx\d*|mex)(?:$|[\s\-_|】\])0-9])|墨西哥|mexico|🇲🇽',
  ),
  CountryGroupSpec(
    id: 'CL',
    label: '🇨🇱 智利',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:cl\d*|chl)(?:$|[\s\-_|】\])0-9])|智利|圣地亚哥|chile|🇨🇱',
  ),
  CountryGroupSpec(
    id: 'IL',
    label: '🇮🇱 以色列',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:il\d*|isr)(?:$|[\s\-_|】\])0-9])|以色列|特拉维夫|israel|🇮🇱',
  ),
  CountryGroupSpec(
    id: 'NZ',
    label: '🇳🇿 新西兰',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:nz\d*|nzl)(?:$|[\s\-_|】\])0-9])|新西兰|奥克兰|auckland|new\s*zealand|🇳🇿',
  ),
  CountryGroupSpec(
    id: 'MO',
    label: '🇲🇴 澳门',
    regexPattern:
        r'(?:^|[\s\-_|【\[(])(?:mo\d*|mac)(?:$|[\s\-_|】\])0-9])|澳门|macau|macao|🇲🇴',
  ),
];

class CountryGroupSettings {
  final bool enabled;
  final bool hideInfoGroups;
  final Map<String, int> orders;

  const CountryGroupSettings({
    this.enabled = true,
    this.hideInfoGroups = true,
    this.orders = const {},
  });

  int orderOf(String countryId) => orders[countryId] ?? 0;

  CountryGroupSettings copyWith({
    bool? enabled,
    bool? hideInfoGroups,
    Map<String, int>? orders,
  }) {
    return CountryGroupSettings(
      enabled: enabled ?? this.enabled,
      hideInfoGroups: hideInfoGroups ?? this.hideInfoGroups,
      orders: orders ?? this.orders,
    );
  }

  /// Returns all countries sorted by sequence descending (largest first),
  /// preserving default order on ties.
  List<CountryGroupSpec> sortedSpecs() {
    final indexed = kCountryGroupSpecs.asMap().entries.toList();
    indexed.sort((a, b) {
      final orderDiff = orderOf(b.value.id).compareTo(orderOf(a.value.id));
      if (orderDiff != 0) return orderDiff;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'hideInfoGroups': hideInfoGroups,
    'orders': orders,
  };

  factory CountryGroupSettings.fromJson(Map<String, Object?> jsonMap) {
    final rawOrders = jsonMap['orders'];
    final parsedOrders = <String, int>{};
    if (rawOrders is Map) {
      for (final entry in rawOrders.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is int) {
          parsedOrders[key] = value;
        } else if (value is num) {
          parsedOrders[key] = value.toInt();
        } else if (value is String) {
          final parsed = int.tryParse(value);
          if (parsed != null) {
            parsedOrders[key] = parsed;
          }
        }
      }
    }
    return CountryGroupSettings(
      enabled: jsonMap['enabled'] is bool ? jsonMap['enabled']! as bool : true,
      hideInfoGroups: jsonMap['hideInfoGroups'] is bool
          ? jsonMap['hideInfoGroups']! as bool
          : true,
      orders: parsedOrders,
    );
  }

  static Future<CountryGroupSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) {
        return const CountryGroupSettings();
      }
      final decoded = json.decode(raw);
      if (decoded is Map) {
        return CountryGroupSettings.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {}
    return const CountryGroupSettings();
  }

  static Future<void> save(CountryGroupSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, json.encode(settings.toJson()));
  }
}

String _fingerprint(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

String buildBuiltinCountryGroupScript({
  required CountryGroupSettings settings,
  String? userScriptContent,
}) {
  final orderedRules = settings.sortedSpecs();
  final rulesJson = json.encode([
    for (final spec in orderedRules)
      {'name': spec.label, 'pattern': spec.regexPattern},
  ]);

  final hasUserScript =
      userScriptContent != null && userScriptContent.trim().isNotEmpty;
  final userScriptWrapper = hasUserScript
      ? '''
const __runUserMain = (config) => {
  $userScriptContent
  if (typeof main === 'function') {
    return main(config) || config;
  }
  return config;
};
'''
      : '';

  return '''
$userScriptWrapper
const __builtinCountryGroupMain = (config) => {
  if (!config || !Array.isArray(config.proxies) || config.proxies.length === 0) {
    return config;
  }

  const infoRegex = /剩余流量|套餐到期|本月流量|套餐类型|距离下次重置|到期时间|官网|网址|客服|失联|公告|更新订阅|过期/i;
  const hideInfoGroups = ${settings.hideInfoGroups ? 'true' : 'false'};
  const rawRules = $rulesJson;
  const countryRules = rawRules.map((item) => ({
    name: item.name,
    regex: new RegExp(item.pattern, 'i'),
  }));

  const buckets = {};
  const otherNodes = [];

  for (const proxy of config.proxies) {
    const name = proxy && proxy.name ? String(proxy.name) : '';
    if (!name || infoRegex.test(name)) {
      continue;
    }
    let matched = false;
    for (const rule of countryRules) {
      if (rule.regex.test(name)) {
        if (!buckets[rule.name]) {
          buckets[rule.name] = [];
        }
        buckets[rule.name].push(name);
        matched = true;
        break;
      }
    }
    if (!matched) {
      otherNodes.push(name);
    }
  }

  const countryGroups = [];
  for (const rule of countryRules) {
    const nodes = buckets[rule.name];
    if (nodes && nodes.length > 0) {
      countryGroups.push({
        name: rule.name,
        type: 'select',
        proxies: nodes,
      });
    }
  }

  const otherGroupName = '🌐 其他地区';
  const nonCountryAutoGroups = [];
  if (otherNodes.length > 0) {
    nonCountryAutoGroups.push({
      name: otherGroupName,
      type: 'select',
      proxies: otherNodes,
    });
  }

  if (countryGroups.length === 0 && nonCountryAutoGroups.length === 0) {
    return config;
  }

  const countryGroupNames = countryGroups.map((g) => g.name);
  const allRegionGroupNames = [
    ...countryGroupNames,
    ...nonCountryAutoGroups.map((g) => g.name),
  ];

  const existingGroups = Array.isArray(config['proxy-groups']) ? config['proxy-groups'] : [];
  const referencedTargets = new Set();
  if (Array.isArray(config.rules)) {
    for (const rule of config.rules) {
      if (typeof rule !== 'string') continue;
      const parts = rule.split(',');
      if (parts.length >= 2) {
        const last = parts[parts.length - 1].trim();
        const prev = parts[parts.length - 2].trim();
        referencedTargets.add(last);
        if (last.toLowerCase() === 'no-resolve') {
          referencedTargets.add(prev);
        }
      }
    }
  }

  let mainIdx = existingGroups.findIndex(
    (g) => g && g.type === 'select' && /节点选择|proxy|代理选择|手动选择/i.test(String(g.name || ''))
  );
  if (mainIdx === -1) {
    mainIdx = existingGroups.findIndex(
      (g) => g && g.type === 'select' && !infoRegex.test(String(g.name || ''))
    );
  }
  const mainName = (mainIdx !== -1 && existingGroups[mainIdx])
    ? String(existingGroups[mainIdx].name)
    : '🛸 节点选择';

  const generatedNameSet = new Set(allRegionGroupNames);
  const restGroups = [];
  let mainGroupObj = null;

  for (const group of existingGroups) {
    if (!group || !group.name) continue;
    const gName = String(group.name);
    if (generatedNameSet.has(gName)) {
      continue;
    }
    if (gName === mainName) {
      mainGroupObj = {
        ...group,
        proxies: allRegionGroupNames,
      };
      continue;
    }
    if (hideInfoGroups && infoRegex.test(gName) && !referencedTargets.has(gName)) {
      continue;
    }
    restGroups.push(group);
  }

  if (!mainGroupObj) {
    mainGroupObj = {
      name: mainName,
      type: 'select',
      proxies: allRegionGroupNames,
    };
  }

  // Countries come first (in user priority order), followed by non-country groups.
  config['proxy-groups'] = [
    mainGroupObj,
    ...countryGroups,
    ...nonCountryAutoGroups,
    ...restGroups,
  ];
  return config;
};

const main = (config) => {
  ${hasUserScript ? 'config = __runUserMain(config);' : ''}
  return __builtinCountryGroupMain(config);
};
''';
}

/// Writes the synthesized built-in script to a content-hashed path so Recipe
/// equality automatically detects any order or setting changes.
Future<String> writeBuiltinCountryGroupScript({
  required CountryGroupSettings settings,
  String? userScriptContent,
}) async {
  final content = buildBuiltinCountryGroupScript(
    settings: settings,
    userScriptContent: userScriptContent,
  );
  final hash = _fingerprint(content);
  final homeDir = await appPath.homeDirPath;
  final dir = Directory(join(homeDir, 'builtin_scripts'));
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  final targetName = 'country_group_$hash.js';
  final targetPath = join(dir.path, targetName);
  final file = File(targetPath);
  if (!file.existsSync()) {
    await file.writeAsString(content);
  }
  try {
    for (final entity in dir.listSync()) {
      if (entity is File && !entity.path.endsWith(targetName)) {
        entity.deleteSync();
      }
    }
  } catch (_) {}
  return targetPath;
}
