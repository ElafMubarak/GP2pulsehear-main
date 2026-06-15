import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/emergencycontacts/controllers/contact_controller.dart';
import 'package:pulse_hear/features/emergencycontacts/models/contact_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shared iOS-style glassmorphism popup helper
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showIosStyleMenu({
  required BuildContext anchorContext,
  required List<String> options,
  required String current,
  required ValueChanged<String> onSelected,
}) async {
  final RenderBox button = anchorContext.findRenderObject() as RenderBox;
  final RenderBox overlay =
      Overlay.of(anchorContext).context.findRenderObject() as RenderBox;
  final RelativeRect position = RelativeRect.fromRect(
    Rect.fromPoints(
      button.localToGlobal(Offset.zero, ancestor: overlay),
      button.localToGlobal(button.size.bottomRight(Offset.zero),
          ancestor: overlay),
    ),
    Offset.zero & overlay.size,
  );

  await showMenu<String>(
    context: anchorContext,
    position: position,
    elevation: 0,
    color: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    items: [
      PopupMenuItem<String>(
        enabled: false,
        padding: EdgeInsets.zero,
        child: _IosMenuCard(
          options: options,
          current: current,
          onSelected: (val) {
            Navigator.pop(anchorContext, val);
            onSelected(val);
          },
        ),
      ),
    ],
  );
}

class _IosMenuCard extends StatelessWidget {
  final List<String> options;
  final String current;
  final ValueChanged<String> onSelected;

  const _IosMenuCard({
    required this.options,
    required this.current,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 200,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 24,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.asMap().entries.map((entry) {
              final isLast = entry.key == options.length - 1;
              final opt = entry.value;
              final isSelected = opt == current;
              return Column(
                children: [
                  InkWell(
                    onTap: () => onSelected(opt),
                    splashColor: Colors.grey.shade200,
                    highlightColor: Colors.grey.shade100,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 13),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            opt,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? const Color(0xFF4F4D78)
                                  : Colors.black87,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_rounded,
                                size: 16, color: Color(0xFF4F4D78)),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      color: Colors.grey.shade300,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Unified dropdown field widget
// ─────────────────────────────────────────────────────────────────────────────

class IosDropdownField extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelected;
  final bool showLabel;

  const IosDropdownField({
    Key? key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.showLabel = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (ctx) => GestureDetector(
        onTap: () => showIosStyleMenu(
          anchorContext: ctx,
          options: options,
          current: value,
          onSelected: onSelected,
        ),
        child: showLabel ? _cardRow() : _dialogPill(),
      ),
    );
  }

  Widget _cardRow() {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 10, color: Colors.grey.shade600)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
              const SizedBox(width: 2),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 13, color: Colors.black54),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dialogPill() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 13, color: Colors.grey.shade500)),
          const Spacer(),
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF38385A))),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down_rounded,
              size: 16, color: Colors.black45),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Screen
// ─────────────────────────────────────────────────────────────────────────────

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {

  static const List<String> _timerOptions = [
    '1 min',
    '3 min',
    '5 min',
    '10 min',
  ];

  static const List<String> _priorityOptions = ['1', '2', '3', '4', '5'];

  static const List<String> _countryCodeOptions = [
    '+966', // SA
    '+971', // AE
    '+965', // KW
    '+974', // QA
    '+968', // OM
    '+973', // BH
    '+962', // JO
    '+20',  // EG
    '+1',   // US/CA
    '+44',  // UK
    '+49',  // DE
    '+33',  // FR
    '+91',  // IN
    '+86',  // CN
    '+81',  // JP
  ];

  late final ContactController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<ContactController>();
  }

  void _showAddOrEditDialog(BuildContext context,
      {ContactModel? contactToEdit}) {
    final isEditing = contactToEdit != null;

    // For edit mode: try to extract stored country code from the phone number.
    String selectedCountryCode = '+966';
    String initialLocalPhone = isEditing ? contactToEdit.phone : '';
    if (isEditing && initialLocalPhone.startsWith('+')) {
      final sorted = List.of(_countryCodeOptions)
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final cc in sorted) {
        if (initialLocalPhone.startsWith(cc)) {
          selectedCountryCode = cc;
          initialLocalPhone = initialLocalPhone.substring(cc.length);
          break;
        }
      }
    }

    final nameCtrl =
        TextEditingController(text: isEditing ? contactToEdit.name : '');
    final phoneCtrl = TextEditingController(text: initialLocalPhone);
    final emailCtrl =
        TextEditingController(text: isEditing ? contactToEdit.email : '');
    final relationCtrl =
        TextEditingController(text: isEditing ? contactToEdit.relation : '');
    String selectedTimer = isEditing ? contactToEdit.timer : '5 min';
    String selectedPriority =
        isEditing ? contactToEdit.priority.toString() : '1';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isEditing ? 'edit_contact'.tr : 'add_new_contact'.tr,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF191834),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogTextField(nameCtrl, 'name'.tr),
              const SizedBox(height: 12),
              // Phone row: country code picker + local number
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Builder(
                    builder: (btnCtx) => GestureDetector(
                      onTap: () => showIosStyleMenu(
                        anchorContext: btnCtx,
                        options: _countryCodeOptions,
                        current: selectedCountryCode,
                        onSelected: (val) =>
                            setDialogState(() => selectedCountryCode = val),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 13),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selectedCountryCode,
                              style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF191834)),
                            ),
                            const SizedBox(width: 3),
                            Icon(Icons.keyboard_arrow_down_rounded,
                                size: 15, color: Colors.grey.shade600),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildDialogTextField(phoneCtrl, 'phone'.tr,
                        isPhone: true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildDialogTextField(emailCtrl, 'Email *', isEmail: true, isRequired: true),
              const SizedBox(height: 12),
              _buildDialogTextField(relationCtrl, 'relation'.tr),
              const SizedBox(height: 12),
              IosDropdownField(
                icon: Icons.timer,
                label: 'timer'.tr,
                value: selectedTimer,
                options: _timerOptions,
                showLabel: false,
                onSelected: (val) =>
                    setDialogState(() => selectedTimer = val),
              ),
              const SizedBox(height: 12),
              IosDropdownField(
                icon: Icons.flag_rounded,
                label: 'priority'.tr,
                value: selectedPriority,
                options: _priorityOptions,
                showLabel: false,
                onSelected: (val) =>
                    setDialogState(() => selectedPriority = val),
              ),
            ],
          ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('cancel'.tr,
                  style: GoogleFonts.poppins(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F4D78),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                var localPhone = phoneCtrl.text.trim();
                final email = emailCtrl.text.trim();
                final emailValid = email.isNotEmpty && email.contains('@') && email.contains('.');
                if (name.isEmpty || localPhone.isEmpty || !emailValid) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(
                        name.isEmpty
                            ? 'Please enter a name'
                            : localPhone.isEmpty
                                ? 'Please enter a phone number'
                                : email.isEmpty
                                    ? 'Email is required'
                                    : 'Please enter a valid email address',
                        style: GoogleFonts.poppins(fontSize: 13),
                      ),
                      backgroundColor: const Color(0xFF4F4D78),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      margin: const EdgeInsets.all(16),
                    ),
                  );
                  return;
                }
                // Strip leading 0 from local number (e.g. 0557… → 557…)
                if (localPhone.startsWith('0')) {
                  localPhone = localPhone.substring(1);
                }
                final fullPhone = '$selectedCountryCode$localPhone';
                Navigator.pop(ctx);
                final priority = int.tryParse(selectedPriority) ?? 1;
                if (isEditing) {
                  _controller.updateContact(contactToEdit.copyWith(
                    name: name,
                    phone: fullPhone,
                    email: emailCtrl.text.trim(),
                    relation: relationCtrl.text.trim(),
                    timer: selectedTimer,
                    priority: priority,
                  ));
                } else {
                  _controller.addContact(
                    name: name,
                    phone: fullPhone,
                    email: emailCtrl.text.trim(),
                    relation: relationCtrl.text.trim(),
                    timer: selectedTimer,
                    priority: priority,
                  );
                }
              },
              child: Text('save'.tr,
                  style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, ContactModel contact) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        elevation: 10,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_outline,
                  color: Colors.red, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'delete_contact'.tr,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: const Color(0xFF191834),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'delete_contact_confirm'.trParams({'name': contact.name}),
          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black87),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('cancel'.tr,
                style: GoogleFonts.poppins(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                    fontSize: 15)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _controller.deleteContact(contact.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('delete'.tr,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191834),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          'emergency_contacts'.tr,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4F4D78),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _controller.searchController,
                onChanged: _controller.filterContacts,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: const Color(0xFF191834),
                ),
                decoration: InputDecoration(
                  hintText: 'search'.tr,
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  suffixIcon: Icon(Icons.search,
                      color: Colors.grey.shade600, size: 22),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          // Add Contact Button
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: GestureDetector(
              onTap: () => _showAddOrEditDialog(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E5EF),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add,
                        color: Color(0xFF191834), size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'add_contact'.tr,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF191834),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Contacts List
          Expanded(
            child: Obx(() {
              if (_controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              // Error state — shown inline so the user sees it even after
              // switching tabs (the snackbar was fired before they arrived).
              if (_controller.loadError.value.isNotEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded,
                            size: 52, color: Colors.red.shade300),
                        const SizedBox(height: 16),
                        Text(
                          _controller.loadError.value,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                              fontSize: 14, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _controller.loadContacts,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text('Retry',
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F4D78),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final contacts = _controller.filteredContacts;
              if (contacts.isEmpty) {
                return Center(
                  child: Text(
                    'no_contacts'.tr,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: Colors.grey, fontSize: 14),
                  ),
                );
              }
              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                itemCount: contacts.length,
                itemBuilder: (context, index) =>
                    _buildContactCard(context, contacts[index]),
              );
            }),
          ),
        ],
      ),
    );
  }

  // Priority badge colour: P1=red, P2=orange, P3=blue, P4+=grey
  Color _priorityColor(int p) {
    switch (p) {
      case 1:
        return const Color(0xFFB71C1C);
      case 2:
        return const Color(0xFFE65100);
      case 3:
        return const Color(0xFF1565C0);
      default:
        return Colors.grey.shade600;
    }
  }

  Widget _buildContactCard(BuildContext context, ContactModel contact) {
    final priColor = _priorityColor(contact.priority);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: contact.priority == 1
            ? Border.all(color: const Color(0xFFB71C1C).withValues(alpha: 0.25), width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile icon + priority badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.person,
                    color: Color(0xFF191834), size: 30),
              ),
              Positioned(
                top: -6,
                right: -6,
                child: Builder(
                  builder: (ctx) => GestureDetector(
                    onTap: () => showIosStyleMenu(
                      anchorContext: ctx,
                      options: _priorityOptions,
                      current: contact.priority.toString(),
                      onSelected: (val) {
                        final p = int.tryParse(val) ?? 1;
                        _controller
                            .updateContact(contact.copyWith(priority: p));
                      },
                    ),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: priColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${contact.priority}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 15),

          // Contact Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoField(contact.name, isLarge: true),
                const SizedBox(height: 8),
                _buildInfoField(contact.phone),
                const SizedBox(height: 8),
                _buildInfoField(contact.relation),
                const SizedBox(height: 8),

                // Timer Button
                Builder(
                  builder: (ctx) => GestureDetector(
                    onTap: () => showIosStyleMenu(
                      anchorContext: ctx,
                      options: _timerOptions,
                      current: contact.timer,
                      onSelected: (val) {
                        _controller.updateContact(contact.copyWith(timer: val));
                      },
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'set_timer_before'.trParams({'timer': contact.timer}),
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                          Icon(Icons.keyboard_arrow_down,
                              size: 18, color: Colors.grey.shade600),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Action Buttons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => _showAddOrEditDialog(context,
                          contactToEdit: contact),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.edit_outlined,
                            color: Colors.grey.shade600, size: 18),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showDeleteDialog(context, contact),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.delete_outline,
                            color: Colors.red, size: 18),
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
  }

  Widget _buildDialogTextField(TextEditingController controller, String hint,
      {bool isPhone = false, bool isEmail = false, bool isRequired = false}) {
    return TextField(
      controller: controller,
      keyboardType: isPhone
          ? TextInputType.phone
          : isEmail
              ? TextInputType.emailAddress
              : TextInputType.text,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: isRequired
              ? const BorderSide(color: Color(0xFF4F4D78), width: 1.5)
              : BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        suffixIcon: isRequired
            ? Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text('*',
                    style: GoogleFonts.poppins(
                        color: Colors.red, fontSize: 16)),
              )
            : null,
        suffixIconConstraints:
            isRequired ? const BoxConstraints(minWidth: 24) : null,
      ),
      style: GoogleFonts.poppins(fontSize: 13),
    );
  }

  Widget _buildInfoField(String text, {bool isLarge = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: isLarge ? 14 : 12,
          fontWeight: isLarge ? FontWeight.w600 : FontWeight.w400,
          color: const Color(0xFF191834),
        ),
      ),
    );
  }
}
