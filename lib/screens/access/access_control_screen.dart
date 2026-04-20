import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../services/garage_service.dart';
import '../../models/garage_user.dart';

final usersProvider = StreamProvider<List<GarageUser>>((ref) {
  // MOCK DATA FOR UI TESTING
  return Stream.value([
    GarageUser(uid: '1', name: 'Admin Owner', email: 'admin@garage.com', rfid: 'AB:CD:EF:12', role: 'owner'),
    GarageUser(uid: '2', name: 'John Doe', email: 'john@garage.com', rfid: '22:33:44:55', role: 'member'),
  ]);
});

class AccessControlScreen extends ConsumerStatefulWidget {
  const AccessControlScreen({super.key});

  @override
  ConsumerState<AccessControlScreen> createState() =>
      _AccessControlScreenState();
}

class _AccessControlScreenState extends ConsumerState<AccessControlScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Access Control',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => _showAddUserSheet(context),
            child: Text(
              '+ Add',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.accentCyan,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.primaryButton,
          borderRadius: BorderRadius.circular(14),
        ),
        child: IconButton(
          icon: const Icon(Icons.add, color: AppColors.primaryButtonText),
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showAddUserSheet(context);
          },
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.spaceGrotesk(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search users or RFID...',
                  hintStyle: GoogleFonts.spaceGrotesk(
                    color: AppColors.textMuted,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textMuted, size: 20),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // User count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: usersAsync.when(
              data: (users) {
                final owners = users.where((u) => u.isOwner).length;
                final total = users.length;
                return Text(
                  '${total} USER${total != 1 ? 'S' : ''} · $owners OWNER${owners != 1 ? 'S' : ''}',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 10,
                    color: AppColors.textMuted,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),

          const SizedBox(height: 12),

          // User list
          Expanded(
            child: usersAsync.when(
              loading: () => const Center(
                child:
                    CircularProgressIndicator(color: AppColors.textPrimary),
              ),
              error: (e, _) => _buildError(e.toString()),
              data: (users) {
                final filtered = _searchQuery.isEmpty
                    ? users
                    : users.where((u) {
                        return u.name.toLowerCase().contains(_searchQuery) ||
                            u.email.toLowerCase().contains(_searchQuery) ||
                            u.rfid.toLowerCase().contains(_searchQuery);
                      }).toList();

                if (filtered.isEmpty) {
                  return _buildEmpty();
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return _UserTile(
                      user: filtered[index],
                      onAction: (action) =>
                          _handleUserAction(action, filtered[index]),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people_outline_rounded,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            'No users found',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add users to manage access',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.dangerTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                color: AppColors.danger, size: 40),
            const SizedBox(height: 16),
            Text(
              error,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _handleUserAction(String action, GarageUser user) {
    final garageService = ref.read(garageServiceProvider);

    switch (action) {
      case 'edit_rfid':
        _showEditRfidDialog(user);
        break;
      case 'change_role':
        final newRole = user.isOwner ? 'member' : 'owner';
        garageService.updateUser(user.uid, {'role': newRole});
        break;
      case 'remove':
        _showRemoveConfirmation(user);
        break;
    }
  }

  void _showEditRfidDialog(GarageUser user) {
    final controller = TextEditingController(text: user.rfid);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          title: Text(
            'Edit RFID',
            style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter RFID UID',
              hintStyle:
                  GoogleFonts.spaceGrotesk(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                ref
                    .read(garageServiceProvider)
                    .updateUser(user.uid, {'rfid': controller.text.trim()});
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryButton,
                foregroundColor: AppColors.primaryButtonText,
              ),
              child: Text('Save',
                  style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );

    // Dispose controller when dialog is closed
    controller.addListener(() {});
  }

  void _showRemoveConfirmation(GarageUser user) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          title: Text(
            'Remove User',
            style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w700,
              color: AppColors.danger,
            ),
          ),
          content: Text(
            'Are you sure you want to remove ${user.name}? This cannot be undone.',
            style: GoogleFonts.spaceGrotesk(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(garageServiceProvider).removeUser(user.uid);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.textPrimary,
              ),
              child: Text('Remove',
                  style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  void _showAddUserSheet(BuildContext context) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final rfidController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Add New User',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),

              // Name field
              TextField(
                controller: nameController,
                style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Full Name',
                  hintStyle:
                      GoogleFonts.spaceGrotesk(color: AppColors.textMuted),
                  prefixIcon: const Icon(Icons.person_outline_rounded,
                      color: AppColors.textMuted, size: 20),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Email field
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Email',
                  hintStyle:
                      GoogleFonts.spaceGrotesk(color: AppColors.textMuted),
                  prefixIcon: const Icon(Icons.email_outlined,
                      color: AppColors.textMuted, size: 20),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // RFID field
              TextField(
                controller: rfidController,
                style: GoogleFonts.spaceGrotesk(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'RFID UID (optional)',
                  hintStyle:
                      GoogleFonts.spaceGrotesk(color: AppColors.textMuted),
                  prefixIcon: const Icon(Icons.nfc_rounded,
                      color: AppColors.textMuted, size: 20),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Info box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cyanTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.accentCyan.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppColors.accentCyan, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tap a new card on the physical scanner to auto-fill the UID',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 12,
                          color: AppColors.accentCyan,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Submit button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    if (nameController.text.trim().isEmpty ||
                        emailController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Name and email are required',
                            style: GoogleFonts.spaceGrotesk(
                                color: AppColors.textPrimary),
                          ),
                          backgroundColor: AppColors.danger.withOpacity(0.3),
                        ),
                      );
                      return;
                    }

                    final uid = DateTime.now().millisecondsSinceEpoch.toString();
                    final newUser = GarageUser(
                      uid: uid,
                      name: nameController.text.trim(),
                      email: emailController.text.trim(),
                      rfid: rfidController.text.trim(),
                      role: 'member',
                      addedAt: DateTime.now().millisecondsSinceEpoch,
                    );

                    ref.read(garageServiceProvider).addUser(newUser);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryButton,
                    foregroundColor: AppColors.primaryButtonText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Add User',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Cancel button
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  final GarageUser user;
  final Function(String) onAction;

  const _UserTile({required this.user, required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: user.isOwner
                    ? AppColors.textPrimary
                    : AppColors.navBorder,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  user.initials,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: user.isOwner
                        ? AppColors.primaryButtonText
                        : AppColors.textFaint,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      // Role badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: user.isOwner
                              ? AppColors.warningTint
                              : AppColors.cyanTint,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: user.isOwner
                                ? AppColors.warning.withOpacity(0.3)
                                : AppColors.accentCyan.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          user.isOwner ? 'OWNER' : 'MEMBER',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: user.isOwner
                                ? AppColors.warning
                                : AppColors.accentCyan,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      if (user.rfid.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          '📶 ',
                          style: const TextStyle(fontSize: 10),
                        ),
                        Text(
                          user.rfid,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Overflow menu
            IconButton(
              icon: const Icon(Icons.more_horiz_rounded,
                  color: AppColors.textSecondary, size: 20),
              onPressed: () => _showActionSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                user.name,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.nfc_rounded,
                    color: AppColors.textSecondary),
                title: Text('Edit RFID',
                    style:
                        GoogleFonts.spaceGrotesk(color: AppColors.textPrimary)),
                onTap: () {
                  Navigator.pop(context);
                  onAction('edit_rfid');
                },
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz_rounded,
                    color: AppColors.textSecondary),
                title: Text('Change Role',
                    style:
                        GoogleFonts.spaceGrotesk(color: AppColors.textPrimary)),
                subtitle: Text(
                  user.isOwner ? 'Switch to Member' : 'Switch to Owner',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 12, color: AppColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(context);
                  onAction('change_role');
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: Text('Remove User',
                    style: GoogleFonts.spaceGrotesk(color: AppColors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  onAction('remove');
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
