import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/airport_skins.dart';
import '../game/config.dart';
import '../game/game_state.dart';
import 'plane_artwork.dart';

// Modal for newly discovered aircraft (matching Image 2)
class NewPlaneDialog extends StatelessWidget {
  final int level;
  final VoidCallback onClaim;

  const NewPlaneDialog({
    super.key,
    required this.level,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Dark glow background container
          Container(
            margin: const EdgeInsets.only(top: 40),
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
            decoration: BoxDecoration(
              color: const Color(0xFF131B29),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.amber.shade600, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'You get new plane',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 20),
                // Plane artwork
                SizedBox(
                  width: 90,
                  height: 90,
                  child: PlaneArtwork(level: level, size: 90),
                ),
                const SizedBox(height: 18),
                // Level & Title
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    text: 'LV.$level ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(
                        text: getPlaneName(level),
                        style: TextStyle(
                          color: Colors.greenAccent.shade400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Cash bonus reward badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2D42),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flight_rounded, color: Colors.greenAccent, size: 24),
                      SizedBox(width: 8),
                      Text(
                        '+0.06  +5 💎',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Blue "Claim now" button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      onClaim();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Colors.lightBlueAccent, width: 2),
                      ),
                      elevation: 8,
                      shadowColor: Colors.blueAccent.withValues(alpha: 0.6),
                    ),
                    child: const Text(
                      'Claim now',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Top Golden Trophy Ribbon Header
          Positioned(
            top: 0,
            child: _buildRibbonHeader(),
          ),
        ],
      ),
    );
  }

  Widget _buildRibbonHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Golden Jets on top
        const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 48),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE53935), Color(0xFFD32F2F)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.5),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Text(
            'Congratulations',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    );
  }
}

// Collection Book (60 Planes) Modal
void showCollectionSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF131B29),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _CollectionSheet(),
  );
}

class _CollectionSheet extends StatelessWidget {
  const _CollectionSheet();

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollController) {
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFF263248))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.menu_book_rounded, color: Colors.greenAccent, size: 28),
                      SizedBox(width: 10),
                      Text(
                        'Fleet Collection',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.shade700,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${gs.highestDiscoveredLevel} / 60',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.8,
                ),
                itemCount: 60,
                itemBuilder: (context, i) {
                  final lvl = i + 1;
                  final isUnlocked = lvl <= gs.highestDiscoveredLevel;

                  return Container(
                    decoration: BoxDecoration(
                      color: isUnlocked ? const Color(0xFF1E2838) : const Color(0xFF101724),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isUnlocked ? Colors.cyanAccent.withValues(alpha: 0.5) : Colors.white12,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isUnlocked) ...[
                          SizedBox(
                            width: 50,
                            height: 50,
                            child: PlaneArtwork(level: lvl, size: 50),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Lv.$lvl',
                            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            getPlaneName(lvl),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 10),
                          ),
                        ] else ...[
                          const Icon(Icons.lock_rounded, color: Colors.white24, size: 36),
                          const SizedBox(height: 6),
                          Text(
                            'Lv.$lvl',
                            style: const TextStyle(color: Colors.white38, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// Airport Skins Modal with 20 Unlocked Themes & Real-time Selection
void showAirportSkinsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF131B29),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _AirportSkinsSheet(),
  );
}

class _AirportSkinsSheet extends StatelessWidget {
  const _AirportSkinsSheet();

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollController) {
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFF263248))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.storefront_rounded, color: Colors.amber, size: 28),
                      SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Airport Skins & Worlds',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Unlock new background worlds by merging planes',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade900,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${gs.totalMergesCount} Merges',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: kAirportSkins.length,
                itemBuilder: (context, index) {
                  final skin = kAirportSkins[index];
                  final isUnlocked = gs.isSkinUnlocked(skin);
                  final isSelected = gs.activeSkinId == skin.id;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? Colors.greenAccent
                            : (isUnlocked ? Colors.white24 : Colors.white10),
                        width: isSelected ? 2.5 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? Colors.greenAccent.withValues(alpha: 0.25)
                              : Colors.black38,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Stack(
                        children: [
                          // Background gradient / Image
                          Container(
                            height: 110,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: skin.gradientColors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: skin.imageUrl != null
                                ? Opacity(
                                    opacity: 0.25,
                                    child: Image.network(
                                      skin.imageUrl!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                                    ),
                                  )
                                : null,
                          ),
                          // Content & details overlay
                          Container(
                            height: 110,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.8),
                                  Colors.black.withValues(alpha: 0.4),
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Theme preview badge circle
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: skin.lineGlowColor, width: 2),
                                    gradient: LinearGradient(
                                      colors: skin.gradientColors,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: skin.lineGlowColor.withValues(alpha: 0.5),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    isUnlocked ? Icons.landscape_rounded : Icons.lock_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                // Title, World Type & Description
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            skin.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.white12,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              skin.worldType,
                                              style: TextStyle(
                                                color: skin.lineGlowColor,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        skin.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                                      ),
                                      const SizedBox(height: 4),
                                      if (!isUnlocked)
                                        Text(
                                          'Unlock: ${skin.requiredMerges} Merges (${skin.requiredMerges - gs.totalMergesCount} left)',
                                          style: const TextStyle(
                                            color: Colors.orangeAccent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                // Action button
                                if (isSelected)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade700,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.greenAccent, width: 1.5),
                                    ),
                                    child: const Text(
                                      'ACTIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  )
                                else if (isUnlocked)
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blueAccent.shade700,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    ),
                                    onPressed: () {
                                      gs.selectSkin(skin.id);
                                    },
                                    child: const Text('EQUIP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white10,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.lock, size: 12, color: Colors.white38),
                                        SizedBox(width: 4),
                                        Text('LOCKED', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// Side Action Modals (Skin, Legendary, Invite)
void showActionDialog(BuildContext context, {required String title, required String description, required IconData icon, required Color color}) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1A233A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ],
      ),
      content: Text(description, style: const TextStyle(color: Colors.white70, fontSize: 15)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('OK', style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

// -------------------------------------------------------------
// ---- AIRLINE CLUB FULL FEATURE BOTTOM SHEET ----
// -------------------------------------------------------------
void showAirlineClubSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _AirlineClubModal(),
  );
}

class _AirlineClubModal extends StatefulWidget {
  const _AirlineClubModal();

  @override
  State<_AirlineClubModal> createState() => _AirlineClubModalState();
}

class _AirlineClubModalState extends State<_AirlineClubModal> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, _) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Color(0xFF111726),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Colors.redAccent, width: 2.5),
            ),
          ),
          child: Column(
            children: [
              // Header Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Title Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.redAccent, width: 1.5),
                      ),
                      child: const Icon(Icons.home_work_rounded, color: Colors.redAccent, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                gs.clubName,
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade700,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '[${gs.clubTag}]',
                                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Alliance Level ${gs.clubLevel} • ${gs.clubTrophies} Trophies',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Club Overview / Perks Card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF2C1B3D),
                      const Color(0xFF1E2640),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.bolt_rounded, color: Colors.amber, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                'Club Boost: +${gs.clubLevel * 5}% Race Income',
                                style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your Contribution: ${gs.playerClubContribution} XP this week',
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gs.canClaimClubReward ? Colors.green.shade600 : Colors.white12,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: gs.canClaimClubReward
                          ? () {
                              gs.claimClubDailyChest();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('🎉 Claimed Club Alliance Chest!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          : null,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.card_giftcard_rounded, size: 18),
                          Text(
                            gs.canClaimClubReward ? 'CLAIM' : '${gs.clubHoursUntilNextClaim}h left',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Tab Bar (Members Roster & Alliance Upgrades)
              TabBar(
                controller: _tabController,
                indicatorColor: Colors.redAccent,
                labelColor: Colors.redAccent,
                unselectedLabelColor: Colors.white60,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                tabs: const [
                  Tab(icon: Icon(Icons.people_alt_rounded), text: 'Members'),
                  Tab(icon: Icon(Icons.rocket_launch_rounded), text: 'Alliance Perks'),
                ],
              ),

              // Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Member Roster
                    ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: gs.clubMembers.length,
                      itemBuilder: (context, i) {
                        final m = gs.clubMembers[i];
                        final isLeader = m.role == 'President';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B243B),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isLeader ? Colors.amber.withValues(alpha: 0.6) : Colors.white10,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(m.avatarIcon, style: const TextStyle(fontSize: 24)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          m.name,
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        const SizedBox(width: 6),
                                        if (m.isOnline)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.greenAccent,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${m.role} • LV.${m.level}',
                                      style: TextStyle(
                                        color: isLeader ? Colors.amber : Colors.white54,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '+${m.weeklyContribution}',
                                    style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const Text('Points', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    // Alliance Perks / Donate
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildPerkTile(
                          icon: Icons.speed_rounded,
                          color: Colors.blueAccent,
                          title: 'Supersonic Track Airflow',
                          description: '+10% Speed bonus for all alliance racing aircraft.',
                          active: true,
                        ),
                        const SizedBox(height: 12),
                        _buildPerkTile(
                          icon: Icons.savings_rounded,
                          color: Colors.amber,
                          title: 'Global Fuel Subsidy',
                          description: '15% discount on direct tier plane purchases.',
                          active: gs.clubLevel >= 3,
                        ),
                        const SizedBox(height: 12),
                        _buildPerkTile(
                          icon: Icons.card_giftcard_rounded,
                          color: Colors.pinkAccent,
                          title: 'High Altitude Cargo Drops',
                          description: 'Mystery air drop boxes arrive 25% faster on the runway.',
                          active: gs.clubLevel >= 5,
                        ),
                        const SizedBox(height: 20),
                        // Donation Box to level up club
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B243B),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.diamond_rounded, color: Colors.cyanAccent, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Alliance Contribution',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Donate diamonds to advance your club level and unlock alliance-wide perks.',
                                style: TextStyle(color: Colors.white60, fontSize: 12),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.cyan.shade700,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                      ),
                                      icon: const Icon(Icons.diamond, size: 16),
                                      label: const Text('Donate 10 💎', style: TextStyle(fontWeight: FontWeight.bold)),
                                      onPressed: gs.diamonds >= 10
                                          ? () {
                                              gs.contributeToClub(10);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Donated 10 💎 to Alliance!'), backgroundColor: Colors.cyan),
                                              );
                                            }
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple.shade700,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                      ),
                                      icon: const Icon(Icons.diamond, size: 16),
                                      label: const Text('Donate 50 💎', style: TextStyle(fontWeight: FontWeight.bold)),
                                      onPressed: gs.diamonds >= 50
                                          ? () {
                                              gs.contributeToClub(50);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Donated 50 💎 to Alliance!'), backgroundColor: Colors.purple),
                                              );
                                            }
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPerkTile({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required bool active,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B243B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? color.withValues(alpha: 0.6) : Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: active ? Colors.green.shade900 : Colors.white10,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              active ? 'ACTIVE' : 'LOCKED',
              style: TextStyle(
                color: active ? Colors.greenAccent : Colors.white38,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// ---- AIR ROUTES LIST & DISPATCH MODAL ----
// -------------------------------------------------------------
void showRoutesSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _AirRoutesModal(),
  );
}

class _AirRoutesModal extends StatefulWidget {
  const _AirRoutesModal();

  @override
  State<_AirRoutesModal> createState() => _AirRoutesModalState();
}

class _AirRoutesModalState extends State<_AirRoutesModal> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    // Update active flight countdowns every second
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, _) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: const BoxDecoration(
            color: Color(0xFF0F1523),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Colors.blueAccent, width: 2.5),
            ),
          ),
          child: Column(
            children: [
              // Header Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Title Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.blueAccent, width: 1.5),
                      ),
                      child: const Icon(Icons.public_rounded, color: Colors.blueAccent, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Global Flight Routes',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Dispatch aircraft on international flight routes for rewards',
                            style: TextStyle(color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              const Divider(color: Colors.white12, height: 1),

              // Routes List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: kAvailableRoutes.length,
                  itemBuilder: (context, index) {
                    final route = kAvailableRoutes[index];
                    final activeFlight = gs.getActiveFlight(route.id);
                    final eligibleSlots = gs.getEligibleSlotsForRoute(route);
                    final isUnlocked = gs.highestDiscoveredLevel >= route.minPlaneLevel;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161F33),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: activeFlight != null
                              ? Colors.greenAccent
                              : (isUnlocked ? route.themeColor.withValues(alpha: 0.5) : Colors.white10),
                          width: activeFlight != null ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Scenery Banner & Style Badge
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                                child: SizedBox(
                                  height: 90,
                                  width: double.infinity,
                                  child: Image.network(
                                    route.sceneryUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: route.themeColor.withValues(alpha: 0.4),
                                      child: const Icon(Icons.flight_takeoff, color: Colors.white54, size: 36),
                                    ),
                                  ),
                                ),
                              ),
                              // Gradient Overlay
                              Container(
                                height: 90,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      const Color(0xFF161F33).withValues(alpha: 0.95),
                                    ],
                                  ),
                                ),
                              ),
                              // Style Badge Top Left
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black87,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: route.themeColor, width: 1.2),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(route.flag, style: const TextStyle(fontSize: 14)),
                                      const SizedBox(width: 6),
                                      Text(
                                        route.styleBadge.toUpperCase(),
                                        style: TextStyle(
                                          color: route.themeColor,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 10,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Required Level Badge Top Right
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isUnlocked ? Colors.blue.shade900 : Colors.black87,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: isUnlocked ? Colors.blueAccent : Colors.white24),
                                  ),
                                  child: Text(
                                    'Req: LV.${route.minPlaneLevel}+',
                                    style: TextStyle(
                                      color: isUnlocked ? Colors.white : Colors.white54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Route Details Body
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      route.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Icon(Icons.timer_outlined, color: Colors.cyanAccent, size: 14),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${route.durationSeconds}s',
                                          style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${route.coinMultiplier.toInt()}x Base Coins',
                                      style: const TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(width: 14),
                                    const Icon(Icons.diamond_rounded, color: Colors.cyanAccent, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      '+${route.diamondReward.toInt()} Diamonds',
                                      style: const TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Active Flight Status vs Dispatch Action
                                if (activeFlight != null) ...[
                                  // Progress Bar
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            activeFlight.isCompleted
                                                ? 'Flight Landed & Ready!'
                                                : 'In Flight (LV.${activeFlight.planeLevel} ${getPlaneName(activeFlight.planeLevel)})',
                                            style: TextStyle(
                                              color: activeFlight.isCompleted ? Colors.greenAccent : Colors.white70,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            activeFlight.isCompleted ? 'READY' : '${activeFlight.secondsLeft}s left',
                                            style: const TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: activeFlight.progressRatio,
                                          backgroundColor: Colors.white12,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            activeFlight.isCompleted ? Colors.greenAccent : Colors.blueAccent,
                                          ),
                                          minHeight: 8,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      if (activeFlight.isCompleted)
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.green.shade600,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                              padding: const EdgeInsets.symmetric(vertical: 10),
                                            ),
                                            icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                                            label: Text(
                                              'CLAIM +${formatNumber(activeFlight.rewardCoins)} & +${activeFlight.rewardDiamonds.toInt()} 💎',
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            onPressed: () {
                                              gs.claimFlightReward(route.id);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('✈️ Flight Rewards Claimed! Aircraft returned to Apron.'),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ] else ...[
                                  // Dispatch Button
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: eligibleSlots.isNotEmpty
                                                ? route.themeColor
                                                : Colors.white12,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                          ),
                                          icon: const Icon(Icons.flight_takeoff_rounded, size: 18),
                                          label: Text(
                                            eligibleSlots.isNotEmpty
                                                ? 'DISPATCH FLIGHT (${eligibleSlots.length} Ready)'
                                                : (!isUnlocked ? 'LOCKED (REQ LV.${route.minPlaneLevel})' : 'NO ELIGIBLE PLANE IN APRON'),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                          onPressed: eligibleSlots.isNotEmpty
                                              ? () => _showSelectPlaneDialog(context, gs, route, eligibleSlots)
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSelectPlaneDialog(
    BuildContext context,
    GameState gs,
    RouteDestination route,
    List<int> eligibleSlots,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A233A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.flight_takeoff_rounded, color: Colors.blueAccent),
            const SizedBox(width: 8),
            Text('Assign Plane to ${route.country}', style: const TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select an aircraft from your apron deck to send on this international route:',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: eligibleSlots.length,
                  itemBuilder: (context, i) {
                    final slotIdx = eligibleSlots[i];
                    final slot = gs.slots[slotIdx];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF222E47),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ListTile(
                        leading: SizedBox(
                          width: 40,
                          height: 40,
                          child: PlaneArtwork(level: slot.level, size: 40),
                        ),
                        title: Text(
                          'LV.${slot.level} ${getPlaneName(slot.level)}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: Text(
                          'Apron Slot #${slotIdx + 1}',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final ok = gs.dispatchFlight(destination: route, slotIndex: slotIdx);
                            if (ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('🚀 Flight Dispatched to ${route.name}! Returns in ${route.durationSeconds}s.'),
                                  backgroundColor: Colors.blueAccent,
                                ),
                              );
                            }
                          },
                          child: const Text('FLY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white60)),
          ),
        ],
      ),
    );
  }
}
