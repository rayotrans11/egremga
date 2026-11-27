import 'dart:math';

// Game economics & constants
const int kMaxLevel = 60;
const int kDefaultSlots = 12; // 3 columns x 4 rows
const int kMaxSlots = 18;
const Duration kMergeDelay = Duration(milliseconds: 450);

// Names and models for 60 aircraft types
final List<String> kPlaneNames = [
  'Biplane Scout',       // 1
  'Stunt Monoplane',     // 2
  'Rescue Helicopter',   // 3
  'Cargo Gyrocopter',    // 4
  'Army Chopper',        // 5
  'Sea Plane',           // 6
  'Twin-Prop Transport', // 7
  'Executive Heli',      // 8
  'Night Raider',        // 9
  'Interceptor Jet',     // 10
  'Stealth Fighter',     // 11
  'V-Tail Striker',      // 12
  'Green Viper Heli',    // 13
  'Cyber Shuttle',       // 14
  'Sky Cruiser',         // 15
  'Concorde Supersonic', // 16
  'Galaxy Carrier',      // 17
  'Aurora Bomber',       // 18
  'Apex Osprey',         // 19
  'Falcon Speeder',      // 20
  'Quantum Glider',      // 21
  'Vortex Drone',        // 22
  'Hyperion Cruiser',    // 23
  'Solar Voyager',       // 24
  'Chrono Lifter',       // 25
  'Nebula Phantom',      // 26
  'Plasma Bomber',       // 27
  'Cosmo Dart',          // 28
  'Titan Dreadnought',   // 29
  'Star Interceptor',    // 30
  'Valkyrie Jet',        // 31
  'Twin Falcon',         // 32
  'Quad Drone Carrier',  // 33
  'Aero Express',        // 34
  'Golden Thunderbird',  // 35
  'Airliner Jetliner',   // 36
  'Super Jumbo Jet',     // 37
  'Heavy Stratotanker',  // 38
  'Phoenix Interceptor', // 39
  'Orbit Raider',        // 40
  'Storm Bringer',       // 41
  'Blackbird SR',        // 42
  'Omega Shuttle',       // 43
  'Aero Clipper',        // 44
  'Dragonfly VTOL',      // 45
  'Sky Fortress',        // 46
  'Exo Starlight',       // 47
  'Eclipse Fighter',     // 48
  'Nova Falcon',         // 49
  'Zenith Bomber',       // 50
  'Celestial Wing',      // 51
  'Hyper Jetliner',      // 52
  'Solar Flare',         // 53
  'Infinity Cruiser',    // 54
  'Matrix Raider',       // 55
  'Titanium Hawk',       // 56
  'Archangel Supersonic',// 57
  'Stellar Titan',       // 58
  'Chronos Empress',     // 59
  'Aero God X-01',       // 60
];

String getPlaneName(int level) {
  if (level < 1) return 'Empty';
  if (level <= kPlaneNames.length) return kPlaneNames[level - 1];
  return 'Super Jet Mk $level';
}

// Income calculation: exponential scale matching Air Merge
double getPlaneIncomePerSecond(int level) {
  if (level <= 0) return 0;
  return pow(2.18, level - 1).toDouble();
}

// Format number into idle tycoon notation: 14.26k, 352.05k, 47.02ab, 1.01t etc.
String formatNumber(double value) {
  if (value.isNaN || value.isInfinite) return '0';
  if (value < 0) return '0';
  if (value < 1000) {
    return value < 10 ? value.toStringAsFixed(1) : value.toStringAsFixed(0);
  }

  // Standard notation units
  final List<String> units = [
    'k', 'M', 'B', 'T', 'aa', 'ab', 'ac', 'ad', 'ae', 'af', 'ag', 'ah', 'ai', 'aj', 'ak', 'al', 'am', 'an', 'ao', 'ap', 'aq', 'ar', 'as', 'at', 'au', 'av', 'aw', 'ax', 'ay', 'az'
  ];

  double v = value;
  int unitIndex = -1;

  while (v >= 1000.0 && unitIndex < units.length - 1) {
    v /= 1000.0;
    unitIndex++;
  }

  if (unitIndex == -1) {
    return value.toStringAsFixed(0);
  }

  String numStr = v.toStringAsFixed(2);
  return '$numStr${units[unitIndex]}';
}
