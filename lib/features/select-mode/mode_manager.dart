/// Lightweight singleton that tracks which mode is active,
/// which YAMNet sounds it allows through, and persists per-mode
/// sound selections across navigation.
///
/// Baby Crying and Fire Alarm come from the wristband and are
/// ALWAYS notified regardless of mode — they are not stored here.
class ModeManager {
  ModeManager._();

  static String? _activeModeId;
  static List<String> _activeSounds = [];

  /// Persists each mode's selected sounds across screen rebuilds.
  static final Map<String, List<String>> _modeSoundsMap = {};

  /// Whether "My Name" keyword alerts are enabled per mode (default: true).
  static final Map<String, bool> _nameAlertMap = {};

  /// Whether ALL keyword alerts are enabled per mode (default: false).
  /// When false, only "My Name"-labelled keywords can alert.
  static final Map<String, bool> _allKeywordsMap = {};

  // ── Active mode ────────────────────────────────────────────────────────────

  /// Whether any mode is currently active.
  static bool get isActive => _activeModeId != null;

  /// ID of the active mode, or null.
  static String? get activeModeId => _activeModeId;

  /// Activate a mode (updates active sounds from saved selections if present).
  static void setActive(String modeId, List<String> sounds) {
    _activeModeId = modeId;
    // Prefer the persisted selection over the default passed in
    _activeSounds = List.from(_modeSoundsMap[modeId] ?? sounds);
    // Also make sure the map is up to date
    _modeSoundsMap[modeId] = List.from(_activeSounds);
  }

  /// Deactivate — returns to sound-library behaviour.
  static void clear() {
    _activeModeId = null;
    _activeSounds = [];
  }

  // ── Per-mode sound persistence ─────────────────────────────────────────────

  /// Save a mode's sound selection so it survives navigation.
  static void saveModeSounds(String modeId, List<String> sounds) {
    _modeSoundsMap[modeId] = List.from(sounds);
    // Keep active sounds in sync if this mode is currently running
    if (_activeModeId == modeId) {
      _activeSounds = List.from(sounds);
    }
  }

  /// Returns the persisted selection for [modeId], or null if never saved.
  static List<String>? getSavedSounds(String modeId) {
    final saved = _modeSoundsMap[modeId];
    return saved != null ? List.from(saved) : null;
  }

  /// Whether the "My Name" keyword alert is enabled for [modeId] (default: true).
  static bool isNameAlertEnabled(String modeId) =>
      _nameAlertMap[modeId] ?? true;

  /// Enable or disable the "My Name" keyword alert for [modeId].
  static void setNameAlertEnabled(String modeId, bool enabled) {
    _nameAlertMap[modeId] = enabled;
  }

  /// Whether ALL keyword alerts are enabled for [modeId] (default: false).
  /// When false only "My Name"-labelled keywords pass through in that mode.
  static bool isAllKeywordsEnabled(String modeId) =>
      _allKeywordsMap[modeId] ?? false;

  /// Enable or disable ALL keyword alerts for [modeId].
  static void setAllKeywordsEnabled(String modeId, bool enabled) {
    _allKeywordsMap[modeId] = enabled;
  }

  /// Remove a mode's saved sounds (call when a custom mode is deleted).
  static void removeMode(String modeId) {
    _modeSoundsMap.remove(modeId);
    _nameAlertMap.remove(modeId);
    _allKeywordsMap.remove(modeId);
    if (_activeModeId == modeId) clear();
  }

  // ── Alert gate ─────────────────────────────────────────────────────────────

  /// Decides whether an API result should trigger an alert.
  ///
  /// Rules:
  /// - Human-speech / keyword results are never suppressed by a mode.
  /// - If no mode is active, honour the API's own [isAlertNeeded] flag.
  /// - If a mode IS active, only allow natural-sound alerts whose
  ///   detected canonical title matches one of the mode's selected sounds.
  static bool shouldAlert(Map<String, dynamic> result) {
    final apiAlert = result['is_alert_needed'] as bool? ?? false;
    final type     = result['type']           as String? ?? '';

    // When no mode is active, all keyword alerts follow the server decision.
    // When a mode IS active, keywords are gated by two per-mode toggles:
    //   1. "All Keywords" toggle (default OFF) — lets every keyword through.
    //   2. "My Name" toggle (default ON)  — lets only name-labelled keywords.
    // If both toggles are OFF, no keyword alerts fire in that mode.
    if (type == 'human_speech') {
      if (!isActive) return apiAlert;
      if (!apiAlert) return false;

      final allKw = _allKeywordsMap[_activeModeId] ?? false;
      if (allKw) return true;

      final nameOn = _nameAlertMap[_activeModeId] ?? true;
      if (!nameOn) return false;

      final labels = (result['matched_keyword_labels'] as List? ?? [])
          .map((e) => e.toString().toLowerCase())
          .toList();
      return labels.any(
        (l) => l.contains('name') || l.contains('اسم') || l.contains('ism'),
      );
    }

    // No mode active → defer to library (API decision).
    if (!isActive) return apiAlert;

    // Mode active → compare against the canonical sound title returned by the
    // server (matched_sound.title) rather than the raw YAMNet class string.
    // This prevents misses like YAMNet "Bow-wow" needing to match "Dog".
    final matchedSound = result['matched_sound'] as Map<String, dynamic>?;
    final canonicalTitle = matchedSound != null
        ? (matchedSound['title'] as String? ?? '').trim().toLowerCase()
        : (result['detected_sound'] as String? ?? '').trim().toLowerCase();

    if (canonicalTitle.isEmpty) return false;

    return _activeSounds.any((s) => _titlesMatch(s, canonicalTitle));
  }

  /// Flexible title matching that handles:
  /// - Exact match after normalisation  ("Dog" == "Dog")
  /// - One title is a word-level subset of the other ("Car Horn" ∈ "Car Horn Honking")
  /// This avoids false positives from raw substring matching while still
  /// catching minor wording differences from the server.
  static bool _titlesMatch(String modeSound, String detected) {
    final a = modeSound.trim().toLowerCase();
    final b = detected.trim().toLowerCase();
    if (a == b) return true;

    // Split into words and check if every word in the shorter title appears
    // in the longer one.  "car horn" matches "car horn honking", not "horn".
    final aWords = a.split(RegExp(r'\s+'));
    final bWords = b.split(RegExp(r'\s+'));
    if (aWords.length <= bWords.length) {
      return aWords.every((w) => bWords.contains(w));
    } else {
      return bWords.every((w) => aWords.contains(w));
    }
  }
}
