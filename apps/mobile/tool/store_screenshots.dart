// App Store screenshots of the production widgets, on the iOS simulator.
//
// Each launch renders one scene with live Waybi data (the published NZTA
// camera list, Waybi routing and the bundled Auckland Transport lane list) at
// public places only. No GPS, account or purchase is touched: the vehicle
// position is a point on the real route. See docs/release/screenshots/README.md.
//
//   flutter build ios --simulator --debug -t tool/store_screenshots.dart
//   echo "1 zh" > "$(xcrun simctl get_app_container <udid> co.waybi.ios data)/Documents/waybi-shot.txt"
//   xcrun simctl launch <udid> co.waybi.ios
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:path_provider/path_provider.dart';
import 'package:waybi_mobile/data/camera_repository.dart';
import 'package:waybi_mobile/data/parking_repository.dart';
import 'package:waybi_mobile/data/speed_limit_repository.dart';
import 'package:waybi_mobile/data/transit_lane_repository.dart';
import 'package:waybi_mobile/data/unlock_store.dart';
import 'package:waybi_mobile/domain/geo_math.dart';
import 'package:waybi_mobile/domain/map_layer_settings.dart';
import 'package:waybi_mobile/domain/map_provider.dart';
import 'package:waybi_mobile/domain/route_option.dart';
import 'package:waybi_mobile/domain/route_preference.dart';
import 'package:waybi_mobile/domain/safety_camera.dart';
import 'package:waybi_mobile/domain/transit_lane.dart';
import 'package:waybi_mobile/drive/drive_engine.dart';
import 'package:waybi_mobile/drive/independent_navigation_camera.dart';
import 'package:waybi_mobile/drive/navigation_language.dart';
import 'package:waybi_mobile/drive/route_camera_matcher.dart';
import 'package:waybi_mobile/drive/route_display.dart';
import 'package:waybi_mobile/providers/independent_map_renderer.dart';
import 'package:waybi_mobile/providers/independent_routing_provider.dart';
import 'package:waybi_mobile/providers/independent_transit_routing_provider.dart';
import 'package:waybi_mobile/providers/provider_contracts.dart';
import 'package:waybi_mobile/theme/waybi_theme.dart';
import 'package:waybi_mobile/widgets/companion_search_prompt.dart';
import 'package:waybi_mobile/widgets/independent_navigation_overlay.dart';
import 'package:waybi_mobile/widgets/navigation_overlay.dart';
import 'package:waybi_mobile/widgets/plus_page.dart';
import 'package:waybi_mobile/widgets/route_preview_sheet.dart';

/// Public places only.
class _Place {
  const _Place(this.en, this.zh, this.location);
  final String en, zh;
  final GeoPoint location;
  String title(String language) => language == 'zh' ? zh : en;
}

const _skyTower = _Place('Sky Tower', '天空塔', GeoPoint(-36.84846, 174.76218));
const _thames = _Place('Thames', '泰晤士镇', GeoPoint(-37.13825, 175.54063));
const _takapuna = _Place(
  'Takapuna Beach',
  '塔卡普纳海滩',
  GeoPoint(-36.78710, 174.77370),
);
const _britomart = _Place(
  'Britomart',
  '布里托马特交通中心',
  GeoPoint(-36.84430, 174.76760),
);
const _ponsonby = _Place('Ponsonby', '庞森比', GeoPoint(-36.85676, 174.74621));
const _museum = _Place(
  'Auckland War Memorial Museum',
  '奥克兰战争纪念博物馆',
  GeoPoint(-36.86036, 174.77779),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The capture script writes "<scene> <language>" into the app's Documents.
  final documents = await getApplicationDocumentsDirectory();
  final request = File('${documents.path}/waybi-shot.txt');
  final parts = request.existsSync()
      ? request.readAsStringSync().trim().split(RegExp(r'\s+'))
      : const <String>[];
  final shot =
      int.tryParse(parts.isEmpty ? '' : parts.first) ??
      const int.fromEnvironment('WAYBI_SHOT', defaultValue: 1);
  final language = parts.length > 1
      ? parts[1]
      : const String.fromEnvironment('WAYBI_LANG', defaultValue: 'en');
  // Shot 5 shows the Chinese voice UI in both sets.
  runApp(StoreShotApp(shot: shot, language: shot == 5 ? 'zh' : language));
}

class StoreShotApp extends StatelessWidget {
  const StoreShotApp({super.key, required this.shot, required this.language});
  final int shot;
  final String language;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Waybi',
    theme: shot == 5
        ? WaybiTheme.darkFor(language)
        : WaybiTheme.lightFor(language),
    locale: Locale(language),
    supportedLocales: const [Locale('en'), Locale('zh')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: switch (shot) {
      1 => _NavigationShot(
        language: language,
        origin: _skyTower,
        destination: _thames,
        speedKph: 94,
        speedLimitKph: 100,
        position: _cameraAhead,
      ),
      2 => _NavigationShot(
        language: language,
        origin: _takapuna,
        destination: _britomart,
        speedKph: 41,
        speedLimitKph: 50,
        position: _busLaneAhead,
      ),
      3 => _JourneyBriefShot(language: language),
      4 => _CameraMapShot(language: language),
      5 => _NavigationShot(
        language: language,
        origin: _ponsonby,
        destination: _museum,
        speedKph: 36,
        speedLimitKph: 50,
        position: _laneTurnAhead,
      ),
      _ => PlusPage(
        unlock: WaybiUnlock(store: _ListedStore(), supportsStore: true),
        language: language,
      ),
    },
  );
}

/// Cumulative distances along a route polyline.
class _Track {
  _Track(this.points) {
    var total = 0.0;
    cumulative.add(0);
    for (var i = 1; i < points.length; i++) {
      total += distanceMeters(
        points[i - 1].latitude,
        points[i - 1].longitude,
        points[i].latitude,
        points[i].longitude,
      );
      cumulative.add(total);
    }
  }
  final List<GeoPoint> points;
  final cumulative = <double>[];
  double get length => cumulative.last;

  GeoPoint at(double along) {
    final target = along.clamp(0.0, length);
    for (var i = 1; i < points.length; i++) {
      if (cumulative[i] >= target) {
        final span = cumulative[i] - cumulative[i - 1];
        final f = span <= 0 ? 0.0 : (target - cumulative[i - 1]) / span;
        final a = points[i - 1], b = points[i];
        return GeoPoint(
          a.latitude + (b.latitude - a.latitude) * f,
          a.longitude + (b.longitude - a.longitude) * f,
        );
      }
    }
    return points.last;
  }

  double headingAt(double along) {
    final a = at(along), b = at(along + 40);
    return bearingDegrees(a.latitude, a.longitude, b.latitude, b.longitude);
  }
}

/// Where along the route the vehicle sits, and what the drive engine knows.
typedef _Position = double? Function(
  RouteOption route,
  _Track track,
  _ShotData data,
  DriveEngine engine,
);

class _ShotData {
  const _ShotData(this.cameras, this.lanes);
  final List<SafetyCamera> cameras;
  final List<TransitLane> lanes;

  static Future<_ShotData> load() async {
    final cameras = await CameraRepository().fetchSnapshot();
    final lanes = await TransitLaneRepository().loadLocal();
    return _ShotData(cameras.cameras, lanes.lanes);
  }
}

/// 300 m before the first average-speed (point-to-point) camera on the route.
double? _cameraAhead(
  RouteOption route,
  _Track track,
  _ShotData data,
  DriveEngine engine,
) {
  for (final match in const RouteCameraMatcher().match(route, data.cameras)) {
    if (CameraKindLabel.fromCamera(match.camera) != CameraKind.averageSpeed) {
      continue;
    }
    engine
      ..upcomingCamera = match.camera
      ..upcomingCameraDistanceMeters = 300;
    return match.alongMeters - 300;
  }
  return null;
}

/// 140 m before the Fanshawe Street bus lane into the city centre. It runs
/// at all hours, so the alert is one the app shows at any capture time.
double? _busLaneAhead(
  RouteOption route,
  _Track track,
  _ShotData data,
  DriveEngine engine,
) {
  final now = DateTime.now();
  for (final match in matchTransitLanes(route, data.lanes)) {
    if (match.lane.roadName != 'Fanshawe Street' ||
        match.startMeters < 1500 ||
        match.lane.schedule.activeAt(now) != true) {
      continue;
    }
    engine.upcomingTransitLane = TransitLaneNotice(
      match: match,
      distanceMeters: 140,
    );
    return match.startMeters - 140;
  }
  return null;
}

/// 160 m before the first turn that has lane guidance.
double? _laneTurnAhead(
  RouteOption route,
  _Track track,
  _ShotData data,
  DriveEngine engine,
) {
  for (final step in route.steps) {
    final along = _stepAlong(step, route);
    if (along == null || along < 900) continue;
    if (step.lanes.length < 2) continue;
    if (!step.maneuverModifier.contains('left') &&
        !step.maneuverModifier.contains('right')) {
      continue;
    }
    return along - 160;
  }
  return null;
}

double? _stepAlong(RouteStepInfo step, RouteOption route) =>
    step.alongRouteMeters ??
    const RouteCameraMatcher()
        .project(step.location, route.points)
        ?.alongMeters;

/// The viewport that shows [points] inside the part of the screen that
/// [padding] leaves visible (MapLibre's 512-point Web Mercator world).
MapViewportState _fitViewport(
  List<GeoPoint> points,
  Size screen,
  EdgeInsets padding, {
  double maxZoom = 15,
}) {
  double x(double lon) => (lon + 180) / 360;
  double y(double lat) {
    final s = math.sin(lat * math.pi / 180);
    return .5 - math.log((1 + s) / (1 - s)) / (4 * math.pi);
  }

  final xs = points.map((p) => x(p.longitude)).toList();
  final ys = points.map((p) => y(p.latitude)).toList();
  final west = xs.reduce(math.min), east = xs.reduce(math.max);
  final north = ys.reduce(math.min), south = ys.reduce(math.max);
  final width = screen.width - padding.horizontal;
  final height = screen.height - padding.vertical;
  final zoom = math
      .min(
        math.log(width / (512 * math.max(east - west, 1e-9))) / math.ln2,
        math.log(height / (512 * math.max(south - north, 1e-9))) / math.ln2,
      )
      .clamp(2.0, maxZoom);
  final world = 512 * math.pow(2, zoom);
  // Shift the camera centre so the bounds sit in the visible window.
  final centreX =
      (west + east) / 2 - (padding.left + width / 2 - screen.width / 2) / world;
  final centreY =
      (north + south) / 2 -
      (padding.top + height / 2 - screen.height / 2) / world;
  final n = math.pi - 2 * math.pi * centreY;
  final lat = 180 / math.pi * math.atan(.5 * (math.exp(n) - math.exp(-n)));
  return MapViewportState(
    center: GeoPoint(lat, centreX * 360 - 180),
    zoom: zoom.toDouble(),
  );
}

class _NavigationShot extends StatefulWidget {
  const _NavigationShot({
    required this.language,
    required this.origin,
    required this.destination,
    required this.speedKph,
    required this.speedLimitKph,
    required this.position,
  });
  final String language;
  final _Place origin, destination;
  final double speedKph;
  final int speedLimitKph;
  final _Position position;

  @override
  State<_NavigationShot> createState() => _NavigationShotState();
}

class _NavigationShotState extends State<_NavigationShot> {
  final engine = DriveEngine();
  final camera = IndependentNavigationCamera();
  _ShotData? data;
  RouteOption? route;
  _Track? track;
  double along = 0;
  RouteStepInfo? next, following;
  MapRenderer? renderer;
  double top = 180, bottom = 140;
  String? error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    engine.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final loaded = await _ShotData.load();
      final plan = await IndependentRoutingProvider(useWaybiProxy: true).route(
        origin: widget.origin.location,
        destination: widget.destination.location,
        language: widget.language,
        mode: WaybiTravelMode.drive,
      );
      final chosen = plan.forMode(WaybiTravelMode.drive).first;
      final line = _Track(chosen.points);
      final position = widget.position(chosen, line, loaded, engine);
      if (position == null) throw StateError('No scene position on route');
      // The posted limit at that point, from the NZTA speed limit register.
      final at = line.at(position);
      final limit =
          (await SpeedLimitRepository().fetch(
            latitude: at.latitude,
            longitude: at.longitude,
          )).speedLimitKph ??
          widget.speedLimitKph;
      engine
        ..speedKph = math.min(widget.speedKph, limit - 4.0)
        ..speedLimitKph = limit
        ..routeCameras = [
          for (final match in const RouteCameraMatcher().match(
            chosen,
            loaded.cameras,
          ))
            if (match.alongMeters >= position) match,
        ];
      final steps = [
        for (final step in chosen.steps)
          if ((_stepAlong(step, chosen) ?? -1) > position + 5) step,
      ];
      setState(() {
        data = loaded;
        route = chosen;
        track = line;
        along = position;
        next = steps.isEmpty ? null : steps.first;
        following = steps.length > 1 ? steps[1] : null;
      });
      _frame();
    } catch (e) {
      setState(() => error = '$e');
    }
  }

  double get _stepMeters {
    final step = next;
    if (step == null || route == null) return 0;
    return ((_stepAlong(step, route!) ?? along) - along).clamp(0, 1e7);
  }

  void _frame() {
    final map = renderer, line = track;
    if (map == null || line == null || !mounted) return;
    final height = MediaQuery.sizeOf(context).height;
    unawaited(
      map.moveTo(
        camera.update(
          location: line.at(along),
          heading: line.headingAt(along),
          speedKph: engine.speedKph,
          mode: WaybiTravelMode.drive,
          visibleHeight: height - top - bottom,
          distanceToStep: _stepMeters,
          nextStep: next,
          northUp: false,
          tilted: true,
          now: DateTime.now(),
        ),
      ),
    );
  }

  EdgeInsets _padding(BuildContext context) {
    final available = (MediaQuery.sizeOf(context).height - top - bottom).clamp(
      0.0,
      900.0,
    );
    return EdgeInsets.fromLTRB(16, top + available * .28, 16, bottom);
  }

  @override
  Widget build(BuildContext context) {
    final line = track, current = route, loaded = data;
    if (error != null) {
      return Scaffold(body: Center(child: Text(error!)));
    }
    if (line == null || current == null || loaded == null) {
      return const Scaffold(body: SizedBox.expand());
    }
    final language = widget.language;
    final remaining = (line.length - along).clamp(0.0, line.length);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndependentMapRenderer(
              initialViewport: MapViewportState(
                center: line.at(along),
                zoom: 16.5,
                bearing: line.headingAt(along),
                pitch: 48,
              ),
              layers: const MapLayerSettings(),
              locationMarker: LocationMarkerStyle.kiwi,
              locationEnabled: true,
              following: true,
              navigating: true,
              driving: true,
              location: line.at(along),
              heading: line.headingAt(along),
              contentPadding: _padding(context),
              moving: true,
              language: language,
              cameras: loaded.cameras,
              onCamera: (_) {},
              roadEvents: const [],
              onRoadEvent: (_) {},
              transitLanes: loaded.lanes,
              trafficSegments: const [],
              routePaths: navigationRoutePaths(current.id, line.points, along),
              selectedPlace: null,
              explorePlaces: const [],
              onExplorePlace: (_) {},
              onReady: (map) {
                renderer = map;
                _frame();
                Future<void>.delayed(const Duration(seconds: 3), _frame);
              },
              onViewportChanged: (_) {},
              onMapPlace: (_) {},
              onUserPan: () {},
              onBlankTap: () {},
            ),
          ),
          Positioned.fill(
            child: NavigationOverlay(
              engine: engine,
              language: language,
              onTopInsetChanged: (value) {
                if ((value - top).abs() < 1) return;
                setState(() => top = value);
                _frame();
              },
              onBottomInsetChanged: (value) {
                if ((value - bottom).abs() < 1) return;
                setState(() => bottom = value);
                _frame();
              },
              guidance: NavigationGuidance(
                instruction: routeStepInstruction(next, language),
                thenInstruction: following == null
                    ? null
                    : routeStepInstruction(following, language),
                maneuverIcon: independentManeuverIcon(next),
                stepMeters: _stepMeters,
                remainingMeters: remaining,
                remainingSeconds: line.length <= 0
                    ? null
                    : (current.durationSeconds * remaining / line.length)
                          .round(),
                lanes: _stepMeters <= 300
                    ? routeNavigationLanes(next)
                    : const [],
              ),
              destinationTitle: widget.destination.title(language),
              gpsAccuracy: 5,
              voiceEnabled: true,
              lanesEnabled: true,
              northUp: false,
              perspectiveTilted: true,
              onEnd: () {},
              onRecenter: () {},
              onOverview: () {},
              onCompassToggle: () {},
              onReport: () {},
              onSearchAlongRoute: () {},
              onDirections: () {},
              onShare: () {},
              onSettings: () {},
              onLayers: () {},
              onVoiceToggle: () {},
              onLanesToggle: () {},
            ),
          ),
        ],
      ),
    );
  }
}

/// Route preview with the Journey Brief: Sky Tower to Thames.
class _JourneyBriefShot extends StatefulWidget {
  const _JourneyBriefShot({required this.language});
  final String language;
  @override
  State<_JourneyBriefShot> createState() => _JourneyBriefShotState();
}

class _JourneyBriefShotState extends State<_JourneyBriefShot> {
  final sheetKey = GlobalKey();
  RoutePlan? plan;
  Map<String, RouteCameraSummary> cameras = const {};
  Map<String, RoutePreferenceSummary> preferences = const {};
  List<SafetyCamera> onRoute = const [];
  List<ParkingPlace> parking = const [];
  bool noTransit = false;
  MapRenderer? renderer;
  String? error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final data = await _ShotData.load();
      final drive = await IndependentRoutingProvider(useWaybiProxy: true)
          .route(
            origin: _skyTower.location,
            destination: _thames.location,
            language: widget.language,
            mode: WaybiTravelMode.drive,
          );
      // Resolve the on-demand transit tab and the parking lookup the same way
      // the app does, so the brief shows their real answers.
      var transit = const <RouteOption>[];
      try {
        transit = (await IndependentTransitRoutingProvider().route(
          origin: _skyTower.location,
          destination: _thames.location,
          language: widget.language,
        )).forMode(WaybiTravelMode.transit).take(3).toList();
      } on NoTransitRouteError {
        noTransit = true;
      }
      final nearby = await ParkingRepository().nearby(
        destination: _thames.location,
        allowGoogleFallback: false,
        language: widget.language,
      );
      final routes = RoutePlan(
        options: [...drive.options, ...transit],
        trafficAvailable: drive.trafficAvailable,
        provider: drive.provider,
        stopsApplied: drive.stopsApplied,
      );
      final summaries = <String, RouteCameraSummary>{};
      final scores = <String, RoutePreferenceSummary>{};
      for (final route in routes.forMode(WaybiTravelMode.drive)) {
        final matches = const RouteCameraMatcher().match(route, data.cameras);
        summaries[route.id] = RouteCameraSummary(
          count: matches.length,
          types: {
            for (final match in matches)
              CameraKindLabel.fromCamera(match.camera).label,
          }.toList(),
        );
        scores[route.id] = RoutePreferenceSummary(
          cameraCount: matches.length,
          congestionScore:
              (route.trafficDelaySeconds ?? 0) +
              route.traffic.trafficJam * 300 +
              route.traffic.slow * 90,
        );
      }
      setState(() {
        plan = routes;
        parking = nearby;
        cameras = summaries;
        preferences = scores;
        onRoute = [
          for (final match in const RouteCameraMatcher().match(
            routes.options.first,
            data.cameras,
          ))
            match.camera,
        ];
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    } catch (e) {
      setState(() => error = '$e');
    }
  }

  void _fit() {
    final map = renderer, routes = plan;
    if (map == null || routes == null || !mounted) return;
    final box = sheetKey.currentContext?.findRenderObject() as RenderBox?;
    final screen = MediaQuery.sizeOf(context);
    final sheet = (box?.size.height ?? screen.height * .55).clamp(
      0.0,
      screen.height - 300,
    );
    unawaited(
      map.moveTo(
        _fitViewport(
          routes.options.first.points,
          screen,
          EdgeInsets.fromLTRB(48, 110, 48, sheet + 36),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routes = plan;
    if (error != null) return Scaffold(body: Center(child: Text(error!)));
    if (routes == null) return const Scaffold(body: SizedBox.expand());
    final zh = widget.language == 'zh';
    final selected = routes.options.first;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndependentMapRenderer(
              initialViewport: const MapViewportState(
                center: GeoPoint(-37.3, 175.0),
                zoom: 8,
              ),
              layers: const MapLayerSettings(),
              locationMarker: LocationMarkerStyle.kiwi,
              locationEnabled: false,
              moving: false,
              language: widget.language,
              cameras: onRoute,
              onCamera: (_) {},
              roadEvents: const [],
              onRoadEvent: (_) {},
              trafficSegments: const [],
              routePaths: [
                for (final route in routes.forMode(WaybiTravelMode.drive))
                  MapRoutePath(
                    id: route.id,
                    points: route.points,
                    active: route.id == selected.id,
                  ),
              ],
              selectedPlace: null,
              explorePlaces: const [],
              onExplorePlace: (_) {},
              onReady: (map) {
                renderer = map;
                _fit();
                Future<void>.delayed(const Duration(seconds: 3), _fit);
              },
              onViewportChanged: (_) {},
              onMapPlace: (_) {},
              onUserPan: () {},
              onBlankTap: () {},
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: KeyedSubtree(
              key: sheetKey,
              child: RoutePreviewSheet(
                destinationTitle: _thames.title(widget.language),
                originTitle: _skyTower.title(widget.language),
                plan: routes,
                selectedMode: WaybiTravelMode.drive,
                selectedRouteId: selected.id,
                busy: false,
                stopCount: 0,
                cameraCount: cameras[selected.id]?.count ?? 0,
                routeCameraSummaries: cameras,
                routePreferenceSummaries: preferences,
                canRequestTransit: true,
                canRequestModes: true,
                transitUnavailable: noTransit,
                parkingPlaces: parking,
                customOrigin: true,
                isChinese: zh,
                onModeChanged: (_) {},
                onRouteSelected: (_) {},
                onStart: () {},
                onAddStop: () {},
                onSave: () {},
                isFavorite: false,
                onFavorite: () {},
                onReview: () {},
                onClose: () {},
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The home map over Auckland with the national NZTA camera layer.
class _CameraMapShot extends StatefulWidget {
  const _CameraMapShot({required this.language});
  final String language;
  @override
  State<_CameraMapShot> createState() => _CameraMapShotState();
}

class _CameraMapShotState extends State<_CameraMapShot> {
  /// The Auckland isthmus, from the North Shore to Manukau.
  static const _bounds = [GeoPoint(-37.03, 174.66), GeoPoint(-36.76, 174.90)];
  _ShotData? data;
  MapRenderer? renderer;

  @override
  void initState() {
    super.initState();
    unawaited(
      _ShotData.load().then((value) {
        if (mounted) setState(() => data = value);
      }),
    );
  }

  MapViewportState _viewport(BuildContext context) => _fitViewport(
    _bounds,
    MediaQuery.sizeOf(context),
    EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 120, 20, 60),
  );

  void _fit() {
    final map = renderer;
    if (map == null || !mounted) return;
    unawaited(map.moveTo(_viewport(context)));
  }

  @override
  Widget build(BuildContext context) {
    final loaded = data;
    if (loaded == null) return const Scaffold(body: SizedBox.expand());
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndependentMapRenderer(
              initialViewport: _viewport(context),
              layers: const MapLayerSettings(),
              locationMarker: LocationMarkerStyle.kiwi,
              locationEnabled: false,
              moving: false,
              language: widget.language,
              cameras: loaded.cameras,
              onCamera: (_) {},
              roadEvents: const [],
              onRoadEvent: (_) {},
              trafficSegments: const [],
              routePaths: const [],
              selectedPlace: null,
              explorePlaces: const [],
              onExplorePlace: (_) {},
              onReady: (map) {
                renderer = map;
                _fit();
                Future<void>.delayed(const Duration(seconds: 3), _fit);
              },
              onViewportChanged: (_) {},
              onMapPlace: (_) {},
              onUserPan: () {},
              onBlankTap: () {},
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 16,
            right: 16,
            child: CompanionSearchPrompt(
              marker: LocationMarkerStyle.kiwi,
              language: widget.language,
              currentLocation: _skyTower.location,
              loadSuggestions: (_) async => const [],
              onSuggestionSelected: (_) {},
              onSearch: (_) {},
            ),
          ),
        ],
      ),
    );
  }
}

/// The App Store as StoreKit lists the two Waybi Plus products. Nothing is
/// bought: the page only reads the price and whether the trial exists.
class _ListedStore extends AppStoreClient {
  @override
  Stream<List<PurchaseDetails>> get updates => const Stream.empty();
  @override
  Future<bool> available() async => true;
  @override
  Future<ProductDetailsResponse> products(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          ProductDetails(
            id: UnlockProducts.full,
            title: 'Waybi Plus',
            description: 'One-time unlock',
            price: unlockFallbackPrice,
            rawPrice: 19.99,
            currencyCode: 'NZD',
          ),
          ProductDetails(
            id: UnlockProducts.trial,
            title: '7-day Trial',
            description: 'Free trial',
            price: r'NZ$0.00',
            rawPrice: 0,
            currencyCode: 'NZD',
          ),
        ],
        notFoundIDs: const [],
      );
  @override
  Future<bool> buy(PurchaseParam param) async => false;
  @override
  Future<void> restore() async {}
  @override
  Future<void> complete(PurchaseDetails purchase) async {}
}
