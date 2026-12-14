import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/unlock_store.dart';
import 'waybi_bird.dart';

/// Waybi Plus: a one-time unlock with a 7-day free trial. No subscription and
/// no Waybi account are needed; the App Store purchase lives on the Apple ID.
class PlusPage extends StatefulWidget {
  const PlusPage({super.key, required this.unlock, required this.language});
  final WaybiUnlock unlock;
  final String language;
  @override
  State<PlusPage> createState() => _PlusPageState();
}

class _PlusPageState extends State<PlusPage> {
  UnlockOffer? _offer;
  bool _loading = true, _busy = false;
  String? _notice;
  bool _error = false;
  String t(String en, String zh) => widget.language == 'zh' ? zh : en;
  WaybiUnlock get unlock => widget.unlock;

  @override
  void initState() {
    super.initState();
    unlock.addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    unlock.removeListener(_changed);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _notice = null;
      _error = false;
    });
    try {
      final offer = await unlock.loadOffer();
      if (mounted) setState(() => _offer = offer);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _offer = null;
        _error = true;
        _notice = t(
          'Could not reach the App Store. Your map is ready to use; try again when connected.',
          '暂时无法连接 App Store。地图仍可使用，网络恢复后可重试。',
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _action(Future<String> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
      _error = false;
    });
    try {
      final notice = await action();
      if (mounted) setState(() => _notice = notice);
    } on UnlockPurchaseCancelled {
      if (mounted) {
        setState(
          () => _notice = t(
            'Purchase cancelled. Nothing was charged.',
            '已取消购买，没有产生任何费用。',
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = true;
        _notice = t(
          'Could not complete this step. Please try again; you are only charged once the App Store confirms.',
          '暂时无法完成，请重试。只有 App Store 确认后才会扣款。',
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _startTrial() async {
    await unlock.startTrial();
    await _load();
    return t(
      'Your 7-day free trial has started. Enjoy Waybi Plus.',
      '7 天免费试用已开始，尽情体验 Waybi Plus。',
    );
  }

  Future<String> _buy() async {
    await unlock.buy();
    await _load();
    return t(
      'Thank you! Waybi Plus is unlocked and yours to keep.',
      '谢谢支持！Waybi Plus 已解锁，一次购买，永久拥有。',
    );
  }

  Future<String> _restore() async {
    final owned = await unlock.restore();
    await _load();
    return owned
        ? t('Purchase restored. Waybi Plus is unlocked.', '已恢复购买，Waybi Plus 已解锁。')
        : t(
            'No Waybi Plus purchase was found for this Apple ID.',
            '此 Apple ID 下未找到 Waybi Plus 购买记录。',
          );
  }

  Future<void> _openDocument(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Keep the page usable if the browser cannot be opened.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t('Could not open this link. Please try again.', '暂时无法打开链接，请重试。'),
          ),
        ),
      );
    }
  }

  /// Everything listed here runs on the device, so it keeps working without
  /// the Waybi server.
  List<(IconData, String, String)> get _features => [
    (
      Icons.photo_camera_front_rounded,
      t('Camera alerts', '摄像头提醒'),
      t(
        'Spoken and on-screen alerts before spot-speed, red-light, average-speed and bus-lane cameras on your route.',
        '路线上的定点测速、闯红灯、区间测速和公交车道摄像头，提前语音和屏幕提醒。',
      ),
    ),
    (
      Icons.directions_bus_filled_rounded,
      t('Bus-lane warnings', '公交车道提醒'),
      t(
        'A heads-up before an active bus or transit lane on your route, including when a left turn needs it.',
        '路线前方有生效中的公交/专用车道时提前提醒，左转需要借道时也会提示。',
      ),
    ),
    (
      Icons.record_voice_over_rounded,
      t('Your navigation voice', '我的导航语音'),
      t(
        'Record your own turn-by-turn phrases. Recordings stay on this device; anything not recorded uses the standard voice.',
        '录下你自己的转弯播报短语，录音只保存在本机；没录的部分继续使用标准语音。',
      ),
    ),
    (
      Icons.flag_circle_rounded,
      t('Arrival Assistant', '到达辅助'),
      t(
        'Keep the destination, parking and final walking leg together, and remember where you parked.',
        '把目的地、停车和最后一段步行衔接起来，并记住你的停车位置。',
      ),
    ),
    (
      Icons.offline_bolt_rounded,
      t('Poor-signal cache', '弱网缓存'),
      t(
        'Retain useful journey context through a weak signal. Live updates still need a connection.',
        '信号弱时保留实用行程信息，实时更新仍需要网络。',
      ),
    ),
    (
      Icons.insights_rounded,
      t('Trip Intelligence', '行程洞察'),
      t(
        'See 30-day patterns, travel time and frequent destinations. Check camera updates whenever you need.',
        '查看近 30 天出行趋势、用时和常去地点，也能随时检查摄像头数据更新。',
      ),
    ),
  ];

  Widget _feature(IconData icon, String title, String description) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xffd0f58a),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 23, color: const Color(0xff152510)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  String? get _statusLine => switch (unlock.status) {
    UnlockStatus.owned => t('Plus is unlocked', 'Plus 已解锁'),
    UnlockStatus.trial =>
      unlock.trialDaysLeft == 1
          ? t('Free trial · 1 day left', '免费试用 · 剩 1 天')
          : t(
              'Free trial · ${unlock.trialDaysLeft} days left',
              '免费试用 · 剩 ${unlock.trialDaysLeft} 天',
            ),
    UnlockStatus.trialEnded => t(
      'Your free trial has ended',
      '免费试用已结束',
    ),
    UnlockStatus.locked => null,
  };

  Widget _priceCard(String price) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('plus-price'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: scheme.primaryContainer.withValues(alpha: .45),
        border: Border.all(color: scheme.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t('One-time unlock', '一次性买断'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 9),
          Text(
            price,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            t(
              'Pay once. No subscription and no renewals.',
              '付一次即可，不是订阅，不会自动续费。',
            ),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final owned = unlock.status == UnlockStatus.owned;
    final offer = _offer;
    final price = offer?.price ?? unlockFallbackPrice;
    final storeReady = !_loading && offer?.available == true;
    final canTrial = storeReady && offer!.trialAvailable && !unlock.trialUsed;
    final status = _statusLine;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Waybi Plus',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xff152510),
              borderRadius: BorderRadius.circular(27),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        t('PAY ONCE · KEEP IT', '一次购买 · 永久拥有'),
                        style: const TextStyle(
                          color: Color(0xffd0f58a),
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const WaybiBird(size: 74),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  t('A little more ahead.', '提前一点，\n从容一点。'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 33,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.8,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  t(
                    'Camera and bus-lane alerts, your own navigation voice and a smoother arrival. Try it free for 7 days.',
                    '摄像头和公交车道提醒、你自己的导航语音、更顺畅的到达体验。可免费试用 7 天。',
                  ),
                  style: const TextStyle(
                    color: Color(0xffc4d3b8),
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                if (status != null) ...[
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Icon(
                        owned || unlock.trialActive
                            ? Icons.verified_rounded
                            : Icons.lock_clock_rounded,
                        color: const Color(0xffd0f58a),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          status,
                          key: const ValueKey('plus-status'),
                          style: const TextStyle(
                            color: Color(0xffd0f58a),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 25),
          Text(
            t('What Plus unlocks', 'Plus 解锁的功能'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 13),
          for (final feature in _features)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _feature(feature.$1, feature.$2, feature.$3),
            ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(19),
            ),
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                t('The essentials stay free', '基础功能，继续免费'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                t(
                  'Maps · search · navigation · cameras on the map',
                  '地图 · 搜索 · 导航 · 地图上的摄像头',
                ),
                style: const TextStyle(fontSize: 11),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(
                    t(
                      'Maps, search, turn-by-turn navigation, camera locations and counts on the map and in the Journey Brief, parking discovery and trip history remain available to everyone.',
                      '地图、搜索、逐向导航、地图和行程简报中的摄像头位置与数量、停车发现和行程记录，向所有用户开放。',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          if (_loading)
            const LinearProgressIndicator(minHeight: 2)
          else if (owned)
            Text(
              unlock.legacyPlus && !unlock.owned
                  ? t(
                      'Plus is included with your Waybi account.',
                      '你的 Waybi 账户已包含 Plus。',
                    )
                  : t(
                      'Unlocked with a one-time purchase on your Apple ID. Use Restore purchases on a new iPhone.',
                      '已通过 Apple ID 一次性购买解锁。换新 iPhone 时点“恢复购买”即可。',
                    ),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            )
          else ...[
            _priceCard(price),
            const SizedBox(height: 12),
            Text(
              key: const ValueKey('plus-terms'),
              !storeReady
                  ? t(
                      'The unlock is not available on this device yet. You can keep using the free map.',
                      '当前设备暂未开放解锁，你可以继续使用免费地图。',
                    )
                  : canTrial
                  ? t(
                      'Try everything above free for 7 days. After 7 days these features lock again unless you unlock Waybi Plus for $price, a one-time purchase. Starting the trial costs nothing and does not renew.',
                      '以上功能可免费试用 7 天。7 天后这些功能会重新锁定，除非你以 $price 一次性解锁 Waybi Plus。开始试用不收费，也不会自动续费。',
                    )
                  : t(
                      'One payment of $price unlocks everything above on this Apple ID.',
                      '一次支付 $price，即可在此 Apple ID 下解锁以上全部功能。',
                    ),
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (_offer == null && !_loading)
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(t('Try again', '重试')),
            ),
          if (unlock.supported && !unlock.owned)
            TextButton(
              key: const ValueKey('plus-restore'),
              onPressed: _busy ? null : () => _action(_restore),
              child: Text(t('Restore purchases', '恢复购买')),
            ),
          const SizedBox(height: 17),
          Text(
            t(
              'CarPlay is awaiting Apple authorization and is not an available Plus feature yet.',
              'CarPlay 仍在等待 Apple 授权，目前不作为已可用的 Plus 功能提供。',
            ),
            style: TextStyle(
              fontSize: 10,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: () => _openDocument(
                  'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
                ),
                child: Text(t('Terms of use (EULA)', '使用条款（EULA）')),
              ),
              TextButton(
                onPressed: () => _openDocument(
                  widget.language == 'zh'
                      ? 'https://waybi.co/zh/privacy/'
                      : 'https://waybi.co/privacy/',
                ),
                child: Text(t('Privacy & data', '隐私与数据')),
              ),
              TextButton(
                onPressed: () => _openDocument(
                  widget.language == 'zh'
                      ? 'https://waybi.co/zh/terms/'
                      : 'https://waybi.co/terms/',
                ),
                child: Text(t('Waybi terms', 'Waybi 使用条款')),
              ),
              TextButton(
                onPressed: () => _openDocument(
                  widget.language == 'zh'
                      ? 'https://waybi.co/zh/support/'
                      : 'https://waybi.co/support/',
                ),
                child: Text(t('Help & support', '帮助与支持')),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _notice!,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: _error ? scheme.error : scheme.primary,
                      ),
                    ),
                  ),
                ),
              if (owned)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('plus-done'),
                    onPressed: () => Navigator.of(
                      context,
                    ).popUntil((route) => route.isFirst),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(49),
                    ),
                    child: Text(t('Let’s go, Waybi', '回到地图，出发吧')),
                  ),
                )
              else ...[
                if (canTrial)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey('plus-trial'),
                      onPressed: _busy ? null : () => _action(_startTrial),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(49),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t('Start 7-day free trial', '开始 7 天免费试用')),
                    ),
                  ),
                if (canTrial) const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: canTrial
                      ? OutlinedButton(
                          key: const ValueKey('plus-buy'),
                          onPressed: _busy ? null : () => _action(_buy),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(45),
                          ),
                          child: Text(t('Unlock now · $price', '立即解锁 · $price')),
                        )
                      : FilledButton(
                          key: const ValueKey('plus-buy'),
                          onPressed: _busy || !storeReady
                              ? null
                              : () => _action(_buy),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(49),
                          ),
                          child: _busy
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  storeReady
                                      ? t(
                                          'Unlock Waybi Plus · $price',
                                          '解锁 Waybi Plus · $price',
                                        )
                                      : t('Unlock coming soon', '解锁即将开放'),
                                ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
