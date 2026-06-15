// ignore_for_file: prefer_single_quotes
/// All UI strings for PulseHear — English (en_US) and Arabic (ar_SA).
/// Usage: 'key'.tr   or   'key'.trParams({'param': value})
const Map<String, Map<String, String>> appTranslations = {
  // ─────────────────────────────────────────────────────
  // ENGLISH
  // ─────────────────────────────────────────────────────
  'en_US': {
    // ── Common ────────────────────────────────────────
    'app_name': 'PulseHear',
    'cancel': 'Cancel',
    'save': 'Save',
    'delete': 'Delete',
    'done': 'Done',
    'ok': 'OK',
    'add': 'Add',
    'copy': 'Copy',
    'error': 'Error',
    'coming_soon': 'Coming soon',
    'active': 'Active',
    'language': 'Language',
    'arabic': 'Arabic',
    'english': 'English',
    'copied_clipboard': 'Copied to clipboard',
    'search': 'search',

    // ── Auth – Sign In ─────────────────────────────────
    'welcome_back': 'Welcome back!',
    'email': 'Email',
    'password': 'Password',
    'enter_email': 'Please enter your email',
    'enter_valid_email': 'Please enter a valid email address',
    'enter_password': 'Please enter your password',
    'password_min_chars': 'Password must be at least 6 characters',
    'incorrect_email': 'Incorrect email',
    'incorrect_password': 'Incorrect password',
    'email_or_password_incorrect': 'Email or password is incorrect',
    'forgot_password': 'Forgot Password?',
    'forgot_password_title': 'Forgot Password',
    'sign_in_btn': 'Sign in',
    'no_account_prompt': "Don't have an account? ",
    'no_account_sign_up': 'No account found, please sign up',
    'sign_up': 'Sign up',

    // ── Auth – Snackbar messages ───────────────────────
    'no_account_found_email': 'No account found with this email',
    'failed_send_code': 'Failed to send code',
    'invalid_code': 'Invalid code',
    'failed_reset_password': 'Failed to reset password',
    'enter_verification_code_first': 'Please enter the verification code first',
    'phone_verified_success': 'Phone number verified successfully',
    'verification_failed': 'Verification failed',
    'successfully_logout': 'Logged out successfully',
    'password_change_successfully': 'Password changed successfully',

    // ── API errors ─────────────────────────────────────
    'server_error': 'Server error',
    'request_failed': 'Could not complete the request.',
    'unknown_error': 'Unknown error',

    // ── Firebase auth errors ───────────────────────────
    'fb_email_in_use':
        'This email is already in use. Try signing in or use a different email.',
    'fb_invalid_email': 'Invalid email address.',
    'fb_weak_password':
        'Weak password. Use at least 8 characters with numbers/symbols.',
    'fb_op_not_allowed': 'Email/password sign-in is not enabled.',
    'fb_user_disabled': 'This account has been disabled.',
    'fb_user_not_found': 'No user found with this email.',
    'fb_wrong_password': 'Incorrect password.',
    'fb_too_many_requests': 'Too many attempts. Please try again later.',
    'fb_network_failed':
        'Internet connection issue. Check and try again.',
    'fb_requires_recent_login': 'Please sign in again before continuing.',
    'fb_invalid_verification_code': 'Verification code is incorrect.',
    'fb_session_expired':
        'Verification session expired. Please try again.',
    'fb_action_code_invalid': 'The link is expired or invalid.',
    'fb_account_exists_diff_credential':
        'An account exists with this email using a different sign-in method.',
    'fb_unexpected_error': 'An unexpected error occurred.',
    'fb_current_password_incorrect': 'Current password is incorrect.',

    // ── Auth – Sign Up ─────────────────────────────────
    'get_started': 'Get Started!',
    'full_name': 'Full Name',
    'enter_full_name': 'Please enter your full name',
    'enter_phone': 'Please enter your phone number',
    'enter_valid_phone': 'Please enter a valid phone number',
    'enter_a_password': 'Please enter a password',
    'confirm_password': 'Confirm Password',
    'confirm_password_empty': 'Please confirm your password',
    'passwords_no_match': 'Passwords do not match',
    'sign_up_btn': 'Sign up',
    'have_account_prompt': 'Have an account? ',
    'sign_in': 'Sign in',

    // ── Auth – Start ───────────────────────────────────
    'sign_in_start': 'Sign In',
    'sign_up_start': 'Sign Up',

    // ── Email Verification ─────────────────────────────
    'verify_email': 'Verify your email',
    'check_inbox': 'Check your inbox',
    'verification_sent_to': 'We sent a verification link to:',
    'verification_instruction':
        'Click the link in the email to activate your account, then tap the button below.',
    'verified_btn': "I've verified my email",
    'resend_in': 'Resend in @seconds s',
    'resend_btn': 'Resend verification email',
    'back_to_sign_in': 'Back to sign in',
    'email_sent': 'Email sent',
    'verification_resent':
        'A new verification email has been sent to @email',
    'resend_error': 'Could not resend email. Please try again.',
    'not_verified': 'Not verified yet',
    'click_link_try_again':
        'Please click the link in your email and try again.',

    // ── Home ──────────────────────────────────────────
    'ready_tap_mic': 'Ready — tap the mic to start',
    'tap_to_stop': 'Tap to Stop',
    'tap_to_record': 'Tap to Record',
    'play': 'Play',
    'stop': 'Stop',
    'mic_permission_denied': 'Microphone permission denied',
    'recording_5s': 'Recording... (5 seconds)',
    'xiao_recording': 'Wristband recording (5 s)...',
    'receiving_audio': 'Receiving audio from wristband... (@count chunks)',
    'recording_failed': 'Recording failed',
    'analyzing': 'Analyzing...',
    'audio_too_short': 'Audio too short',
    'no_server_response':
        'No response from server — is app.py running?',
    'sound_not_in_categories': 'Sound detected — not in your categories',
    'speech_no_keywords': 'Speech detected — no keywords matched',
    'detected_not_active': 'Detected: @detected — not in your active list',
    'keyword_detected': 'Keyword Detected',
    'sound_detected': 'Sound Detected',
    'connected': 'Connected',
    'searching': 'Searching...',
    'connecting_ble': 'Connecting...',
    'disconnected': 'Disconnected',
    'not_connected': 'Not Connected',
    'wristband_ready': 'Your Wristband is ready to alert you',
    'tap_to_connect': 'Tap here to connect your Wristband',
    'battery_level': 'Battery level ',
    'important_sound': 'Important sound detected',
    'detected_sound_label': 'Detected sound: @label',
    'close': 'Close',
    'no_audio_to_play': 'No recorded audio to play',
    'playing': '🔊 Playing...',
    'playback_error': '❌ Playback error: @e',
    'stopped': '⏹️ Stopped',
    'generic_error': '❌ Error: @e',
    'recording_deleted': '🗑️ Recording deleted',
    'delete_error': '❌ Delete error: @e',
    'alert_title': '🚨 Alert',
    'navigate_to_modes': 'Navigate to Modes',

    // ── Feature card labels ────────────────────────────
    'sound_library': 'Sound Library',
    'keywords': 'Keywords',
    'speech_to_text_card': 'Speech-To-Text',
    'text_to_speech_card': 'Text-To-Speech',
    'modes': 'Modes',

    // ── Dashboard nav labels ───────────────────────────
    'nav_home': 'home',
    'nav_contacts': 'contacts',
    'nav_settings': 'settings',

    // ── Sound Library ──────────────────────────────────
    'search_sounds': 'Search sounds…',
    'all': 'All',
    'alerts_cat': 'Alerts',
    'home_cat': 'Home',
    'doors_cat': 'Doors',
    'animals_cat': 'Animals',
    'weather_cat': 'Weather',
    'phone_cat': 'Phone',
    'no_sounds_found': 'No sounds found',
    'sound_laughter': 'Laughter',
    'sound_applause': 'Applause',
    'sound_vacuum': 'Vacuum cleaner',
    'sound_doorbell': 'Doorbell',
    'sound_knock': 'Knock',
    'sound_dog': 'Dog',
    'sound_cat': 'Cat',
    'sound_rain': 'Rain',
    'sound_thunderstorm': 'Thunderstorm',
    'sound_phone_ringing': 'Phone ringing',

    // ── Keywords ──────────────────────────────────────
    'custom_keywords': 'Custom Keywords',
    'get_alerted_words': 'Get alerted when you hear specific words',
    'add_keyword': 'Add Keyword',
    'add_new_keyword': 'Add New Keyword',
    'edit_keyword': 'Edit Keyword',
    'enter_word': 'Enter word...',
    'alert_label': 'Alert message (sent to device)...',

    // ── Emergency Contacts ─────────────────────────────
    'emergency_contacts': 'Emergency Contacts',
    'add_contact': 'Add Contact',
    'add_new_contact': 'Add New Contact',
    'edit_contact': 'Edit Contact',
    'name': 'Name',
    'phone': 'Phone',
    'relation': 'Relation',
    'timer': 'Timer',
    'priority': 'Priority',
    'delete_contact': 'Delete Contact',
    'delete_contact_confirm': 'Are you sure you want to delete @name?',
    'no_contacts':
        'No contacts yet. Tap "Add Contact" to get started.',
    'set_timer_before': 'set timer before sending: @timer',

    // ── Speech to Text ─────────────────────────────────
    'speech_to_text_title': 'Speech to Text',
    'tap_mic_start': 'Tap the mic to start recording',
    'recording_tap_stop': 'Recording… tap again to stop',
    'transcribing': 'Transcribing…',
    'no_server_stt': 'No response — is the server running?',
    'no_speech_detected': '[No speech detected]',
    'detected_lang_continue':
        'Detected: @lang — tap mic to continue',
    'text_label': 'Text:',
    'transcribed_placeholder':
        'Your transcribed text will appear here…',
    'simplify': 'Simplify',
    'simplified': 'Simplified',
    'simplifying': 'Simplifying…',
    'simplify_failed':
        '[Simplification failed — is the server running?]',
    'simplify_timeout': '[Simplification timed out — the model may still be loading, try again]',
    'recording_failed_retry': 'Recording failed — try again',
    'audio_too_short_hold': 'Audio too short — hold longer',

    // ── Text to Speech ─────────────────────────────────
    'tts_home_title': 'Text to Speech',
    'write_speak': 'Write & Speak',
    'type_convert_speech': 'Type your text and convert it to speech',
    'quick_phrases': 'Quick Phrases',
    'save_speak_phrases':
        'Save and speak your frequently used phrases',
    'type_to_speak': 'Type something to speak…',
    'generating_speech': 'Generating speech…',
    'speaking_tap_stop': 'Speaking… tap to stop',
    'tap_to_listen': 'Tap to listen',
    'azure_not_configured': 'Azure Not Configured',
    'azure_not_configured_msg':
        'Open lib/util/app_constants.dart and set your azureSpeechKey and azureSpeechRegion.',
    'azure_reach_error':
        'Could not reach Azure — check your key and region.',
    'no_phrases': 'No phrases yet. Add one below.',
    'write_phrase': 'Write a phrase…',
    'delete_phrase': 'Delete Phrase',
    'delete_phrase_confirm':
        'Are you sure you want to delete:\n"@phrase"?',
    'azure_tts_error': 'Could not reach Azure TTS.',

    // ── Settings ──────────────────────────────────────
    'settings_title': 'Settings',
    'general': 'General',
    'notifications': 'Notifications',
    'app_language': 'App Language',
    'server_ip_setting': 'Server IP Address',
    'server_ip_hint': 'e.g. 172.20.10.3:5050',
    'server_ip_saved': 'Server IP saved. Restart the app to apply.',
    'server_ip_label': 'Current: ',
    'support_about': 'Support & About',
    'help_faq': 'Help / FAQ',
    'about_app': 'About Application',
    'privacy_policy': 'Privacy Policy',
    'log_out': 'Log Out',
    'logout_confirm': 'Are you sure you want to log out?',

    // ── Language Screen ────────────────────────────────
    'select_language': 'Select Language',
    'choose_language_desc':
        'Choose your preferred language for the app',
    'lang_restart_note':
        'The language will change immediately.',
    'language_changed': 'Language changed to @lang',

    // ── About Screen ──────────────────────────────────
    'about_pulsehear': 'About PulseHear',
    'version': 'Version 1.0.0',
    'our_mission': 'Our Mission',
    'mission_text':
        'PulseHear is designed to empower the deaf and hard of hearing community by translating environmental sounds into instant alerts on your phone and smart wristband. Our mission is to enhance safety, independence, and quality of life through innovative assistive technology.',
    'key_features': 'Key Features',
    'smart_sound_detection': 'Smart Sound Detection',
    'smart_sound_desc':
        'AI-powered recognition of environmental sounds with customizable alerts.',
    'keyword_recognition': 'Keyword Recognition',
    'keyword_recognition_desc':
        'Get alerted when specific words are spoken nearby in Arabic or English.',
    'made_with_love':
        'Made with ❤️ for the hard of hearing\nand the deaf community',
    'copyright': '© 2025 PulseHear. All rights reserved.',

    // ── Help Screen ───────────────────────────────────
    'help_support': 'Help & Support',
    'contact_support': 'Contact Support',
    'here_to_help': "We're here to help you",
    'email_support': 'Email Support',
    'faq_title': 'Frequently Asked Questions',
    'faq_subtitle': 'Find quick answers to common questions',
    'faq_q1': 'How do I pair my wristband?',
    'faq_a1':
        'To pair your wristband:\n1. Go to the Home Dashboard.\n2. Tap the connection icon on the top card.\n\nMake sure your phone\'s Bluetooth is turned on and the wristband is nearby.',
    'faq_q2': 'How do I activate sounds?',
    'faq_a2':
        '1. Go to the Dashboard and tap "Sound Library"\n2. Browse the pre-trained sounds (e.g., Knock, Car Horn)\n3. Turn on the switch next to the sound you want to be alerted for.',
    'faq_q3': 'How do I add keywords?',
    'faq_a3':
        '1. Go to Dashboard and tap "Keywords"\n2. Tap "Add Keyword" button\n3. Type the word you want to detect\n4. Add a label — this is the message shown on your wristband when the word is detected\n5. Select the language (Arabic or English)\n6. Save and activate\n\nYou will be alerted on your phone and wristband when the AI detects this word.',
    'faq_q4': 'Why am I not getting alerts?',
    'faq_a4':
        'Check these common solutions:\n\n• Verify Bluetooth connection is active\n• Make sure the detected sound is active in your Sound Library\n• Try restarting both the app and wristband\n\nIf the issue persists, contact our support team.',

    // ── Privacy Screen ────────────────────────────────
    'privacy_policy_title': 'Privacy Policy',
    'privacy_last_updated': 'Last Updated: March 2025',
    'privacy_s1_title': '1. Introduction',
    'privacy_s1':
        'PulseHear is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application and smart wristband service.',
    'privacy_s2_title': '2. Information We Collect',
    'privacy_s2':
        'Audio Data: We process environmental audio to detect sounds and keywords. Audio recordings are analyzed in real-time on your device and are NOT stored permanently or transmitted to our servers.\n\nDevice & Location Information: We collect information about your wristband connection status and battery. In the event of an emergency, we access your device\'s location to send it to your trusted emergency contacts.\n\nEmergency Contacts: We store the phone numbers and names of the emergency contacts you explicitly add to the app.\n\nUsage Data: We collect anonymized data about which features you use to improve our service.',
    'privacy_s3_title': '3. How We Use Your Information',
    'privacy_s3':
        'Sound Detection: Audio is processed locally on your device using AI models to identify sounds and keywords.\n\nPersonalization: Your keyword preferences and sound alert settings are stored locally on your device to provide personalized alerts.\n\nEmergency Response: If a critical alert is triggered and not canceled within the specified time, we use your location data to send an automated SMS/message to your designated emergency contacts to ensure your safety.\n\nService Improvement: Anonymized usage statistics help us improve detection accuracy and user experience.',
    'privacy_s4_title': '4. Data Security',
    'privacy_s4':
        'We implement industry-standard security measures to protect your data:\n\n• All audio processing happens on-device in real-time\n• Your custom keywords and emergency contacts are encrypted and stored locally on your device\n• Bluetooth communication with the wristband is encrypted\n• We do not share your personal data with third parties for advertising purposes',
    'privacy_s5_title': '5. Data Retention',
    'privacy_s5':
        'Audio recordings are processed in real-time and immediately discarded. Your configured keywords, settings, and emergency contacts are stored on your device until you delete them. You can clear all your data at any time through the app settings.',
    'privacy_s9_title': '6. Changes to This Policy',
    'privacy_s9':
        'We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page and updating the "Last Updated" date.',
    'privacy_s10_title': '7. Contact Us',
    'privacy_s10':
        'If you have questions about this Privacy Policy, please contact us at:\n\npulsehear@outlook.com',
    'privacy_footer':
        'Your privacy is our priority. All audio processing happens on your device.',

    // ── Profile Screen ─────────────────────────────────
    'profile': 'Profile',
    'not_logged_in': 'Not logged in',
    'edit_personal_info': 'Edit Personal Info',
    'change_password': 'Change Password',
    'accessibility_prefs': 'Accessibility Preferences',
  },

  // ─────────────────────────────────────────────────────
  // ARABIC
  // ─────────────────────────────────────────────────────
  'ar_SA': {
    // ── Common ────────────────────────────────────────
    'app_name': 'بلس هير',
    'cancel': 'إلغاء',
    'save': 'حفظ',
    'delete': 'حذف',
    'done': 'تم',
    'ok': 'حسناً',
    'add': 'إضافة',
    'copy': 'نسخ',
    'error': 'خطأ',
    'coming_soon': 'قريباً',
    'active': 'نشط',
    'language': 'اللغة',
    'arabic': 'العربية',
    'english': 'الإنجليزية',
    'copied_clipboard': 'تم النسخ إلى الحافظة',
    'search': 'بحث',

    // ── Auth – Sign In ─────────────────────────────────
    'welcome_back': 'مرحباً بعودتك!',
    'email': 'البريد الإلكتروني',
    'password': 'كلمة المرور',
    'enter_email': 'يرجى إدخال بريدك الإلكتروني',
    'enter_valid_email': 'يرجى إدخال بريد إلكتروني صحيح',
    'enter_password': 'يرجى إدخال كلمة المرور',
    'password_min_chars': 'يجب أن تكون كلمة المرور 6 أحرف على الأقل',
    'incorrect_email': 'البريد الإلكتروني غير صحيح',
    'incorrect_password': 'كلمة المرور غير صحيحة',
    'email_or_password_incorrect': 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
    'forgot_password': 'نسيت كلمة المرور؟',
    'forgot_password_title': 'نسيت كلمة المرور',
    'sign_in_btn': 'تسجيل الدخول',
    'no_account_prompt': 'ليس لديك حساب؟ ',
    'no_account_sign_up':
        'لم يتم العثور على حساب، يرجى إنشاء حساب جديد',
    'sign_up': 'إنشاء حساب',

    // ── Auth – Snackbar messages ───────────────────────
    'no_account_found_email': 'لا يوجد حساب بهذا البريد الإلكتروني',
    'failed_send_code': 'فشل في إرسال الرمز',
    'invalid_code': 'رمز غير صالح',
    'failed_reset_password': 'فشل في إعادة تعيين كلمة المرور',
    'enter_verification_code_first': 'أدخل رمز التحقق أولاً',
    'phone_verified_success': 'تم التحقق من رقم الهاتف بنجاح',
    'verification_failed': 'فشل التحقق',
    'successfully_logout': 'تم تسجيل الخروج بنجاح',
    'password_change_successfully': 'تم تغيير كلمة المرور بنجاح',

    // ── API errors ─────────────────────────────────────
    'server_error': 'خطأ في الخادم',
    'request_failed': 'تعذّر تنفيذ الطلب.',
    'unknown_error': 'خطأ غير معروف',

    // ── Firebase auth errors ───────────────────────────
    'fb_email_in_use':
        'هذا البريد مستخدم بالفعل. جرّب تسجيل الدخول أو استخدم بريدًا آخر.',
    'fb_invalid_email': 'عنوان البريد غير صالح.',
    'fb_weak_password':
        'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل مع أرقام/رموز.',
    'fb_op_not_allowed': 'تسجيل البريد/كلمة المرور غير مفعّل.',
    'fb_user_disabled': 'تم تعطيل هذا الحساب.',
    'fb_user_not_found': 'لا يوجد مستخدم بهذا البريد.',
    'fb_wrong_password': 'كلمة المرور غير صحيحة.',
    'fb_too_many_requests': 'محاولات كثيرة. يرجى المحاولة لاحقًا.',
    'fb_network_failed': 'مشكلة في الاتصال بالإنترنت. تحقق وأعد المحاولة.',
    'fb_requires_recent_login': 'يرجى إعادة تسجيل الدخول قبل المتابعة.',
    'fb_invalid_verification_code': 'رمز التحقق غير صحيح.',
    'fb_session_expired': 'انتهت صلاحية جلسة التحقق. أعد المحاولة.',
    'fb_action_code_invalid': 'الرابط منتهي الصلاحية أو غير صالح.',
    'fb_account_exists_diff_credential':
        'يوجد حساب بنفس البريد بطريقة دخول مختلفة.',
    'fb_unexpected_error': 'حدث خطأ غير متوقع.',
    'fb_current_password_incorrect': 'كلمة المرور الحالية غير صحيحة.',

    // ── Auth – Sign Up ─────────────────────────────────
    'get_started': 'ابدأ الآن!',
    'full_name': 'الاسم الكامل',
    'enter_full_name': 'يرجى إدخال اسمك الكامل',
    'enter_phone': 'يرجى إدخال رقم هاتفك',
    'enter_valid_phone': 'يرجى إدخال رقم هاتف صحيح',
    'enter_a_password': 'يرجى إدخال كلمة مرور',
    'confirm_password': 'تأكيد كلمة المرور',
    'confirm_password_empty': 'يرجى تأكيد كلمة المرور',
    'passwords_no_match': 'كلمتا المرور غير متطابقتين',
    'sign_up_btn': 'إنشاء حساب',
    'have_account_prompt': 'لديك حساب بالفعل؟ ',
    'sign_in': 'تسجيل الدخول',

    // ── Auth – Start ───────────────────────────────────
    'sign_in_start': 'تسجيل الدخول',
    'sign_up_start': 'إنشاء حساب',

    // ── Email Verification ─────────────────────────────
    'verify_email': 'تحقق من بريدك الإلكتروني',
    'check_inbox': 'تحقق من صندوق الوارد',
    'verification_sent_to': 'لقد أرسلنا رابط التحقق إلى:',
    'verification_instruction':
        'انقر على الرابط في البريد الإلكتروني لتفعيل حسابك، ثم اضغط الزر أدناه.',
    'verified_btn': 'لقد تحققت من بريدي الإلكتروني',
    'resend_in': 'إعادة الإرسال بعد @seconds ث',
    'resend_btn': 'إعادة إرسال بريد التحقق',
    'back_to_sign_in': 'العودة إلى تسجيل الدخول',
    'email_sent': 'تم إرسال البريد الإلكتروني',
    'verification_resent': 'تم إرسال بريد تحقق جديد إلى @email',
    'resend_error': 'تعذر إعادة إرسال البريد. يرجى المحاولة مجددًا.',
    'not_verified': 'لم يتم التحقق بعد',
    'click_link_try_again':
        'يرجى النقر على الرابط في بريدك والمحاولة مجددًا.',

    // ── Home ──────────────────────────────────────────
    'ready_tap_mic': 'جاهز — اضغط على الميكروفون للبدء',
    'tap_to_stop': 'اضغط للإيقاف',
    'tap_to_record': 'اضغط للتسجيل',
    'play': 'تشغيل',
    'stop': 'إيقاف',
    'mic_permission_denied': 'تم رفض إذن الميكروفون',
    'recording_5s': 'جارٍ التسجيل... (٥ ثوانٍ)',
    'xiao_recording': 'جارٍ التسجيل بالجهاز (٥ ثوانٍ)...',
    'receiving_audio': 'استقبال الصوت من الجهاز... (@count مقطع)',
    'recording_failed': 'فشل التسجيل',
    'analyzing': 'جارٍ التحليل...',
    'audio_too_short': 'الصوت قصير جدًا',
    'no_server_response': 'لا يوجد رد من الخادم — هل التطبيق يعمل؟',
    'sound_not_in_categories':
        'تم اكتشاف صوت — غير موجود في قائمتك',
    'speech_no_keywords': 'تم اكتشاف كلام — لم تتطابق أي كلمات مفتاحية',
    'detected_not_active': 'تم الاكتشاف: @detected — غير موجود في قائمتك',
    'keyword_detected': 'تم اكتشاف كلمة مفتاحية',
    'sound_detected': 'تم اكتشاف صوت',
    'connected': 'متصل',
    'searching': 'جارٍ البحث...',
    'connecting_ble': 'جارٍ الاتصال...',
    'disconnected': 'منقطع',
    'not_connected': 'غير متصل',
    'wristband_ready': 'جهازك جاهز لتنبيهك',
    'tap_to_connect': 'اضغط هنا لتوصيل جهازك',
    'battery_level': 'مستوى البطارية ',
    'important_sound': 'تم اكتشاف صوت مهم',
    'detected_sound_label': 'الصوت المكتشف: @label',
    'close': 'إغلاق',
    'no_audio_to_play': 'لا يوجد صوت مسجل للتشغيل',
    'playing': '🔊 جاري التشغيل...',
    'playback_error': '❌ خطأ في التشغيل: @e',
    'stopped': '⏹️ تم إيقاف التشغيل',
    'generic_error': '❌ خطأ: @e',
    'recording_deleted': '🗑️ تم حذف الملف المسجل',
    'delete_error': '❌ خطأ في الحذف: @e',
    'alert_title': '🚨 تنبيه',
    'navigate_to_modes': 'انتقل إلى الأوضاع',

    // ── Feature card labels ────────────────────────────
    'sound_library': 'مكتبة الأصوات',
    'keywords': 'الكلمات المفتاحية',
    'speech_to_text_card': 'تحويل الصوت إلى نص',
    'text_to_speech_card': 'تحويل النص إلى صوت',
    'modes': 'الأوضاع',

    // ── Dashboard nav labels ───────────────────────────
    'nav_home': 'الرئيسية',
    'nav_contacts': 'جهات الاتصال',
    'nav_settings': 'الإعدادات',

    // ── Sound Library ──────────────────────────────────
    'search_sounds': 'ابحث عن الأصوات...',
    'all': 'الكل',
    'alerts_cat': 'التنبيهات',
    'home_cat': 'المنزل',
    'doors_cat': 'الأبواب',
    'animals_cat': 'الحيوانات',
    'weather_cat': 'الطقس',
    'phone_cat': 'الهاتف',
    'no_sounds_found': 'لم يتم العثور على أصوات',
    'sound_laughter': 'ضحك',
    'sound_applause': 'تصفيق',
    'sound_vacuum': 'مكنسة كهربائية',
    'sound_doorbell': 'جرس الباب',
    'sound_knock': 'طرق',
    'sound_dog': 'كلب',
    'sound_cat': 'قطة',
    'sound_rain': 'مطر',
    'sound_thunderstorm': 'عاصفة رعدية',
    'sound_phone_ringing': 'رنين الهاتف',

    // ── Keywords ──────────────────────────────────────
    'custom_keywords': 'كلمات مفتاحية مخصصة',
    'get_alerted_words': 'تلقَّ تنبيهات عند سماع كلمات محددة',
    'add_keyword': 'إضافة كلمة مفتاحية',
    'add_new_keyword': 'إضافة كلمة مفتاحية جديدة',
    'edit_keyword': 'تعديل الكلمة المفتاحية',
    'enter_word': 'أدخل الكلمة...',
    'alert_label': 'رسالة التنبيه (تُرسل للجهاز)...',

    // ── Emergency Contacts ─────────────────────────────
    'emergency_contacts': 'جهات الاتصال الطارئة',
    'add_contact': 'إضافة جهة اتصال',
    'add_new_contact': 'إضافة جهة اتصال جديدة',
    'edit_contact': 'تعديل جهة الاتصال',
    'name': 'الاسم',
    'phone': 'الهاتف',
    'relation': 'صلة القرابة',
    'timer': 'المؤقت',
    'priority': 'الأولوية',
    'delete_contact': 'حذف جهة الاتصال',
    'delete_contact_confirm': 'هل أنت متأكد من حذف @name؟',
    'no_contacts':
        'لا توجد جهات اتصال. اضغط على "إضافة جهة اتصال" للبدء.',
    'set_timer_before': 'تعيين المؤقت قبل الإرسال: @timer',

    // ── Speech to Text ─────────────────────────────────
    'speech_to_text_title': 'تحويل الصوت إلى نص',
    'tap_mic_start': 'اضغط على الميكروفون للبدء',
    'recording_tap_stop': 'جارٍ التسجيل... اضغط مجددًا للإيقاف',
    'transcribing': 'جارٍ النسخ...',
    'no_server_stt': 'لا يوجد رد — هل الخادم يعمل؟',
    'no_speech_detected': '[لم يتم اكتشاف كلام]',
    'detected_lang_continue': 'تم الاكتشاف: @lang — اضغط على الميكروفون للمتابعة',
    'text_label': 'النص:',
    'transcribed_placeholder': 'سيظهر النص المنسوخ هنا...',
    'simplify': 'تبسيط',
    'simplified': 'مبسط',
    'simplifying': 'جارٍ التبسيط...',
    'simplify_failed': '[فشل التبسيط — هل الخادم يعمل؟]',
    'simplify_timeout': '[انتهت مهلة التبسيط — قد يكون النموذج لا يزال يُحمَّل، حاول مجددًا]',
    'recording_failed_retry': 'فشل التسجيل — حاول مجددًا',
    'audio_too_short_hold': 'الصوت قصير جدًا — أمسك أطول',

    // ── Text to Speech ─────────────────────────────────
    'tts_home_title': 'تحويل النص إلى صوت',
    'write_speak': 'اكتب وتكلم',
    'type_convert_speech': 'اكتب نصك وحوّله إلى كلام',
    'quick_phrases': 'العبارات السريعة',
    'save_speak_phrases': 'احفظ وتحدث بعباراتك المستخدمة بكثرة',
    'type_to_speak': 'اكتب شيئًا للتحدث...',
    'generating_speech': 'جارٍ إنشاء الصوت...',
    'speaking_tap_stop': 'جارٍ التحدث... اضغط للإيقاف',
    'tap_to_listen': 'اضغط للاستماع',
    'azure_not_configured': 'Azure غير مُهيَّأ',
    'azure_not_configured_msg':
        'افتح lib/util/app_constants.dart وقم بتعيين مفتاح ومنطقة Azure.',
    'azure_reach_error':
        'تعذر الوصول إلى Azure — تحقق من مفتاحك ومنطقتك.',
    'no_phrases': 'لا توجد عبارات بعد. أضف واحدة أدناه.',
    'write_phrase': 'اكتب عبارة...',
    'delete_phrase': 'حذف العبارة',
    'delete_phrase_confirm': 'هل أنت متأكد من حذف:\n"@phrase"؟',
    'azure_tts_error': 'تعذر الوصول إلى Azure TTS.',

    // ── Settings ──────────────────────────────────────
    'settings_title': 'الإعدادات',
    'general': 'عام',
    'notifications': 'الإشعارات',
    'app_language': 'لغة التطبيق',
    'server_ip_setting': 'عنوان IP الخادم',
    'server_ip_hint': 'مثال: 172.20.10.3:5050',
    'server_ip_saved': 'تم حفظ IP الخادم. أعد تشغيل التطبيق للتطبيق.',
    'server_ip_label': 'الحالي: ',
    'support_about': 'الدعم والمعلومات',
    'help_faq': 'المساعدة / الأسئلة الشائعة',
    'about_app': 'حول التطبيق',
    'privacy_policy': 'سياسة الخصوصية',
    'log_out': 'تسجيل الخروج',
    'logout_confirm': 'هل أنت متأكد من تسجيل الخروج؟',

    // ── Language Screen ────────────────────────────────
    'select_language': 'اختر اللغة',
    'choose_language_desc': 'اختر لغتك المفضلة للتطبيق',
    'lang_restart_note': 'ستتغير اللغة فورًا.',
    'language_changed': 'تم تغيير اللغة إلى @lang',

    // ── About Screen ──────────────────────────────────
    'about_pulsehear': 'حول بلس هير',
    'version': 'الإصدار 1.0.0',
    'our_mission': 'مهمتنا',
    'mission_text':
        'صُمم بلس هير لتمكين مجتمع الصم وضعاف السمع عن طريق ترجمة الأصوات البيئية إلى تنبيهات فورية على هاتفك وسوارك الذكي. مهمتنا هي تعزيز السلامة والاستقلالية وجودة الحياة من خلال التكنولوجيا المساعدة المبتكرة.',
    'key_features': 'المميزات الرئيسية',
    'smart_sound_detection': 'اكتشاف الصوت الذكي',
    'smart_sound_desc':
        'التعرف على الأصوات البيئية بالذكاء الاصطناعي مع تنبيهات قابلة للتخصيص.',
    'keyword_recognition': 'التعرف على الكلمات المفتاحية',
    'keyword_recognition_desc':
        'تلقَّ تنبيهات عند نطق كلمات محددة بالقرب منك بالعربية أو الإنجليزية.',
    'made_with_love': 'صُنع بـ❤️ لضعاف السمع\nومجتمع الصم',
    'copyright': '© 2025 بلس هير. جميع الحقوق محفوظة.',

    // ── Help Screen ───────────────────────────────────
    'help_support': 'المساعدة والدعم',
    'contact_support': 'التواصل مع الدعم',
    'here_to_help': 'نحن هنا لمساعدتك',
    'email_support': 'الدعم عبر البريد الإلكتروني',
    'faq_title': 'الأسئلة الشائعة',
    'faq_subtitle': 'اعثر على إجابات سريعة للأسئلة الشائعة',
    'faq_q1': 'كيف أقرن سواري؟',
    'faq_a1':
        'لإقران سوارك:\n1. انتقل إلى لوحة التحكم الرئيسية.\n2. اضغط على أيقونة الاتصال في البطاقة العلوية.\n\nتأكد من تشغيل البلوتوث في هاتفك وأن السوار بالقرب منك.',
    'faq_q2': 'كيف أفعّل الأصوات؟',
    'faq_a2':
        '1. انتقل إلى لوحة التحكم واضغط على "مكتبة الأصوات"\n2. تصفح الأصوات المدربة مسبقًا (مثل: الطرق، بوق السيارة)\n3. شغّل المفتاح بجانب الصوت الذي تريد تلقي تنبيهات له.',
    'faq_q3': 'كيف أضيف كلمات مفتاحية؟',
    'faq_a3':
        '1. انتقل إلى لوحة التحكم واضغط على "الكلمات المفتاحية"\n2. اضغط على زر "إضافة كلمة مفتاحية"\n3. اكتب الكلمة التي تريد اكتشافها\n4. أضف تسمية — وهي الرسالة التي تظهر على سوارك عند اكتشاف الكلمة\n5. اختر اللغة (العربية أو الإنجليزية)\n6. احفظ وفعّل\n\nسيتم تنبيهك على هاتفك وسوارك عند اكتشاف الذكاء الاصطناعي لهذه الكلمة.',
    'faq_q4': 'لماذا لا أتلقى التنبيهات؟',
    'faq_a4':
        'تحقق من هذه الحلول الشائعة:\n\n• تحقق من أن اتصال البلوتوث نشط\n• تأكد من أن الصوت المكتشف مفعّل في مكتبة الأصوات\n• حاول إعادة تشغيل التطبيق والسوار\n\nإذا استمرت المشكلة، تواصل مع فريق الدعم.',

    // ── Privacy Screen ────────────────────────────────
    'privacy_policy_title': 'سياسة الخصوصية',
    'privacy_last_updated': 'آخر تحديث: مارس 2025',
    'privacy_s1_title': '1. المقدمة',
    'privacy_s1':
        'يلتزم بلس هير بحماية خصوصيتك. تشرح سياسة الخصوصية هذه كيفية جمع معلوماتك واستخدامها والكشف عنها وحمايتها عند استخدام تطبيقنا المحمول وخدمة السوار الذكي.',
    'privacy_s2_title': '2. المعلومات التي نجمعها',
    'privacy_s2':
        'بيانات الصوت: نعالج الصوت البيئي للكشف عن الأصوات والكلمات المفتاحية. يتم تحليل التسجيلات الصوتية في الوقت الفعلي على جهازك ولا يتم تخزينها بشكل دائم أو إرسالها إلى خوادمنا.\n\nمعلومات الجهاز والموقع: نجمع معلومات حول حالة اتصال السوار والبطارية. في حالات الطوارئ، نصل إلى موقع جهازك لإرساله إلى جهات الاتصال الطارئة الموثوقة.\n\nجهات الاتصال الطارئة: نخزن أرقام الهواتف وأسماء جهات الاتصال الطارئة التي تضيفها صراحةً إلى التطبيق.\n\nبيانات الاستخدام: نجمع بيانات مجهولة حول الميزات التي تستخدمها لتحسين خدمتنا.',
    'privacy_s3_title': '3. كيف نستخدم معلوماتك',
    'privacy_s3':
        'اكتشاف الصوت: تتم معالجة الصوت محليًا على جهازك باستخدام نماذج الذكاء الاصطناعي لتحديد الأصوات والكلمات المفتاحية.\n\nالتخصيص: تُخزَّن تفضيلات كلماتك المفتاحية وإعدادات تنبيه الصوت محليًا على جهازك.\n\nالاستجابة للطوارئ: إذا تم تشغيل تنبيه حرج ولم يتم إلغاؤه خلال الوقت المحدد، نستخدم بيانات موقعك لإرسال رسالة تلقائية إلى جهات الاتصال الطارئة.\n\nتحسين الخدمة: تساعدنا إحصاءات الاستخدام المجهولة على تحسين دقة الاكتشاف وتجربة المستخدم.',
    'privacy_s4_title': '4. أمان البيانات',
    'privacy_s4':
        'نطبق معايير أمان صناعية لحماية بياناتك:\n\n• تتم معالجة الصوت على الجهاز في الوقت الفعلي\n• كلماتك المفتاحية المخصصة وجهات الاتصال الطارئة مشفرة ومخزنة محليًا\n• اتصال البلوتوث مع السوار مشفر\n• لا نشارك بياناتك الشخصية مع أطراف ثالثة لأغراض إعلانية',
    'privacy_s5_title': '5. الاحتفاظ بالبيانات',
    'privacy_s5':
        'تتم معالجة التسجيلات الصوتية في الوقت الفعلي وتجاهلها فورًا. تُخزَّن كلماتك المفتاحية وإعداداتك وجهات الاتصال الطارئة على جهازك حتى تحذفها. يمكنك مسح جميع بياناتك في أي وقت من خلال إعدادات التطبيق.',
    'privacy_s9_title': '6. التغييرات على هذه السياسة',
    'privacy_s9':
        'قد نحدّث سياسة الخصوصية هذه من وقت لآخر. سنخطرك بأي تغييرات عن طريق نشر سياسة الخصوصية الجديدة على هذه الصفحة وتحديث تاريخ "آخر تحديث".',
    'privacy_s10_title': '7. اتصل بنا',
    'privacy_s10':
        'إذا كانت لديك أسئلة حول سياسة الخصوصية هذه، يرجى التواصل معنا على:\n\npulsehear@outlook.com',
    'privacy_footer':
        'خصوصيتك أولويتنا. تتم معالجة الصوت على جهازك.',

    // ── Profile Screen ─────────────────────────────────
    'profile': 'الملف الشخصي',
    'not_logged_in': 'غير مسجل الدخول',
    'edit_personal_info': 'تعديل المعلومات الشخصية',
    'change_password': 'تغيير كلمة المرور',
    'accessibility_prefs': 'تفضيلات إمكانية الوصول',
  },
};
