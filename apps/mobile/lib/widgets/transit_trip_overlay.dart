import '../theme/waybi_theme.dart';

import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../domain/route_option.dart';
import '../drive/navigation_language.dart';

const _ink = WaybiColors.darkOcean;
const _accent = WaybiColors.sky;

String _duration(int seconds, bool zh) {
  final duration = Duration(seconds: seconds);
  if (duration.inHours >= 1) {
    final minutes = duration.inMinutes.remainder(60);
    return minutes == 0
        ? (zh ? '${duration.inHours} 小时' : '${duration.inHours} hr')
        : (zh
              ? '${duration.inHours} 小时 $minutes 分钟'
              : '${duration.inHours} hr $minutes min');
  }
  final minutes = duration.inMinutes.clamp(1, 999);
  return zh ? '$minutes 分钟' : '$minutes min';
}

class TransitTripOverlay extends StatelessWidget {
  const TransitTripOverlay({
    super.key,
    required this.destinationTitle,
    required this.route,
    required this.gpsAccuracy,
    required this.onEnd,
    required this.onRecenter,
    this.language = 'en',
  });

  final String destinationTitle;
  final RouteOption route;
  final double? gpsAccuracy;
  final VoidCallback onEnd;
  final VoidCallback onRecenter;
  final String language;

  @override
  Widget build(BuildContext context) {
    final zh = language == 'zh';
    String text(String en, String chinese) => zh ? chinese : en;
    final distance = navigationMetres(
      route.distanceMeters,
      language,
      wholeKilometresFrom: 10000,
    );
    final gps = gpsAccuracy == null
        ? '—'
        : '±${gpsAccuracy!.round()} ${zh ? '米' : 'm'}';
    final arrival = TimeOfDay.fromDateTime(
      DateTime.now().add(Duration(seconds: route.durationSeconds)),
    ).format(context);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          Positioned(
            top: 10,
            left: 14,
            right: 14,
            child: PointerInterceptor(
              child: Material(
                color: _ink,
                elevation: 12,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.directions_transit_rounded,
                        color: _accent,
                        size: 34,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              text('TRANSIT TRIP', '公交行程'),
                              style: const TextStyle(
                                color: _accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              destinationTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: onRecenter,
                        tooltip: text('Recenter', '回到当前位置'),
                        icon: const Icon(
                          Icons.my_location_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PointerInterceptor(
              child: Material(
                color: Colors.white,
                elevation: 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(27),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _duration(route.durationSeconds, zh),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    text(
                                      '$distance · arrive $arrival · GPS $gps',
                                      '$distance · $arrival 到达 · GPS $gps',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF6D7A73),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: onEnd,
                              style: FilledButton.styleFrom(
                                backgroundColor: _accent,
                                foregroundColor: _ink,
                              ),
                              icon: const Icon(Icons.stop_rounded),
                              label: Text(text('End trip', '结束行程')),
                            ),
                          ],
                        ),
                        if (route.transit.isNotEmpty) ...[
                          const Divider(height: 22),
                          SizedBox(
                            height: 92,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: route.transit.length,
                              separatorBuilder: (_, _) =>
                                  const Icon(Icons.chevron_right_rounded),
                              itemBuilder: (context, index) {
                                final leg = route.transit[index];
                                return Container(
                                  width: 190,
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF2F4F8),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        [leg.lineName, leg.headsign]
                                            .where((v) => v.isNotEmpty)
                                            .join(' → '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${leg.departureStop} → ${leg.arrivalStop}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF67736D),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
