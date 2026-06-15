import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/select-mode/mode_manager.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Per-mode sound pools (6 toggleable sounds each).
// Baby Crying + Fire Alarm are always-on (from the wristband) and shown
// separately in the UI — they are NOT stored in linkedSounds.
// ─────────────────────────────────────────────────────────────────────────────
const Map<String, List<String>> _kModeSoundPool = {
  '1': ['Car horn', 'Bleep', 'Helicopter'],
  '2': ['Doorbell', 'Knock', 'Phone ringing', 'Dog', 'Water tap', 'Cough'],
  '3': ['Doorbell', 'Knock', 'Phone ringing', 'Car horn'],
  '4': ['Car horn', 'Doorbell', 'Knock', 'Phone ringing', 'Dog'],
};

/// Sound library grouped by category — used in "Create New Mode".
const Map<String, List<String>> _kCategoryPool = {
  'Human':     ['Cough', 'Applause', 'Laughter'],
  'Vehicles':  ['Car horn', 'Helicopter', 'Bicycle bell'],
  'Nature':    ['Ocean/waves', 'Stream', 'Water tap'],
  'Animals':   ['Dog', 'Cat', 'Horse', 'Duck'],
  'Home':      ['Doorbell', 'Knock', 'Phone ringing', 'Glass breaking'],
  'Machines':  ['Bleep', 'Drill'],
  'Dangerous': ['Fire'],
};

const Map<String, String> _kCategoryEmoji = {
  'Human':     '🗣️',
  'Vehicles':  '🚗',
  'Nature':    '🌿',
  'Animals':   '🐾',
  'Home':      '🏠',
  'Machines':  '⚙️',
  'Dangerous': '⚠️',
};

// ─────────────────────────────────────────────────────────────────────────────

class AppMode {
  final String id;
  String title;
  String imagePath;
  List<String> linkedSounds;
  bool isSelected;
  final bool isPreset; // preset modes cannot be deleted

  AppMode({
    required this.id,
    required this.title,
    required this.imagePath,
    required this.linkedSounds,
    this.isSelected = false,
    this.isPreset = false,
  });

  String soundsSubtitle({bool nameEnabled = false}) {
    final all = [
      'Baby Crying',
      'Fire Alarm',
      if (nameEnabled) 'My Name',
      ...linkedSounds,
    ];
    if (all.length > 2) return '${all[0]}, ${all[1]}...';
    return all.join(' & ');
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class SelectModeScreen extends StatefulWidget {
  const SelectModeScreen({Key? key}) : super(key: key);

  @override
  State<SelectModeScreen> createState() => _SelectModeScreenState();
}

class _SelectModeScreenState extends State<SelectModeScreen> {
  List<AppMode> modesList = [
    AppMode(
      id: '1', title: 'Driving Mode',
      imagePath: 'assets/images/driving.png',
      linkedSounds: ['Car horn', 'Bleep', 'Helicopter'],
      isPreset: true,
    ),
    AppMode(
      id: '2', title: 'Sleep Mode',
      imagePath: 'assets/images/sleep.png',
      linkedSounds: ['Doorbell', 'Knock', 'Phone ringing', 'Dog', 'Water tap', 'Cough'],
      isPreset: true,
    ),
    AppMode(
      id: '3', title: 'Study Mode',
      imagePath: 'assets/images/study.png',
      linkedSounds: ['Doorbell', 'Knock', 'Phone ringing', 'Car horn'],
      isPreset: true,
    ),
    AppMode(
      id: '4', title: 'General Mode',
      imagePath: 'assets/images/general.png',
      linkedSounds: ['Car horn', 'Doorbell', 'Knock', 'Phone ringing', 'Dog'],
      isPreset: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Restore per-mode sound selections and active state from ModeManager
    for (final m in modesList) {
      final saved = ModeManager.getSavedSounds(m.id);
      if (saved != null) m.linkedSounds = saved;
      m.isSelected = m.id == ModeManager.activeModeId;
    }
  }

  // ── Select / deselect ──────────────────────────────────────────────────────
  void _selectMode(String id) {
    setState(() {
      final tapped = modesList.firstWhere((m) => m.id == id);
      final wasSelected = tapped.isSelected;
      for (final m in modesList) { m.isSelected = false; }
      if (!wasSelected) {
        tapped.isSelected = true;
        ModeManager.setActive(id, tapped.linkedSounds);
      } else {
        ModeManager.clear();
      }
    });
  }

  // ── Delete mode ────────────────────────────────────────────────────────────
  void _confirmDelete(AppMode mode) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Mode',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: const Color(0xFF3B3970))),
        content: Text(
          'Delete "${mode.title}"? This cannot be undone.',
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: Colors.grey.shade600)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                ModeManager.removeMode(mode.id);
                modesList.remove(mode);
              });
            },
            child: Text('Delete',
                style: GoogleFonts.poppins(
                    color: Colors.red, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Add mode bottom sheet ──────────────────────────────────────────────────
  void _showAddModeSheet() {
    final titleController = TextEditingController();
    List<String> selectedSounds = [];
    bool nameEnabled = true;
    bool allKeywordsEnabled = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.80,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _handle(),
              const SizedBox(height: 20),
              Text('Create New Mode',
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3B3970))),
              const SizedBox(height: 20),
              _nameField(titleController),
              const SizedBox(height: 20),
              Text('Link Sounds:',
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF3B3970))),
              const SizedBox(height: 8),
              _mandatoryTiles(),
              _nameKeywordTile(
                enabled: nameEnabled,
                onToggle: (v) => setSheetState(() => nameEnabled = v),
              ),
              _allKeywordsTile(
                enabled: allKeywordsEnabled,
                onToggle: (v) => setSheetState(() => allKeywordsEnabled = v),
              ),
              const Divider(height: 8),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: _kCategoryPool.entries.map((entry) {
                    final emoji = _kCategoryEmoji[entry.key] ?? '🔊';
                    return Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: Text(emoji,
                            style: const TextStyle(fontSize: 20)),
                        title: Text(entry.key,
                            style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF3B3970))),
                        trailing: Text(
                          '${entry.value.where((s) => selectedSounds.contains(s)).length}/${entry.value.length}',
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey.shade500),
                        ),
                        children: entry.value.map((sound) {
                          return CheckboxListTile(
                            contentPadding:
                                const EdgeInsets.only(left: 32, right: 16),
                            title: Text(sound,
                                style: GoogleFonts.poppins(fontSize: 13)),
                            activeColor: const Color(0xFF4F4D78),
                            value: selectedSounds.contains(sound),
                            onChanged: (v) => setSheetState(() {
                              v == true
                                  ? selectedSounds.add(sound)
                                  : selectedSounds.remove(sound);
                            }),
                          );
                        }).toList(),
                      ),
                    );
                  }).toList(),
                ),
              ),
              _actionButton(
                label: 'Add Mode',
                onPressed: () {
                  if (titleController.text.isNotEmpty) {
                    final newId = DateTime.now().millisecondsSinceEpoch.toString();
                    final newSounds = selectedSounds.isEmpty
                        ? _kCategoryPool.values.expand((v) => v).toList()
                        : selectedSounds;
                    ModeManager.saveModeSounds(newId, newSounds);
                    ModeManager.setNameAlertEnabled(newId, nameEnabled);
                    ModeManager.setAllKeywordsEnabled(newId, allKeywordsEnabled);
                    setState(() {
                      modesList.add(AppMode(
                        id: newId,
                        title: titleController.text,
                        imagePath: 'assets/images/logo.png',
                        linkedSounds: newSounds,
                        isPreset: false,
                      ));
                    });
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Edit mode bottom sheet ─────────────────────────────────────────────────
  void _showEditModeSheet(AppMode mode) {
    final titleController = TextEditingController(text: mode.title);
    List<String> selectedSounds = List.from(mode.linkedSounds);
    bool nameEnabled = ModeManager.isNameAlertEnabled(mode.id);
    bool allKeywordsEnabled = ModeManager.isAllKeywordsEnabled(mode.id);
    final pool = _kModeSoundPool[mode.id] ??
        _kCategoryPool.values.expand((v) => v).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _handle(),
              const SizedBox(height: 20),
              Text('Edit Mode',
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3B3970))),
              const SizedBox(height: 20),
              _nameField(titleController),
              const SizedBox(height: 20),
              Text('Link Sounds:',
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF3B3970))),
              const SizedBox(height: 4),
              Text(
                'Baby Crying & Fire Alarm are always active (from the wristband)',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 8),
              _mandatoryTiles(),
              _nameKeywordTile(
                enabled: nameEnabled,
                onToggle: (v) => setSheetState(() => nameEnabled = v),
              ),
              _allKeywordsTile(
                enabled: allKeywordsEnabled,
                onToggle: (v) => setSheetState(() => allKeywordsEnabled = v),
              ),
              const Divider(height: 8),
              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: pool.length,
                  itemBuilder: (context, i) {
                    final sound = pool[i];
                    return CheckboxListTile(
                      title: Text(sound,
                          style: GoogleFonts.poppins(fontSize: 14)),
                      activeColor: const Color(0xFF4F4D78),
                      value: selectedSounds.contains(sound),
                      onChanged: (v) => setSheetState(() {
                        v == true
                            ? selectedSounds.add(sound)
                            : selectedSounds.remove(sound);
                      }),
                    );
                  },
                ),
              ),
              _actionButton(
                label: 'Save Changes',
                onPressed: () {
                  if (titleController.text.isNotEmpty) {
                    final saved = selectedSounds.isEmpty
                        ? List<String>.from(pool)
                        : List<String>.from(selectedSounds);
                    ModeManager.saveModeSounds(mode.id, saved);
                    ModeManager.setNameAlertEnabled(mode.id, nameEnabled);
                    ModeManager.setAllKeywordsEnabled(mode.id, allKeywordsEnabled);
                    setState(() {
                      mode.title = titleController.text;
                      mode.linkedSounds = saved;
                    });
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final activeMode =
        modesList.where((m) => m.isSelected).firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Select Mode',
          style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          // ── Active mode banner ───────────────────────────────────────────
          if (activeMode != null)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: const Color(0xFF3B3970).withValues(alpha:0.08),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: Color(0xFF3B3970)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${activeMode.title} is active — Sound Library paused',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF3B3970),
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.touch_app_rounded,
                          size: 13, color: Color(0xFF7A789E)),
                      const SizedBox(width: 3),
                      Text(
                        'Double-tap to manage',
                        style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: const Color(0xFF7A789E),
                            fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // ── Grid ────────────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: modesList.length + 1,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  if (index == modesList.length) return _buildAddModeCard();
                  return _buildModeCard(modesList[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Mode card ──────────────────────────────────────────────────────────────
  Widget _buildModeCard(AppMode mode) {
    return GestureDetector(
      onTap: () => _selectMode(mode.id),
      onDoubleTap: () => _showEditModeSheet(mode),
      onLongPress: () => _confirmDelete(mode),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mode.isSelected ? const Color(0xFFD8DDE6) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: mode.isSelected
              ? Border.all(color: const Color(0xFF4F4D78), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha:0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Center(
                  child: Image.asset(
                    mode.imagePath,
                    width: 55,
                    height: 55,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.image_not_supported,
                        size: 50,
                        color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  mode.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3B3970)),
                ),
                const SizedBox(height: 4),
                Text(
                  mode.soundsSubtitle(
                      nameEnabled: ModeManager.isNameAlertEnabled(mode.id)),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: Colors.grey.shade600),
                ),
              ],
            ),
            if (mode.isSelected)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(Icons.check_circle,
                    color: Color(0xFF4F4D78), size: 22),
              ),
            // Delete hint badge for custom modes
            if (!mode.isPreset)
              Positioned(
                top: 0,
                left: 0,
                child: Icon(Icons.delete_outline_rounded,
                    size: 16, color: Colors.grey.shade400),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddModeCard() {
    return GestureDetector(
      onTap: _showAddModeSheet,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: Colors.grey.shade300, style: BorderStyle.solid),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha:0.03),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 50, color: Color(0xFF4F4D78)),
            const SizedBox(height: 10),
            Text(
              'Add Mode',
              style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF4F4D78)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared bottom-sheet helpers ────────────────────────────────────────────

  Widget _handle() => Center(
        child: Container(
          width: 40,
          height: 5,
          decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10)),
        ),
      );

  Widget _nameField(TextEditingController ctrl) => TextField(
        controller: ctrl,
        decoration: InputDecoration(
          hintText: 'Mode Name (e.g., Gym Mode)',
          hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400),
          filled: true,
          fillColor: const Color(0xFFF4F6F9),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none),
        ),
        style: GoogleFonts.poppins(),
      );

  /// Two mandatory always-on sounds locked at the top of every mode.
  Widget _mandatoryTiles() {
    const items = [
      ('Baby Crying', Icons.baby_changing_station_rounded),
      ('Fire Alarm',  Icons.local_fire_department_rounded),
    ];
    return Row(
      children: items.map((item) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF4F4D78).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF4F4D78).withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                Icon(item.$2, size: 16, color: const Color(0xFF4F4D78)),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF3B3970),
                        ),
                      ),
                      Text(
                        'From wristband',
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Toggleable "My Name" keyword tile shown in every mode's sheet.
  Widget _nameKeywordTile({
    required bool enabled,
    required ValueChanged<bool> onToggle,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: enabled
            ? const Color(0xFF4F4D78).withValues(alpha: 0.07)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled
              ? const Color(0xFF4F4D78).withValues(alpha: 0.18)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.person_outline_rounded,
              size: 16,
              color: enabled ? const Color(0xFF4F4D78) : Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Name',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? const Color(0xFF3B3970)
                        : Colors.grey.shade500,
                  ),
                ),
                Text(
                  'From your keywords',
                  style: GoogleFonts.poppins(
                      fontSize: 9, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: onToggle,
            activeThumbColor: const Color(0xFF4F4D78),
            activeTrackColor: const Color(0xFF4F4D78).withValues(alpha: 0.4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _allKeywordsTile({
    required bool enabled,
    required ValueChanged<bool> onToggle,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: enabled
            ? const Color(0xFF4F4D78).withValues(alpha: 0.07)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled
              ? const Color(0xFF4F4D78).withValues(alpha: 0.18)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.keyboard_voice_outlined,
              size: 16,
              color: enabled ? const Color(0xFF4F4D78) : Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Keywords',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? const Color(0xFF3B3970)
                        : Colors.grey.shade500,
                  ),
                ),
                Text(
                  'Alert for every keyword, not just My Name',
                  style: GoogleFonts.poppins(
                      fontSize: 9, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: onToggle,
            activeThumbColor: const Color(0xFF4F4D78),
            activeTrackColor: const Color(0xFF4F4D78).withValues(alpha: 0.4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
          {required String label, required VoidCallback onPressed}) =>
      SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF191834),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15)),
          ),
          onPressed: onPressed,
          child: Text(label,
              style:
                  GoogleFonts.poppins(fontSize: 16, color: Colors.white)),
        ),
      );
}
