import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/features/sound_library/controllers/sound_controller.dart';
import 'package:pulse_hear/features/sound_library/models/sound_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Icon + colour per sound title
// ─────────────────────────────────────────────────────────────────────────────
class _SoundMeta {
  final IconData icon;
  final Color color;
  const _SoundMeta(this.icon, this.color);
}

const Map<String, _SoundMeta> _soundMeta = {
  // Human
  'Cough':            _SoundMeta(Icons.sick_rounded,                    Color(0xFF5B6EAE)),
  'Applause':         _SoundMeta(Icons.people_rounded,                  Color(0xFF5B6EAE)),
  'Laughter':         _SoundMeta(Icons.sentiment_very_satisfied_rounded, Color(0xFF5B6EAE)),
  // Vehicles
  'Car horn':         _SoundMeta(Icons.directions_car_rounded,          Color(0xFF3E7CB1)),
  'Helicopter':       _SoundMeta(Icons.flight_rounded,                  Color(0xFF3E7CB1)),
  'Bicycle bell':     _SoundMeta(Icons.directions_bike_rounded,         Color(0xFF3E7CB1)),
  // Nature
  'Ocean/waves':      _SoundMeta(Icons.waves_rounded,                   Color(0xFF4A9E6E)),
  'Stream':           _SoundMeta(Icons.water_drop_rounded,              Color(0xFF4A9E6E)),
  'Water tap':        _SoundMeta(Icons.water_rounded,                   Color(0xFF4A9E6E)),
  // Animals
  'Dog':              _SoundMeta(Icons.pets_rounded,                    Color(0xFF8B6BAE)),
  'Cat':              _SoundMeta(Icons.emoji_nature_rounded,            Color(0xFF8B6BAE)),
  'Horse':            _SoundMeta(Icons.pets_rounded,                    Color(0xFF8B6BAE)),
  'Duck':             _SoundMeta(Icons.set_meal_rounded,                Color(0xFF8B6BAE)),
  // Home
  'Doorbell':         _SoundMeta(Icons.doorbell_rounded,                Color(0xFF5E8A74)),
  'Knock':            _SoundMeta(Icons.sensor_door_rounded,             Color(0xFF5E8A74)),
  'Phone ringing':    _SoundMeta(Icons.ring_volume_rounded,             Color(0xFF5E8A74)),
  'Glass breaking':   _SoundMeta(Icons.broken_image_rounded,            Color(0xFF5E8A74)),
  // Machines
  'Bleep':            _SoundMeta(Icons.notifications_active_rounded,    Color(0xFF8A6E3E)),
  'Drill':            _SoundMeta(Icons.hardware_rounded,                Color(0xFF8A6E3E)),
  // Dangerous
  'Fire':             _SoundMeta(Icons.local_fire_department_rounded,   Color(0xFFB84A4A)),
};

_SoundMeta _metaFor(String title) =>
    _soundMeta[title] ??
    const _SoundMeta(Icons.volume_up_rounded, Color(0xFF4F4D78));

// ─────────────────────────────────────────────────────────────────────────────
// Categories — key MUST match Firestore category field
// ─────────────────────────────────────────────────────────────────────────────
class _Cat {
  final String key;
  final String label;
  final IconData icon;
  const _Cat(this.key, this.label, this.icon);
}

const List<_Cat> _kCategories = [
  _Cat('All',       'All',                Icons.apps_rounded),
  _Cat('Home',      'Home / Indoor',      Icons.home_rounded),
  _Cat('Human',     'Human',              Icons.record_voice_over_rounded),
  _Cat('Vehicles',  'Vehicles',           Icons.directions_car_rounded),
  _Cat('Nature',    'Nature',             Icons.cloud_rounded),
  _Cat('Animals',   'Animals',            Icons.pets_rounded),
  _Cat('Machines',  'Machines',           Icons.settings_rounded),
  _Cat('Dangerous', 'Dangerous',          Icons.warning_rounded),
];

// ─────────────────────────────────────────────────────────────────────────────
// SoundLibraryScreen
// ─────────────────────────────────────────────────────────────────────────────
class SoundLibraryScreen extends StatelessWidget {
  const SoundLibraryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final SoundController controller = Get.find();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Sound Library',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Search + category bar ─────────────────────────────────────────
          Container(
            color: const Color(0xFF191834),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Search
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TextField(
                    controller: controller.searchController,
                    onChanged: controller.filterSounds,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search sounds...',
                      hintStyle: GoogleFonts.poppins(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.white54,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Category chips
                Obx(() {
                  final selected = controller.selectedCategory.value;
                  return SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _kCategories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = _kCategories[i];
                        final sel = selected == cat.key;
                        return GestureDetector(
                          onTap: () => controller.filterByCategory(cat.key),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: sel
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cat.icon,
                                  size: 14,
                                  color: sel
                                      ? const Color(0xFF191834)
                                      : Colors.white70,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  cat.label,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: sel
                                        ? const Color(0xFF191834)
                                        : Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              final sounds = controller.filteredSounds.toList();
              final isAll = controller.selectedCategory.value == 'All';

              if (sounds.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 56,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No sounds found',
                        style: GoogleFonts.poppins(
                          color: Colors.grey.shade500,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (isAll) {
                // Grouped by category with section headers
                final grouped = <String, List<SoundModel>>{};
                for (final cat in _kCategories.skip(1)) {
                  final list =
                      sounds.where((s) => s.category == cat.key).toList();
                  if (list.isNotEmpty) grouped[cat.key] = list;
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  physics: const BouncingScrollPhysics(),
                  children: grouped.entries.map((entry) {
                    final catDef = _kCategories.firstWhere(
                        (c) => c.key == entry.key,
                        orElse: () => _kCategories.first);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section header
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10, top: 4),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF191834),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  catDef.icon,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                catDef.label,
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF191834),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${entry.value.length} sound${entry.value.length > 1 ? 's' : ''}',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _SoundGrid(sounds: entry.value),
                        const SizedBox(height: 20),
                      ],
                    );
                  }).toList(),
                );
              } else {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  physics: const BouncingScrollPhysics(),
                  children: [_SoundGrid(sounds: sounds)],
                );
              }
            }),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SoundGrid — 2-column wrap
// ─────────────────────────────────────────────────────────────────────────────
class _SoundGrid extends StatelessWidget {
  final List<SoundModel> sounds;
  const _SoundGrid({required this.sounds});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: sounds
              .map((s) => SizedBox(width: cardWidth, child: _SoundCard(sound: s)))
              .toList(),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SoundCard
// ─────────────────────────────────────────────────────────────────────────────
class _SoundCard extends StatelessWidget {
  final SoundModel sound;
  const _SoundCard({required this.sound});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SoundController>();
    final meta = _metaFor(sound.title);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon circle + switch
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(meta.icon, color: meta.color, size: 26),
              ),
              Transform.scale(
                scale: 0.82,
                alignment: Alignment.topRight,
                child: Switch(
                  value: sound.isActive,
                  onChanged: (val) => controller.toggleSound(sound.id, val),
                  activeThumbColor: meta.color,
                  activeTrackColor: meta.color.withValues(alpha: 0.25),
                  inactiveThumbColor: Colors.grey.shade400,
                  inactiveTrackColor: Colors.grey.shade200,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Title
          Text(
            sound.title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              height: 1.2,
              color: const Color(0xFF1E1E3A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),

          // Arabic subtitle
          Text(
            sound.subtitle,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              height: 1.4,
              color: Colors.grey.shade500,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Active indicator
          if (sound.isActive) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: meta.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'Active',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: meta.color,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
