import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pulse_hear/features/sound_library/models/sound_model.dart';
import 'package:pulse_hear/features/sound_library/repositories/sound_repository.dart';

class SoundRepositoryImpl implements SoundRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Once initialized for a user in this app session, skip the version check.
  static final Set<String> _initializedUsers = {};

  SoundRepositoryImpl();

  @override
  Future<List<SoundModel>> getSounds(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('sounds')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => SoundModel.fromSnapshot(doc)).toList();
    } catch (e) {
      throw Exception('Failed to load sounds: $e');
    }
  }

  @override
  Future<void> updateSound(String userId, SoundModel sound) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('sounds')
          .doc(sound.id)
          .update(sound.toMap());
    } catch (e) {
      throw Exception('Failed to update sound: $e');
    }
  }

  @override
  Future<void> toggleSound(String userId, String soundId, bool isActive) async {
    try {
      debugPrint('Repository: Updating sound $soundId to $isActive in Firestore');
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('sounds')
          .doc(soundId)
          .update({
        'isActive': isActive,
        'updatedAt': DateTime.now(),
      });
      debugPrint('Repository: Successfully updated sound $soundId in Firestore');
    } catch (e) {
      debugPrint('Repository: Error updating sound $soundId: $e');
      throw Exception('Failed to toggle sound: $e');
    }
  }

  @override
  Future<void> initializeDefaultSounds(String userId) async {
    try {
      // Skip entirely if already done this session — avoids two Firestore reads
      // on every sound library open.
      if (_initializedUsers.contains(userId)) return;

      final soundsRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('sounds');

      // Version stamp — bump this number whenever the sound list changes.
      const int currentVersion = 9;
      final userDoc = _firestore.collection('users').doc(userId);
      final userSnap = await userDoc.get();
      final storedVersion = (userSnap.data()?['soundsVersion'] as int?) ?? 0;

      // Also force rebuild if we don't have all 18 expected sounds.
      final existing = await soundsRef.get();
      final needsRebuild = storedVersion < currentVersion || existing.docs.length != 23;

      // Mark as done so subsequent opens are instant.
      _initializedUsers.add(userId);

      if (!needsRebuild) return;

      for (final doc in existing.docs) {
        await doc.reference.delete();
      }

      // Titles MUST exactly match YAMNET_TO_SOUND values in api/app.py
      final now = DateTime.now();
      final defaultSounds = [
        // ── Human ─────────────────────────────────────────────────────────
        {'title': 'Cough',            'subtitle': 'كحة',                      'image': 'assets/images/girl 1.png',         'category': 'Human',    'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Applause',         'subtitle': 'تصفيق جماعي',              'image': 'assets/images/girl 1.png',         'category': 'Human',    'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Laughter',         'subtitle': 'ضحك',                      'image': 'assets/images/girl 1.png',         'category': 'Human',    'isActive': false, 'createdAt': now, 'updatedAt': now},

        // ── Vehicles ──────────────────────────────────────────────────────
        {'title': 'Car horn',         'subtitle': 'بوق السيارة',              'image': 'assets/images/sound_library.png',  'category': 'Vehicles', 'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Helicopter',       'subtitle': 'مروحية',                   'image': 'assets/images/sound_library.png',  'category': 'Vehicles', 'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Bicycle bell',     'subtitle': 'جرس الدراجة',              'image': 'assets/images/sound_library.png',  'category': 'Vehicles', 'isActive': false, 'createdAt': now, 'updatedAt': now},

        // ── Nature ────────────────────────────────────────────────────────
        {'title': 'Ocean/waves',      'subtitle': 'أمواج البحر',              'image': 'assets/images/sound_library.png',  'category': 'Nature',   'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Stream',           'subtitle': 'شلال · أمواج البحر · جريان الماء', 'image': 'assets/images/sound_library.png', 'category': 'Nature', 'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Water tap',        'subtitle': 'صنبور الماء',              'image': 'assets/images/sound_library.png',  'category': 'Nature',   'isActive': false, 'createdAt': now, 'updatedAt': now},

        // ── Animals ───────────────────────────────────────────────────────
        {'title': 'Dog',              'subtitle': 'كلب · نباح · عواء · هرير', 'image': 'assets/images/sound_library.png', 'category': 'Animals',  'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Cat',              'subtitle': 'قطة · مواء · خرخرة · فحيح','image': 'assets/images/sound_library.png', 'category': 'Animals',  'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Horse',            'subtitle': 'حصان · صهيل',              'image': 'assets/images/sound_library.png',  'category': 'Animals',  'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Duck',             'subtitle': 'بطة · قطقطة',              'image': 'assets/images/sound_library.png',  'category': 'Animals',  'isActive': false, 'createdAt': now, 'updatedAt': now},

        // ── Home ──────────────────────────────────────────────────────────
        {'title': 'Doorbell',         'subtitle': 'جرس الباب',                'image': 'assets/images/doorbell 1.png',     'category': 'Home',     'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Knock',            'subtitle': 'طرق الباب',                'image': 'assets/images/doorbell 1.png',     'category': 'Home',     'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Phone ringing',    'subtitle': 'رنين الهاتف',              'image': 'assets/images/speech_to_text.png', 'category': 'Home',     'isActive': true,  'createdAt': now, 'updatedAt': now},
        {'title': 'Glass breaking',   'subtitle': 'كسر الزجاج',              'image': 'assets/images/sound_library.png',  'category': 'Home',     'isActive': false, 'createdAt': now, 'updatedAt': now},

        // ── Machines ──────────────────────────────────────────────────────
        {'title': 'Bleep',            'subtitle': 'ميكروويف · صوت تراجع السيارة', 'image': 'assets/images/sound_library.png', 'category': 'Machines', 'isActive': false, 'createdAt': now, 'updatedAt': now},
        {'title': 'Drill',            'subtitle': 'مثقاب',                    'image': 'assets/images/sound_library.png',  'category': 'Machines', 'isActive': false, 'createdAt': now, 'updatedAt': now},
        // ── Dangerous ─────────────────────────────────────────────────────
        {'title': 'Fire',             'subtitle': 'نيران · حريق',             'image': 'assets/images/firealarm.png',      'category': 'Dangerous', 'isActive': false, 'createdAt': now, 'updatedAt': now},
      ];

      for (final soundData in defaultSounds) {
        await soundsRef.add(soundData);
      }

      // Stamp the version so this migration doesn't run again.
      await userDoc.set({'soundsVersion': 9}, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to initialize default sounds: $e');
    }
  }
}