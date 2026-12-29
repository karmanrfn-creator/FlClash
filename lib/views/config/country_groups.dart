import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/country_group_config.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CountryGroupsView extends ConsumerStatefulWidget {
  const CountryGroupsView({super.key});

  @override
  ConsumerState<CountryGroupsView> createState() => _CountryGroupsViewState();
}

class _CountryGroupsViewState extends ConsumerState<CountryGroupsView> {
  CountryGroupSettings _settings = const CountryGroupSettings();
  bool _loading = true;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final loaded = await CountryGroupSettings.load();
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _loading = false;
    });
  }

  Future<void> _saveAndApply(CountryGroupSettings next) async {
    setState(() {
      _settings = next;
      _applying = true;
    });
    await CountryGroupSettings.save(next);
    try {
      await ref.read(setupActionProvider.notifier).applyProfile(force: true);
    } finally {
      if (mounted) {
        setState(() {
          _applying = false;
        });
      }
    }
  }

  Future<void> _handleResetOrders() async {
    final confirmed = await dialogs.showMessage(
      message: const TextSpan(text: '确认将所有国家的排序序列重置为 0？'),
      destructive: true,
      confirmText: '重置',
    );
    if (confirmed != true) return;
    await _saveAndApply(_settings.copyWith(orders: const {}));
  }

  String? _validateOrder(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '请输入 0 或正整数';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0 || parsed > 999999) {
      return '请输入 0 ~ 999999 之间的整数';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final sortedCountries = _settings.sortedSpecs();
    return Scaffold(
      title: '国家分组与排序',
      isLoading: _loading || _applying,
      body: SectionsView(
        children: [
          generateSection(
            title: '全局自动分组',
            items: [
              ListItem.toggle(
                title: const Text('所有订阅自动按国家分组'),
                subtitle: const Text('无需导入外部脚本，换任何新订阅链接均自动生效'),
                value: _settings.enabled,
                onChanged: (value) {
                  unawaited(_saveAndApply(_settings.copyWith(enabled: value)));
                },
              ),
              ListItem.toggle(
                title: const Text('隐藏机场信息占位组'),
                subtitle: const Text('自动移除未被引用的客服/流量/套餐到期提示组'),
                value: _settings.hideInfoGroups,
                onChanged: (value) {
                  unawaited(
                    _saveAndApply(_settings.copyWith(hideInfoGroups: value)),
                  );
                },
              ),
              ListItem(
                title: const Text('重置全部国家序列'),
                subtitle: const Text('将所有国家序列恢复为 0'),
                onTap: _handleResetOrders,
              ),
            ],
          ),
          generateSection(
            title: '国家排序（序列越大越靠前，非国家排在所有国家之后）',
            last: true,
            items: [
              for (final country in sortedCountries)
                ListItem.input(
                  title: Text(country.label),
                  subtitle: Text(
                    _settings.orderOf(country.id) > 0
                        ? '序列：${_settings.orderOf(country.id)}'
                        : '序列：0（默认顺序）',
                  ),
                  dialogTitle: '${country.label} - 设置排序序列',
                  value: '${_settings.orderOf(country.id)}',
                  hintText: '输入数字，越大越靠前（例如 100）',
                  keyboardType: TextInputType.number,
                  resetValue: '0',
                  validator: _validateOrder,
                  onChanged: (rawValue) {
                    if (rawValue == null) return;
                    final parsed = int.tryParse(rawValue.trim());
                    if (parsed == null || parsed < 0) return;
                    final nextOrders = Map<String, int>.from(_settings.orders);
                    if (parsed == 0) {
                      nextOrders.remove(country.id);
                    } else {
                      nextOrders[country.id] = parsed;
                    }
                    unawaited(
                      _saveAndApply(_settings.copyWith(orders: nextOrders)),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
