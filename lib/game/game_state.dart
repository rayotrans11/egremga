import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import 'dart:async';
import 'dart:math';
import '../services/save_service.dart';
import 'airport_skins.dart';
import 'config.dart';

// Weather types affecting airport operations
enum AirportWeather { clear, foggy, stormy, tailwind }

class WeatherInfo {
  final AirportWeather weather;
  final String name;
  final String description;
  final double incomeMultiplier;
  final double speedMultiplier;

  const WeatherInfo({
    required this.weather,
    required this.name,
    required this.description,
    this.incomeMultiplier = 1.0,
    this.speedMultiplier = 1.0,
  });
}

// Particle for the Coin Blow explosion around finish line
class CoinBlowParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double opacity;
  double rotation;
  double rotationSpeed;
  final bool isStar;

  CoinBlowParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.opacity,
    required this.rotation,
    required this.rotationSpeed,
    this.isStar = false,
  });
}

// Coin Pop / Blow Animation when plane crosses the finish line
class CoinPopEffect {
  final String id;
  final double amount;
  double opacity;
  double offsetY;
  double scale;
  final List<CoinBlowParticle> particles;

  CoinPopEffect({
    required this.id,
    required this.amount,
    this.opacity = 1.0,
    this.offsetY = 0.0,
    this.scale = 0.5,
    List<CoinBlowParticle>? particles,
  }) : particles = particles ?? [];

  static CoinPopEffect createWithBlow({
    required String id,
    required double amount,
  }) {
    final rng = Random();
    final pList = <CoinBlowParticle>[];
    // Generate 12-16 radiating coin and star particles in an explosive burst
    final count = 12 + rng.nextInt(5);
    for (int i = 0; i < count; i++) {
      final angle = rng.nextDouble() * 2 * pi;
      final speed = 40.0 + rng.nextDouble() * 100.0; // px/s
      pList.add(CoinBlowParticle(
        x: (rng.nextDouble() - 0.5) * 8.0,
        y: (rng.nextDouble() - 0.5) * 8.0,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 20.0, // slight upward burst bias
        size: 9.0 + rng.nextDouble() * 8.0,
        opacity: 1.0,
        rotation: rng.nextDouble() * 2 * pi,
        rotationSpeed: (rng.nextDouble() - 0.5) * 8.0,
        isStar: rng.nextBool(),
      ));
    }
    return CoinPopEffect(
      id: id,
      amount: amount,
      particles: pList,
    );
  }
}

// Emergency Air Event
class FlightEmergency {
  final String title;
  final String message;
  final int planeLevel;
  final double rewardCoins;
  final double rewardDiamonds;
  final int durationSeconds;

  FlightEmergency({
    required this.title,
    required this.message,
    required this.planeLevel,
    required this.rewardCoins,
    required this.rewardDiamonds,
    this.durationSeconds = 20,
  });
}

// ---- Airline Club Models ----
class ClubMember {
  final String id;
  final String name;
  final String role; // 'President', 'Captain', 'First Officer', 'Member'
  final int level;
  final int weeklyContribution;
  final String avatarIcon;
  final bool isOnline;

  const ClubMember({
    required this.id,
    required this.name,
    required this.role,
    required this.level,
    required this.weeklyContribution,
    this.avatarIcon = '✈️',
    this.isOnline = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    'level': level,
    'contrib': weeklyContribution,
    'avatar': avatarIcon,
    'online': isOnline,
  };

  factory ClubMember.fromJson(Map<String, dynamic> json) => ClubMember(
    id: json['id'] ?? 'm1',
    name: json['name'] ?? 'Aviator',
    role: json['role'] ?? 'Member',
    level: json['level'] ?? 10,
    weeklyContribution: json['contrib'] ?? 150,
    avatarIcon: json['avatar'] ?? '✈️',
    isOnline: json['online'] ?? false,
  );
}

// ---- Flight Route System Models ----
class RouteDestination {
  final String id;
  final String name;
  final String country;
  final String flag;
  final String styleBadge; // 'Transatlantic', 'Supersonic Corridor', etc.
  final int minPlaneLevel;
  final int durationSeconds;
  final double coinMultiplier;
  final double diamondReward;
  final String sceneryUrl;
  final Color themeColor;

  const RouteDestination({
    required this.id,
    required this.name,
    required this.country,
    required this.flag,
    required this.styleBadge,
    required this.minPlaneLevel,
    required this.durationSeconds,
    required this.coinMultiplier,
    required this.diamondReward,
    required this.sceneryUrl,
    required this.themeColor,
  });
}

// Predefined International Route Styles & Hubs
final List<RouteDestination> kAvailableRoutes = [
  const RouteDestination(
    id: 'route_casablanca',
    name: 'Casablanca Express',
    country: 'Morocco',
    flag: '🇲🇦',
    styleBadge: 'Coastal Gateway',
    minPlaneLevel: 1,
    durationSeconds: 30, // 30s quick test/flight
    coinMultiplier: 35.0,
    diamondReward: 2.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1548013146-72479768bada?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFFE65100),
  ),
  const RouteDestination(
    id: 'route_paris',
    name: 'Paris Skyway',
    country: 'France',
    flag: '🇫🇷',
    styleBadge: 'Continental Jet',
    minPlaneLevel: 4,
    durationSeconds: 60,
    coinMultiplier: 90.0,
    diamondReward: 5.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1502602898657-3e91760cbb34?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFF1E88E5),
  ),
  const RouteDestination(
    id: 'route_dubai',
    name: 'Dubai Luxury Line',
    country: 'United Arab Emirates',
    flag: '🇦🇪',
    styleBadge: 'Golden Oasis Corridors',
    minPlaneLevel: 8,
    durationSeconds: 120,
    coinMultiplier: 250.0,
    diamondReward: 12.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFFFFB300),
  ),
  const RouteDestination(
    id: 'route_tokyo',
    name: 'Tokyo Neon Flyer',
    country: 'Japan',
    flag: '🇯🇵',
    styleBadge: 'Transpacific High-Speed',
    minPlaneLevel: 12,
    durationSeconds: 240,
    coinMultiplier: 650.0,
    diamondReward: 25.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFFE91E63),
  ),
  const RouteDestination(
    id: 'route_newyork',
    name: 'New York Skyline Express',
    country: 'United States',
    flag: '🇺🇸',
    styleBadge: 'Atlantic Supersonic',
    minPlaneLevel: 16,
    durationSeconds: 480,
    coinMultiplier: 1800.0,
    diamondReward: 50.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1496442226666-8d4d0e62e6e9?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFF00BCD4),
  ),
  const RouteDestination(
    id: 'route_sydney',
    name: 'Sydney Oceanic Shuttle',
    country: 'Australia',
    flag: '🇦🇺',
    styleBadge: 'Global Megaline',
    minPlaneLevel: 22,
    durationSeconds: 900,
    coinMultiplier: 5000.0,
    diamondReward: 120.0,
    sceneryUrl: 'https://images.unsplash.com/photo-1506973035872-a4ec16b8e8d9?auto=format&fit=crop&w=600&q=80',
    themeColor: Color(0xFF4CAF50),
  ),
];

// Active flight dispatch tracking
class ActiveFlight {
  final String destinationId;
  final int planeLevel;
  final DateTime departedAt;
  final int durationSeconds;
  final double rewardCoins;
  final double rewardDiamonds;
  bool isClaimed;

  ActiveFlight({
    required this.destinationId,
    required this.planeLevel,
    required this.departedAt,
    required this.durationSeconds,
    required this.rewardCoins,
    required this.rewardDiamonds,
    this.isClaimed = false,
  });

  int get secondsLeft {
    final elapsed = DateTime.now().difference(departedAt).inSeconds;
    final remaining = durationSeconds - elapsed;
    return remaining < 0 ? 0 : remaining;
  }

  bool get isCompleted => secondsLeft <= 0;

  double get progressRatio {
    final elapsed = DateTime.now().difference(departedAt).inMilliseconds / 1000.0;
    if (elapsed <= 0) return 0.0;
    if (elapsed >= durationSeconds) return 1.0;
    return elapsed / durationSeconds;
  }

  Map<String, dynamic> toJson() => {
    'destId': destinationId,
    'planeLvl': planeLevel,
    'departed': departedAt.millisecondsSinceEpoch,
    'duration': durationSeconds,
    'coins': rewardCoins,
    'dia': rewardDiamonds,
    'claimed': isClaimed,
  };

  factory ActiveFlight.fromJson(Map<String, dynamic> json) => ActiveFlight(
    destinationId: json['destId'] ?? 'route_casablanca',
    planeLevel: json['planeLvl'] ?? 1,
    departedAt: DateTime.fromMillisecondsSinceEpoch(json['departed'] ?? DateTime.now().millisecondsSinceEpoch),
    durationSeconds: json['duration'] ?? 60,
    rewardCoins: (json['coins'] as num?)?.toDouble() ?? 100.0,
    rewardDiamonds: (json['dia'] as num?)?.toDouble() ?? 5.0,
    isClaimed: json['claimed'] ?? false,
  );
}

// Represents an Apron Slot in the center 3x4 grid
class GridSlot {
  int level; // 0 = empty
  bool isGiftBox; // true if dropped gift box (surprise plane!)
  bool isRacing; // true when deployed to race on the track
  bool merging; // transient runtime flag: true while merge animation is playing
  DateTime? cooldownUntil; // Cooldown timer for aerobatic maneuvers

  GridSlot({
    this.level = 0,
    this.isGiftBox = false,
    this.isRacing = false,
    this.merging = false,
    this.cooldownUntil,
  });

  bool get isEmpty => level == 0 && !isGiftBox;
  bool get isLocked => isRacing || merging || isGiftBox;
  bool get hasManeuverCooldown => cooldownUntil != null && cooldownUntil!.isAfter(DateTime.now());
  int get maneuverCooldownSeconds => hasManeuverCooldown ? cooldownUntil!.difference(DateTime.now()).inSeconds : 0;

  Map<String, dynamic> toJson() => {
    'l': level,
    'g': isGiftBox,
    'r': isRacing,
    'c': cooldownUntil?.millisecondsSinceEpoch,
  };

  factory GridSlot.fromJson(Map<String, dynamic> json) => GridSlot(
    level: json['l'] ?? 0,
    isGiftBox: json['g'] ?? false,
    isRacing: json['r'] ?? false,
    cooldownUntil: json['c'] != null ? DateTime.fromMillisecondsSinceEpoch(json['c']) : null,
  );
}

/// Represents an event triggered when two planes are merged.
class MergeEvent {
  final int id;
  final int from;
  final int to;
  final int level;
  final int fromLevel;
  final bool isRecord;

  const MergeEvent({
    required this.id,
    required this.from,
    required this.to,
    required this.level,
    required this.fromLevel,
    required this.isRecord,
  });
}

enum ManeuverType {
  loopTheLoop,
  barrelRoll,
  figure8,
  skyHeart,
}

class ManeuverConfig {
  final ManeuverType type;
  final String title;
  final int minLevel;
  final int durationSeconds;
  final int rewardSeconds; // Plane income seconds base
  final int cooldownSeconds;
  final String description;
  final IconData icon;

  const ManeuverConfig({
    required this.type,
    required this.title,
    required this.minLevel,
    required this.durationSeconds,
    required this.rewardSeconds,
    required this.cooldownSeconds,
    required this.description,
    required this.icon,
  });
}

const List<ManeuverConfig> kManeuverConfigs = [
  ManeuverConfig(
    type: ManeuverType.loopTheLoop,
    title: 'Loop-the-Loop',
    minLevel: 5,
    durationSeconds: 6,
    rewardSeconds: 45,
    cooldownSeconds: 10,
    description: '360° vertical loop with sparkling skywriting trail',
    icon: Icons.all_inclusive_rounded,
  ),
  ManeuverConfig(
    type: ManeuverType.barrelRoll,
    title: 'Barrel Roll',
    minLevel: 8,
    durationSeconds: 7,
    rewardSeconds: 70,
    cooldownSeconds: 20,
    description: 'Dynamic helical roll flipping wings across the sunset sky',
    icon: Icons.sync_rounded,
  ),
  ManeuverConfig(
    type: ManeuverType.figure8,
    title: 'Figure 8',
    minLevel: 12,
    durationSeconds: 9,
    rewardSeconds: 110,
    cooldownSeconds: 30,
    description: 'Twin-loop infinity trajectory with +1 Golden Token bonus',
    icon: Icons.gesture_rounded,
  ),
  ManeuverConfig(
    type: ManeuverType.skyHeart,
    title: 'Sky Heart',
    minLevel: 16,
    durationSeconds: 11,
    rewardSeconds: 200,
    cooldownSeconds: 40,
    description: 'Romantic heart-shaped vapor trail with +1 Golden Token bonus',
    icon: Icons.favorite_rounded,
  ),
];

// Represents a plane flying on the outer racetrack oval
class TrackPlane {
  final String id;
  final int level;
  final int slotIndex; // index of the grid slot this plane originates from
  double progress; // 0.0 to 1.0 along the oval path
  final double speed; // progress per second
  int turboTaps; // Active manual turbo taps
  ManeuverConfig? activeManeuver; // In-flight aerobatic maneuver on the track
  double maneuverProgress = 0.0; // 0.0 to 1.0 through the maneuver duration

  TrackPlane({
    required this.id,
    required this.level,
    this.slotIndex = -1,
    this.progress = 0.0,
    this.speed = 0.12,
    this.turboTaps = 0,
    this.activeManeuver,
    this.maneuverProgress = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'l': level,
    'si': slotIndex,
    'p': progress,
    's': speed,
  };

  factory TrackPlane.fromJson(Map<String, dynamic> json) => TrackPlane(
    id: json['id'] ?? UniqueKey().toString(),
    level: json['l'] ?? 1,
    slotIndex: json['si'] ?? -1,
    progress: (json['p'] ?? 0.0).toDouble(),
    speed: (json['s'] ?? 0.12).toDouble(),
  );
}

class GameState extends ChangeNotifier {
  final SaveService _saveService;

  GameState(this._saveService);

  // ---- Currency & Resources ----
  double goldCoins = 1000.0;
  double greenCash = 0.0;
  double diamonds = 0.0;
  int goldenTokens = 0;
  int playerLevel = 1;
  String playerName = 'Guest_SER_2103';

  // ---- Progression ----
  int highestDiscoveredLevel = 1;
  int totalMergesCount = 0; // Total lifetime merges to unlock airport skins
  bool hasSeenOnboarding = false;
  bool hasCompletedTutorial = false;
  int mergeCounter = 0; // "Merge Plane 0/30" quest target
  int mergeGoal = 30;
  int tierPurchases = 0;
  bool hasUsedFreeAutoMerge = false;
  bool hasUsedFreeAccelerate = false;

  // ---- Active Airport Skin ----
  String activeSkinId = 'outer_space';

  AirportSkin get currentSkin {
    return kAirportSkins.firstWhere(
      (s) => s.id == activeSkinId,
      orElse: () => kAirportSkins.first,
    );
  }

  bool isSkinUnlocked(AirportSkin skin) {
    return totalMergesCount >= skin.requiredMerges;
  }

  bool selectSkin(String skinId) {
    final skin = kAirportSkins.firstWhere((s) => s.id == skinId, orElse: () => kAirportSkins.first);
    if (isSkinUnlocked(skin)) {
      activeSkinId = skin.id;
      notifyListeners();
      save();
      return true;
    }
    return false;
  }

  // ---- Airport Weather System (Creative Feature 1) ----
  AirportWeather currentWeather = AirportWeather.clear;
  double _weatherTimer = 0;

  WeatherInfo get weatherInfo {
    switch (currentWeather) {
      case AirportWeather.tailwind:
        return const WeatherInfo(
          weather: AirportWeather.tailwind,
          name: 'Tailwind Jetstream',
          description: '+50% Flight Speed & Fast Lap Bonuses!',
          speedMultiplier: 1.5,
          incomeMultiplier: 1.25,
        );
      case AirportWeather.stormy:
        return const WeatherInfo(
          weather: AirportWeather.stormy,
          name: 'Thunderstorm',
          description: 'High Altitude Turbulence (+80% Coin Yields)',
          speedMultiplier: 0.9,
          incomeMultiplier: 1.8,
        );
      case AirportWeather.foggy:
        return const WeatherInfo(
          weather: AirportWeather.foggy,
          name: 'Radar Fog',
          description: 'Precision Ground Merges earn 2x Diamonds',
          speedMultiplier: 1.0,
          incomeMultiplier: 1.1,
        );
      case AirportWeather.clear:
      default:
        return const WeatherInfo(
          weather: AirportWeather.clear,
          name: 'Clear Blue Skies',
          description: 'Optimal cruising altitude conditions',
          speedMultiplier: 1.0,
          incomeMultiplier: 1.0,
        );
    }
  }

  // ---- Air Traffic Controller Emergencies (Creative Feature 2) ----
  FlightEmergency? activeEmergency;
  double _emergencyCountdown = 0;
  double _emergencyTriggerAcc = 0;

  // Merge animations event & counter
  MergeEvent? lastMerge;
  int _mergeEventId = 0;

  // Callback notified when a plane is merged or newly added/bought
  VoidCallback? onMergeOrPlaneAdded;

  // Active aerobatic maneuver on the main racetrack
  String? activeManeuverPlaneId;
  ManeuverConfig? currentTrackManeuver;
  final Set<int> maneuverHitGates = {};
  String? lastGateFeedback; // "PERFECT!" or "GOOD!"
  DateTime? lastGateFeedbackTime;

  // Plane drag tracking across slots and UI
  bool isDraggingPlane = false;
  int? draggedSlotIndex;

  void setDraggingPlane(bool dragging, [int? slotIndex]) {
    if (isDraggingPlane != dragging || draggedSlotIndex != slotIndex) {
      isDraggingPlane = dragging;
      draggedSlotIndex = slotIndex;
      notifyListeners();
    }
  }

  // Floating coin popups at finish line for realistic physical collection feel
  List<CoinPopEffect> coinPops = [];
  int slotCount = kDefaultSlots;
  List<GridSlot> slots = [];
  List<TrackPlane> trackPlanes = [];

  // ---- Boost Timers ----
  DateTime? accelerateUntil;
  DateTime? autoMergeUntil;

  // ---- Timers & Ticking ----
  Timer? _loopTimer;
  DateTime _lastTick = DateTime.now();
  double _giftBoxAcc = 0;
  double _autoMergeAcc = 0;
  double _saveAcc = 0;

  // Offline earnings calculation
  double offlineEarnings = 0;
  DateTime lastActiveTime = DateTime.now();
  bool isReady = false;

  // New Plane celebration modal callback trigger
  int? newlyUnlockedLevel;

  // ---- Airline Club State ----
  bool hasJoinedClub = true;
  String clubName = 'Apex Aero Alliance';
  String clubTag = 'APEX';
  int clubLevel = 5;
  int clubTrophies = 1420;
  int playerClubContribution = 320;
  DateTime? lastClubClaimTime;
  List<ClubMember> clubMembers = [
    const ClubMember(id: 'c1', name: 'Capt. Maverick', role: 'President', level: 48, weeklyContribution: 1250, avatarIcon: '👑', isOnline: true),
    const ClubMember(id: 'c2', name: 'SkyCommander_99', role: 'Captain', level: 36, weeklyContribution: 840, avatarIcon: '🦅', isOnline: true),
    const ClubMember(id: 'c3', name: 'AcePilot_Alex', role: 'First Officer', level: 25, weeklyContribution: 560, avatarIcon: '✈️', isOnline: false),
    const ClubMember(id: 'c4', name: 'JetStreamer', role: 'Member', level: 19, weeklyContribution: 380, avatarIcon: '⚡', isOnline: true),
    const ClubMember(id: 'c5', name: 'You (Ace)', role: 'First Officer', level: 12, weeklyContribution: 320, avatarIcon: '🎖️', isOnline: true),
    const ClubMember(id: 'c6', name: 'VortexFlier', role: 'Member', level: 14, weeklyContribution: 210, avatarIcon: '🌪️', isOnline: false),
  ];

  // ---- Active Flight Routes System ----
  List<ActiveFlight> activeFlights = [];

  void addMiniGameReward({required double coins, required double diamondsReward}) {
    goldCoins += coins;
    diamonds += diamondsReward;
    notifyListeners();
    save();
  }

  // Initialize
  Future<void> init() async {
    slots = List.generate(kDefaultSlots, (_) => GridSlot());

    final data = await _saveService.loadGame();
    if (data != null) {
      _loadFromJson(data);
    } else {
      slots[0] = GridSlot(level: 1);
      slots[1] = GridSlot(level: 1);
      slots[2] = GridSlot(level: 1);
      slots[3] = GridSlot(isGiftBox: true, level: 1);

      // No planes on the racetrack at start until user drags a plane to the race
    }

    _computeOfflineIncome();

    _lastTick = DateTime.now();
    _loopTimer = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
    isReady = true;
    notifyListeners();
  }

  void recalculateOfflineIncome() {
    _computeOfflineIncome();
    if (offlineEarnings > 0) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    super.dispose();
  }

  // --- Derived Getters ---
  bool get isAccelerating => accelerateUntil != null && accelerateUntil!.isAfter(DateTime.now());
  bool get isAutoMerging => autoMergeUntil != null && autoMergeUntil!.isAfter(DateTime.now());

  int get accelerateSecondsLeft =>
      isAccelerating ? accelerateUntil!.difference(DateTime.now()).inSeconds : 0;

  int get autoMergeSecondsLeft =>
      isAutoMerging ? autoMergeUntil!.difference(DateTime.now()).inSeconds : 0;

  double get speedMultiplier =>
      (isAccelerating ? 2.0 : 1.0) * weatherInfo.speedMultiplier;

  double get coinsPerSecond {
    double total = 0;
    for (final tp in trackPlanes) {
      // Each plane takes ~ 1 / tp.speed seconds per lap (~9 seconds)
      final lapSeconds = 1.0 / (tp.speed * speedMultiplier);
      final lapReward = getPlaneIncomePerSecond(tp.level) * weatherInfo.incomeMultiplier;
      total += (lapReward / lapSeconds);
    }
    return total;
  }

  int get currentBuyPlaneLevel {
    return max(1, highestDiscoveredLevel - 4);
  }

  double get buyPlaneCost {
    final lvl = currentBuyPlaneLevel;
    return (25 * pow(2.18, lvl - 1) * pow(1.05, tierPurchases)).toDouble();
  }

  bool get canBuyPlane => goldCoins >= buyPlaneCost && slots.any((s) => s.isEmpty);

  int get emptySlotCount => slots.where((s) => s.isEmpty).length;

  // ---- Game Loop ----
  void _tick() {
    final now = DateTime.now();
    var dt = now.difference(_lastTick).inMilliseconds / 1000.0;
    _lastTick = now;
    if (dt <= 0) return;
    if (dt > 1.0) dt = 1.0;

    // Advance weather cycle every 60 seconds
    _weatherTimer += dt;
    if (_weatherTimer >= 60.0) {
      _weatherTimer = 0;
      _cycleWeather();
    }

    // Emergency timer handling
    if (activeEmergency != null) {
      // If all planes landed, dismiss the active emergency
      if (trackPlanes.isEmpty) {
        activeEmergency = null;
      } else {
        _emergencyCountdown -= dt;
        if (_emergencyCountdown <= 0) {
          activeEmergency = null;
        }
      }
    } else {
      // Only trigger emergency landing events when planes are actively racing on the track
      if (trackPlanes.isNotEmpty) {
        _emergencyTriggerAcc += dt;
        if (_emergencyTriggerAcc >= 75.0) {
          _emergencyTriggerAcc = 0;
          _triggerRandomEmergency();
        }
      } else {
        _emergencyTriggerAcc = 0;
      }
    }

    // Animate active coin blow & pop particles
    for (int i = coinPops.length - 1; i >= 0; i--) {
      final pop = coinPops[i];
      pop.offsetY -= (36.0 * dt);
      pop.opacity -= (1.0 * dt);
      if (pop.scale < 1.15) {
        pop.scale += (3.5 * dt);
      }
      for (final p in pop.particles) {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 80.0 * dt; // gravity
        p.vx *= 0.95; // air drag
        p.rotation += p.rotationSpeed * dt;
        p.opacity = (p.opacity - 0.95 * dt).clamp(0.0, 1.0);
      }
      if (pop.opacity <= 0) {
        coinPops.removeAt(i);
      }
    }

    // Advance racetrack planes
    final baseSpeedFactor = speedMultiplier;
    for (final tp in trackPlanes) {
      final prevP = tp.progress;
      // If plane was tapped for turbo boost, give speed surge
      final tapBoost = tp.turboTaps > 0 ? 2.5 : 1.0;
      tp.progress = (tp.progress + (tp.speed * baseSpeedFactor * tapBoost * dt)) % 1.0;

      // Advance active track aerobatics
      if (tp.activeManeuver != null) {
        final dur = tp.activeManeuver!.durationSeconds;
        tp.maneuverProgress += (dt / dur);
        if (tp.maneuverProgress >= 1.0) {
          _finishTrackManeuver(tp);
        }
      }

      // Plane touches FINISH line on the right side of the racetrack oval (at progress = 0.58)
      // Only trigger once when advancing through 0.58 from the upper straightaway (0.40 - 0.58)
      final crossedFinish = (prevP < 0.58 && prevP >= 0.40 && tp.progress >= 0.58);
      if (crossedFinish) {
        final lapReward = getPlaneIncomePerSecond(tp.level) * weatherInfo.incomeMultiplier;
        goldCoins += lapReward;
        tp.turboTaps = 0;
        SoundService().playCoinSound();

        // Trigger dramatic coin blow explosion & badge around finish line
        coinPops.add(CoinPopEffect.createWithBlow(
          id: '${DateTime.now().millisecondsSinceEpoch}_${tp.id}',
          amount: lapReward,
        ));
      }
    }

    // Auto merge check
    if (isAutoMerging) {
      _autoMergeAcc += dt;
      if (_autoMergeAcc >= 1.2) {
        _autoMergeAcc = 0;
        _performAutoMerge();
      }
    }

    // Mystery gift box drop with 2-max limit and rescue support
    final giftCount = slots.where((s) => s.isGiftBox).length;
    if (giftCount >= 2) {
      _giftBoxAcc = 0;
    } else {
      _giftBoxAcc += dt;
      // When coins to add planes are exhausted, drop gifts much faster so the user is never stuck
      final isCoinsExhausted = goldCoins < buyPlaneCost;
      final isEarlyPlayer = highestDiscoveredLevel <= 3 || playerLevel <= 2;
      final targetInterval = (isCoinsExhausted && isEarlyPlayer)
          ? 5.0
          : (isCoinsExhausted ? 8.0 : 30.0);

      if (_giftBoxAcc >= targetInterval) {
        _giftBoxAcc = 0;
        _dropMysteryGiftBox();
      }
    }

    // Periodic Autosave (every 10 seconds)
    _saveAcc += dt;
    if (_saveAcc >= 10.0) {
      _saveAcc = 0;
      save();
    }

    notifyListeners();
  }

  void _cycleWeather() {
    final weathers = AirportWeather.values;
    final next = weathers[(currentWeather.index + 1) % weathers.length];
    currentWeather = next;
    notifyListeners();
  }

  void _triggerRandomEmergency() {
    final lvl = max(2, highestDiscoveredLevel - 2);
    final reward = getPlaneIncomePerSecond(lvl) * 60;
    activeEmergency = FlightEmergency(
      title: 'MAYDAY: Priority Landing Required!',
      message: 'Flight Alpha-${lvl * 10} low on fuel! Clear apron runway & tap to guide!',
      planeLevel: lvl,
      rewardCoins: reward,
      rewardDiamonds: 15.0,
    );
    _emergencyCountdown = 20.0;
    notifyListeners();
  }

  bool resolveEmergency() {
    if (activeEmergency == null) return false;

    // Check if there is an empty parking apron slot to land the plane
    final emptyIndex = slots.indexWhere((s) => s.isEmpty);
    if (emptyIndex == -1) {
      // Parking apron is full!
      return false;
    }

    // Land the emergency plane directly into the empty parking slot
    final landedLevel = activeEmergency!.planeLevel;
    slots[emptyIndex] = GridSlot(level: landedLevel);

    goldCoins += activeEmergency!.rewardCoins;
    diamonds += activeEmergency!.rewardDiamonds;
    activeEmergency = null;
    notifyListeners();
    return true;
  }

  void tapTurboBoostPlane(String planeId) {
    for (final tp in trackPlanes) {
      if (tp.id == planeId) {
        tp.turboTaps = 1;
        // Instant micro bonus
        final instantBonus = getPlaneIncomePerSecond(tp.level) * 2.0;
        goldCoins += instantBonus;
        notifyListeners();
        return;
      }
    }
  }

  // ---- Actions: Buy Plane ----
  bool buyPlane() {
    if (!canBuyPlane) return false;

    final targetIdx = slots.indexWhere((s) => s.isEmpty);
    if (targetIdx == -1) return false;

    goldCoins -= buyPlaneCost;
    slots[targetIdx] = GridSlot(level: currentBuyPlaneLevel);
    tierPurchases++;

    // If coins are now insufficient to buy another plane, fast-track the rescue gift box timer
    if (goldCoins < buyPlaneCost && _giftBoxAcc < 25.0) {
      _giftBoxAcc = 25.0;
    }

    onMergeOrPlaneAdded?.call();

    notifyListeners();
    return true;
  }

  void openGiftBox(int index) {
    if (index >= 0 && index < slots.length && slots[index].isGiftBox) {
      final giftLevel = max(1, currentBuyPlaneLevel);
      slots[index] = GridSlot(level: giftLevel);
      onMergeOrPlaneAdded?.call();
      notifyListeners();
    }
  }

  void _dropMysteryGiftBox() {
    // Strictly enforce maximum 2 gift boxes on the board
    if (slots.where((s) => s.isGiftBox).length >= 2) return;

    final emptyIndices = <int>[];
    for (int i = 0; i < slots.length; i++) {
      if (slots[i].isEmpty) emptyIndices.add(i);
    }
    if (emptyIndices.isNotEmpty) {
      final chosen = emptyIndices[Random().nextInt(emptyIndices.length)];
      slots[chosen] = GridSlot(isGiftBox: true);
      notifyListeners();
    }
  }

  bool moveOrMerge(int from, int to) {
    if (from == to) return false;
    if (from < 0 || from >= slots.length || to < 0 || to >= slots.length) return false;
    final a = slots[from];
    final b = slots[to];

    // Do NOT allow moving or merging if either slot is empty or an unopened gift box!
    if (a.isEmpty || a.isGiftBox || b.isGiftBox || a.merging || b.merging) return false;

    if (b.isEmpty) {
      slots[to] = GridSlot(level: a.level, isRacing: a.isRacing, cooldownUntil: a.cooldownUntil);
      slots[from] = GridSlot();
      // Update any track plane index referencing from to to
      for (final tp in trackPlanes) {
        if (tp.slotIndex == from) {
          trackPlanes[trackPlanes.indexOf(tp)] = TrackPlane(
            id: tp.id,
            level: tp.level,
            slotIndex: to,
            progress: tp.progress,
            speed: tp.speed,
            turboTaps: tp.turboTaps,
          );
          break;
        }
      }
    } else if (a.level == b.level && a.level < kMaxLevel) {
      _startMerge(from, to);
    } else {
      final temp = a.level;
      final tempRacing = a.isRacing;
      final tempCooldown = a.cooldownUntil;
      slots[from] = GridSlot(level: b.level, isRacing: b.isRacing, cooldownUntil: b.cooldownUntil);
      slots[to] = GridSlot(level: temp, isRacing: tempRacing, cooldownUntil: tempCooldown);

      // Swap track planes slotIndex
      for (int i = 0; i < trackPlanes.length; i++) {
        if (trackPlanes[i].slotIndex == from) {
          trackPlanes[i] = TrackPlane(
            id: trackPlanes[i].id,
            level: trackPlanes[i].level,
            slotIndex: to,
            progress: trackPlanes[i].progress,
            speed: trackPlanes[i].speed,
            turboTaps: trackPlanes[i].turboTaps,
          );
        } else if (trackPlanes[i].slotIndex == to) {
          trackPlanes[i] = TrackPlane(
            id: trackPlanes[i].id,
            level: trackPlanes[i].level,
            slotIndex: from,
            progress: trackPlanes[i].progress,
            speed: trackPlanes[i].speed,
            turboTaps: trackPlanes[i].turboTaps,
          );
        }
      }
    }

    notifyListeners();
    return true;
  }

  void _startMerge(int from, int to) {
    if (from < 0 || from >= slots.length || to < 0 || to >= slots.length) return;
    slots[from].merging = true;
    slots[to].merging = true;
    notifyListeners();

    Timer(kMergeDelay, () => _finishMerge(from, to));
  }

  void _finishMerge(int from, int to) {
    if (from < 0 || from >= slots.length || to < 0 || to >= slots.length) return;
    final a = slots[from];
    final b = slots[to];
    // Safety check in case slots changed during delay
    if (a.isEmpty || b.isEmpty || a.level != b.level) {
      slots[from].merging = false;
      slots[to].merging = false;
      notifyListeners();
      return;
    }

    final fromLevel = a.level;
    final wasRacing = a.isRacing || b.isRacing;
    final newLvl = a.level + 1;
    final bool isRecord = newLvl > highestDiscoveredLevel;

    DateTime? inheritedCooldown;
    if (a.hasManeuverCooldown || b.hasManeuverCooldown) {
      final ca = a.cooldownUntil;
      final cb = b.cooldownUntil;
      if (ca == null) {
        inheritedCooldown = cb;
      } else if (cb == null) {
        inheritedCooldown = ca;
      } else {
        inheritedCooldown = ca.isAfter(cb) ? ca : cb;
      }
    }
    slots[to] = GridSlot(level: newLvl, isRacing: wasRacing, cooldownUntil: inheritedCooldown);
    slots[from] = GridSlot();

    // Clear old from track plane, upgrade to track plane
    trackPlanes.removeWhere((tp) => tp.slotIndex == from);
    if (wasRacing) {
      final existingIdx = trackPlanes.indexWhere((tp) => tp.slotIndex == to);
      if (existingIdx != -1) {
        final old = trackPlanes[existingIdx];
        trackPlanes[existingIdx] = TrackPlane(
          id: old.id,
          level: newLvl,
          slotIndex: to,
          progress: old.progress,
          speed: old.speed,
          turboTaps: old.turboTaps,
        );
      } else {
        trackPlanes.add(TrackPlane(
          id: 'tp__',
          level: newLvl,
          slotIndex: to,
          progress: 0.08,
          speed: 0.11,
        ));
      }
    }

    lastMerge = MergeEvent(
      id: ++_mergeEventId,
      from: from,
      to: to,
      level: newLvl,
      fromLevel: fromLevel,
      isRecord: isRecord,
    );

    _onMergeSuccess(newLvl);
    onMergeOrPlaneAdded?.call();
    notifyListeners();
  }

  void _onMergeSuccess(int newLevel) {
    totalMergesCount++;
    mergeCounter++;
    SoundService().playMergeSound();

    // Base diamonds reward on every merge (+0.15, or +0.30 in foggy weather)
    final diamondGain = currentWeather == AirportWeather.foggy ? 0.30 : 0.15;
    diamonds = ((diamonds * 100).round() + (diamondGain * 100).round()) / 100.0;

    if (mergeCounter >= mergeGoal) {
      mergeCounter = 0;
      diamonds += 10.0;
    }

    // Major merge (only when unlocking/getting a new higher tier plane)
    if (newLevel > highestDiscoveredLevel) {
      highestDiscoveredLevel = newLevel;
      tierPurchases = 0;
      diamonds += 5.0;
      // Plane coin only adds up with getting a new plane (major merge)
      greenCash = ((greenCash * 100).round() + 6) / 100.0;
      newlyUnlockedLevel = newLevel;
    }

    _syncTrackPlanes();
  }

  void dismissNewPlaneModal() {
    newlyUnlockedLevel = null;
    notifyListeners();
  }

  void completeOnboarding() {
    hasSeenOnboarding = true;
    notifyListeners();
    save();
  }

  void completeTutorial() {
    hasCompletedTutorial = true;
    notifyListeners();
    save();
  }

  bool launchPlaneToRace(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= slots.length) return false;
    final s = slots[slotIndex];
    if (s.isEmpty || s.isGiftBox || s.isRacing) return false;

    s.isRacing = true;
    final newId = 'tp_${DateTime.now().millisecondsSinceEpoch}_$slotIndex';
    // Start at 0.08 (left side: START line)
    trackPlanes.add(TrackPlane(
      id: newId,
      level: s.level,
      slotIndex: slotIndex,
      progress: 0.08,
      speed: 0.11,
    ));

    notifyListeners();
    return true;
  }

  bool recallPlaneFromRace(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= slots.length) return false;
    final s = slots[slotIndex];
    if (!s.isRacing) return false;

    s.isRacing = false;
    trackPlanes.removeWhere((tp) => tp.slotIndex == slotIndex);
    notifyListeners();
    return true;
  }

  int recallAllPlanesFromRace() {
    final count = trackPlanes.length;
    if (count == 0) return 0;
    for (final s in slots) {
      if (s.isRacing) {
        s.isRacing = false;
      }
    }
    trackPlanes.clear();
    notifyListeners();
    return count;
  }

  void _syncTrackPlanes() {
    // Clean up any track plane whose slot was merged or cleared
    trackPlanes.removeWhere((tp) {
      if (tp.slotIndex >= 0 && tp.slotIndex < slots.length) {
        final s = slots[tp.slotIndex];
        return s.isEmpty || s.isGiftBox || !s.isRacing;
      }
      return false;
    });
  }

  bool launchManeuverOnTrack(int planeLevel, ManeuverConfig maneuver, {int slotIndex = -1}) {
    // Find track plane matching the level (or deploy one if not on track)
    int tpIdx = trackPlanes.indexWhere((tp) => tp.level == planeLevel && tp.activeManeuver == null);
    if (tpIdx == -1) {
      if (slotIndex >= 0 && slotIndex < slots.length && !slots[slotIndex].isRacing) {
        launchPlaneToRace(slotIndex);
        tpIdx = trackPlanes.indexWhere((tp) => tp.slotIndex == slotIndex);
      } else {
        final availableSlot = slots.indexWhere((s) => s.level == planeLevel && !s.isGiftBox && !s.isRacing);
        if (availableSlot != -1) {
          launchPlaneToRace(availableSlot);
          tpIdx = trackPlanes.indexWhere((tp) => tp.slotIndex == availableSlot);
        } else if (trackPlanes.isNotEmpty) {
          tpIdx = 0;
        }
      }
    }

    if (tpIdx == -1) return false;

    final tp = trackPlanes[tpIdx];
    tp.activeManeuver = maneuver;
    tp.maneuverProgress = 0.0;
    activeManeuverPlaneId = tp.id;
    currentTrackManeuver = maneuver;
    maneuverHitGates.clear();
    lastGateFeedback = null;

    // Apply cooldown to slot if known
    if (tp.slotIndex >= 0 && tp.slotIndex < slots.length) {
      slots[tp.slotIndex].cooldownUntil = DateTime.now().add(Duration(seconds: maneuver.cooldownSeconds));
    }

    notifyListeners();
    save();
    return true;
  }

  bool tapTrackManeuverGate() {
    if (activeManeuverPlaneId == null || currentTrackManeuver == null) return false;
    final tp = trackPlanes.firstWhere(
      (p) => p.id == activeManeuverPlaneId,
      orElse: () => TrackPlane(id: '', level: 1),
    );
    if (tp.id.isEmpty || tp.activeManeuver == null) return false;

    final mp = tp.maneuverProgress;
    final gatePositions = [0.20, 0.42, 0.65, 0.88];
    for (int i = 0; i < gatePositions.length; i++) {
      if (maneuverHitGates.contains(i)) continue;
      final gp = gatePositions[i];
      final diff = (mp - gp).abs();
      if (diff <= 0.075) {
        maneuverHitGates.add(i);
        final isPerfect = diff <= 0.035;
        lastGateFeedback = isPerfect ? 'PERFECT!' : 'GOOD!';
        lastGateFeedbackTime = DateTime.now();
        SoundService().playCoinSound();
        if (isPerfect) {
          SoundService().hapticHeavy();
        } else {
          SoundService().hapticLight();
        }
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  void _finishTrackManeuver(TrackPlane tp) {
    if (tp.activeManeuver == null) return;
    final m = tp.activeManeuver!;
    final baseReward = getPlaneIncomePerSecond(tp.level) * m.rewardSeconds;
    final bonusMultiplier = 1.0 + (maneuverHitGates.length * 0.20);
    final totalReward = baseReward * bonusMultiplier;
    final bool getsToken = (maneuverHitGates.length == 4) &&
        (m.type == ManeuverType.figure8 || m.type == ManeuverType.skyHeart);

    completeManeuverReward(coins: totalReward, getsGoldenToken: getsToken);

    // Trigger Finish Line celebration pop
    coinPops.add(CoinPopEffect.createWithBlow(
      id: 'maneuver_${DateTime.now().millisecondsSinceEpoch}',
      amount: totalReward,
    ));
    SoundService().playLevelUpSound();

    tp.activeManeuver = null;
    tp.maneuverProgress = 0.0;
    activeManeuverPlaneId = null;
    currentTrackManeuver = null;
    notifyListeners();
  }

  void startManeuver(int slotIndex, ManeuverConfig maneuver) {
    if (slotIndex < 0 || slotIndex >= slots.length) return;
    final slot = slots[slotIndex];
    if (slot.isEmpty || slot.isGiftBox) return;
    slot.cooldownUntil = DateTime.now().add(Duration(seconds: maneuver.cooldownSeconds));
    notifyListeners();
    save();
  }

  void completeManeuverReward({
    required double coins,
    required bool getsGoldenToken,
  }) {
    goldCoins += coins;
    if (getsGoldenToken) {
      goldenTokens++;
    }
    notifyListeners();
    save();
  }

  /// Emergency Landing: lands all active route flights immediately for 30% of their total rewards.
  int emergencyLandAllFlights({double ratio = 0.30}) {
    if (activeFlights.isEmpty) return 0;
    final count = activeFlights.length;
    double totalCoins = 0.0;
    double totalDia = 0.0;
    for (final f in activeFlights) {
      totalCoins += f.rewardCoins * ratio;
      totalDia += f.rewardDiamonds * ratio;
      // Return plane to empty parking slot if available
      final emptySlotIdx = slots.indexWhere((s) => s.isEmpty);
      if (emptySlotIdx != -1) {
        slots[emptySlotIdx] = GridSlot(level: f.planeLevel);
      }
    }
    goldCoins += totalCoins;
    diamonds += totalDia;
    activeFlights.clear();
    notifyListeners();
    save();
    return count;
  }

  double recyclePlane(int slotIndex) {
    if (slotIndex >= 0 && slotIndex < slots.length) {
      final s = slots[slotIndex];
      if (!s.isEmpty && !s.isGiftBox) {
        final refund = getPlaneIncomePerSecond(s.level) * 15.0;
        goldCoins += refund;
        slots[slotIndex] = GridSlot();
        _syncTrackPlanes();
        // Trigger burst animation
        coinPops.add(CoinPopEffect.createWithBlow(
          id: 'dump_',
          amount: refund,
        ));
        SoundService().playCoinSound();
        notifyListeners();
        return refund;
      }
    }
    return 0.0;
  }

  /// Dumps / recycles the lowest level plane currently on the apron
  bool dumpLowestPlane() {
    int lowestLevel = 999999;
    int targetIndex = -1;

    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.isEmpty && !s.isGiftBox) {
        if (s.level < lowestLevel) {
          lowestLevel = s.level;
          targetIndex = i;
        }
      }
    }

    if (targetIndex != -1) {
      recyclePlane(targetIndex);
      return true;
    }
    return false;
  }

  /// Clears lowest tier duplicate or unmergable planes when apron is crowded
  int dumpAllLowestTierPlanes() {
    int lowestLevel = 999999;
    for (final s in slots) {
      if (!s.isEmpty && !s.isGiftBox && s.level < lowestLevel) {
        lowestLevel = s.level;
      }
    }

    if (lowestLevel == 999999) return 0;

    int dumpedCount = 0;
    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.isEmpty && !s.isGiftBox && s.level == lowestLevel) {
        recyclePlane(i);
        dumpedCount++;
      }
    }
    return dumpedCount;
  }

  void _performAutoMerge() {
    final map = <int, int>{};
    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (s.isEmpty || s.isGiftBox || s.merging || s.level >= kMaxLevel) continue;
      if (map.containsKey(s.level)) {
        final firstIdx = map[s.level]!;
        if (!slots[firstIdx].merging) {
          moveOrMerge(firstIdx, i);
          return;
        }
      } else {
        map[s.level] = i;
      }
    }
  }

  void activateAccelerate({int seconds = 120}) {
    accelerateUntil = DateTime.now().add(Duration(seconds: seconds));
    notifyListeners();
  }

  void stopAccelerate() {
    accelerateUntil = null;
    notifyListeners();
  }

  void toggleAccelerate({int seconds = 120}) {
    if (isAccelerating) {
      stopAccelerate();
    } else {
      activateAccelerate(seconds: seconds);
    }
  }

  void activateAutoMerge({int seconds = 120}) {
    final base = isAutoMerging ? autoMergeUntil! : DateTime.now();
    autoMergeUntil = base.add(Duration(seconds: seconds));
    notifyListeners();
  }

  void stopAutoMerge() {
    autoMergeUntil = null;
    notifyListeners();
  }

  void toggleAutoMerge({int seconds = 120}) {
    if (isAutoMerging) {
      stopAutoMerge();
    } else {
      activateAutoMerge(seconds: seconds);
    }
  }

  // ---- Airline Club Methods ----
  bool get canClaimClubReward {
    if (lastClubClaimTime == null) return true;
    return DateTime.now().difference(lastClubClaimTime!).inHours >= 12;
  }

  int get clubHoursUntilNextClaim {
    if (lastClubClaimTime == null) return 0;
    final diff = 12 - DateTime.now().difference(lastClubClaimTime!).inHours;
    return diff < 0 ? 0 : diff;
  }

  void claimClubDailyChest() {
    if (!canClaimClubReward) return;
    lastClubClaimTime = DateTime.now();
    playerClubContribution += 50;
    clubTrophies += 25;
    // Reward: coins & diamonds scaled with club level
    final bonusCoins = getPlaneIncomePerSecond(highestDiscoveredLevel) * 120.0 * clubLevel;
    final bonusDiamonds = 15.0 * clubLevel;
    goldCoins += bonusCoins;
    diamonds += bonusDiamonds;
    notifyListeners();
  }

  void joinOrCreateClub({required String name, required String tag}) {
    clubName = name;
    clubTag = tag;
    hasJoinedClub = true;
    clubLevel = 1;
    clubTrophies = 50;
    playerClubContribution = 100;
    clubMembers = [
      ClubMember(id: 'self', name: playerName, role: 'President', level: playerLevel, weeklyContribution: 100, avatarIcon: '👑', isOnline: true),
    ];
    notifyListeners();
  }

  void contributeToClub(int diamondsSpent) {
    if (diamonds < diamondsSpent) return;
    diamonds -= diamondsSpent;
    final contribEarned = diamondsSpent * 10;
    playerClubContribution += contribEarned;
    clubTrophies += diamondsSpent * 5;
    if (clubTrophies >= clubLevel * 500) {
      clubLevel++;
    }
    notifyListeners();
  }

  // ---- Flight Route System Methods ----
  ActiveFlight? getActiveFlight(String destinationId) {
    try {
      return activeFlights.firstWhere((f) => f.destinationId == destinationId);
    } catch (_) {
      return null;
    }
  }

  bool canDispatchRoute(RouteDestination destination) {
    // Cannot dispatch if already flying this route
    if (activeFlights.any((f) => f.destinationId == destination.id)) {
      return false;
    }
    // Need an apron slot with an eligible plane level >= destination.minPlaneLevel that is not racing
    return slots.any((s) => !s.isEmpty && !s.isGiftBox && !s.isRacing && s.level >= destination.minPlaneLevel);
  }

  // Returns list of slot indices that are eligible for this destination
  List<int> getEligibleSlotsForRoute(RouteDestination destination) {
    final list = <int>[];
    for (int i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (!s.isEmpty && !s.isGiftBox && !s.isRacing && s.level >= destination.minPlaneLevel) {
        list.add(i);
      }
    }
    return list;
  }

  bool dispatchFlight({required RouteDestination destination, required int slotIndex}) {
    if (slotIndex < 0 || slotIndex >= slots.length) return false;
    final slot = slots[slotIndex];
    if (slot.isEmpty || slot.isGiftBox || slot.isRacing || slot.level < destination.minPlaneLevel) {
      return false;
    }

    if (activeFlights.any((f) => f.destinationId == destination.id)) {
      return false;
    }

    final planeLvl = slot.level;
    // Consume or occupy the plane for the flight: remove from apron slot
    slots[slotIndex] = GridSlot();

    final rewardCoins = getPlaneIncomePerSecond(planeLvl) * destination.coinMultiplier;
    final rewardDia = destination.diamondReward + (planeLvl * 0.5);

    activeFlights.add(ActiveFlight(
      destinationId: destination.id,
      planeLevel: planeLvl,
      departedAt: DateTime.now(),
      durationSeconds: destination.durationSeconds,
      rewardCoins: rewardCoins,
      rewardDiamonds: rewardDia,
    ));

    notifyListeners();
    save();
    return true;
  }

  bool claimFlightReward(String destinationId) {
    final idx = activeFlights.indexWhere((f) => f.destinationId == destinationId);
    if (idx == -1) return false;
    final flight = activeFlights[idx];
    if (!flight.isCompleted) return false;

    // Grant rewards
    goldCoins += flight.rewardCoins;
    diamonds += flight.rewardDiamonds;

    // Return the plane to an empty parking slot if available, or if apron is full, give diamond compensation
    final emptySlotIdx = slots.indexWhere((s) => s.isEmpty);
    if (emptySlotIdx != -1) {
      slots[emptySlotIdx] = GridSlot(level: flight.planeLevel);
    } else {
      // Bonus diamonds compensation for returning plane
      diamonds += 25.0;
    }

    activeFlights.removeAt(idx);
    playerClubContribution += 20; // Flight yields club activity!
    clubTrophies += 10;

    notifyListeners();
    save();
    return true;
  }

  void _computeOfflineIncome() {
    final now = DateTime.now();
    final elapsedSec = now.difference(lastActiveTime).inSeconds;
    if (elapsedSec > 30) {
      final cappedSec = min(elapsedSec, 8 * 3600);
      offlineEarnings = coinsPerSecond * cappedSec * 0.6;
    }
  }

  void claimOfflineEarnings({double multiplier = 1.0}) {
    goldCoins += (offlineEarnings * multiplier);
    offlineEarnings = 0;
    notifyListeners();
  }

  Future<void> save() async {
    lastActiveTime = DateTime.now();
    await _saveService.saveGame(_toJson());
  }

  Map<String, dynamic> _toJson() => {
    'coins': goldCoins,
    'cash': greenCash,
    'diamonds': diamonds,
    'tokens': goldenTokens,
    'level': playerLevel,
    'name': playerName,
    'highestLevel': highestDiscoveredLevel,
    'totalMerges': totalMergesCount,
    'hasSeenOnboarding': hasSeenOnboarding,
    'hasCompletedTutorial': hasCompletedTutorial,
    'activeSkin': activeSkinId,
    'mergeCounter': mergeCounter,
    'tierPurchases': tierPurchases,
    'freeAuto': hasUsedFreeAutoMerge,
    'freeAccel': hasUsedFreeAccelerate,
    'slots': slots.map((s) => s.toJson()).toList(),
    'track': trackPlanes.map((t) => t.toJson()).toList(),
    'accelerateUntil': accelerateUntil?.millisecondsSinceEpoch,
    'autoUntil': autoMergeUntil?.millisecondsSinceEpoch,
    'lastActive': lastActiveTime.millisecondsSinceEpoch,
    'clubName': clubName,
    'clubTag': clubTag,
    'clubLevel': clubLevel,
    'clubTrophies': clubTrophies,
    'clubContrib': playerClubContribution,
    'lastClubClaim': lastClubClaimTime?.millisecondsSinceEpoch,
    'activeFlights': activeFlights.map((f) => f.toJson()).toList(),
  };

  void _loadFromJson(Map<String, dynamic> json) {
    goldCoins = (json['coins'] as num?)?.toDouble() ?? goldCoins;
    greenCash = (json['cash'] as num?)?.toDouble() ?? greenCash;
    diamonds = (json['diamonds'] as num?)?.toDouble() ?? diamonds;
    goldenTokens = json['tokens'] ?? goldenTokens;
    playerLevel = json['level'] ?? playerLevel;
    playerName = json['name'] ?? playerName;
    highestDiscoveredLevel = json['highestLevel'] ?? highestDiscoveredLevel;
    totalMergesCount = json['totalMerges'] ?? 0;
    hasUsedFreeAutoMerge = json['freeAuto'] ?? false;
    hasUsedFreeAccelerate = json['freeAccel'] ?? false;
    hasSeenOnboarding = json['hasSeenOnboarding'] ?? false;
    hasCompletedTutorial = json['hasCompletedTutorial'] ?? false;
    activeSkinId = json['activeSkin'] ?? 'outer_space';
    mergeCounter = json['mergeCounter'] ?? mergeCounter;
    tierPurchases = json['tierPurchases'] ?? tierPurchases;
    clubName = json['clubName'] ?? clubName;
    clubTag = json['clubTag'] ?? clubTag;
    clubLevel = json['clubLevel'] ?? clubLevel;
    clubTrophies = json['clubTrophies'] ?? clubTrophies;
    playerClubContribution = json['clubContrib'] ?? playerClubContribution;

    if (json['lastClubClaim'] != null) {
      lastClubClaimTime = DateTime.fromMillisecondsSinceEpoch(json['lastClubClaim']);
    }

    if (json['activeFlights'] != null) {
      activeFlights = (json['activeFlights'] as List)
          .map((e) => ActiveFlight.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    if (json['slots'] != null) {
      slots = (json['slots'] as List)
          .map((e) => GridSlot.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    if (json['track'] != null) {
      trackPlanes = (json['track'] as List)
          .map((e) => TrackPlane.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    if (json['accelerateUntil'] != null) {
      accelerateUntil = DateTime.fromMillisecondsSinceEpoch(json['accelerateUntil']);
    }

    if (json['autoUntil'] != null) {
      autoMergeUntil = DateTime.fromMillisecondsSinceEpoch(json['autoUntil']);
    }

    if (json['lastActive'] != null) {
      lastActiveTime = DateTime.fromMillisecondsSinceEpoch(json['lastActive']);
    }
  }
}
