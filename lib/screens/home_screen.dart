import 'package:flutter/material.dart';
import '../services/inventory_service.dart';
import '../services/firebase_service.dart';
import 'spaces_screen.dart';
import 'history_screen.dart';
import 'scanner_screen.dart';
import 'notifications_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  bool _isShelterAdmin(dynamic currentUser) {
    return currentUser.isAdmin == true;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        final currentUser = service.currentUser;
        final isDark = service.isDarkMode;
        final notifCount = service.notifications.length;

        final bg = isDark ? const Color(0xFF171717) : Colors.white;
        final cardBg = isDark ? const Color(0xFF242424) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Padding(
              padding: const EdgeInsets.only(left: 4.0),
              child: Image.asset(
                'assets/pawentory_typography_logo.png',
                height: 32,
                fit: BoxFit.contain,
              ),
            ),
            actions: [
              IconButton(
                icon: Badge(
                  isLabelVisible: notifCount > 0,
                  label: Text('$notifCount'),
                  child: Icon(
                    Icons.notifications_outlined,
                    color: isDark ? Colors.white : const Color(0xFF483D8B),
                  ),
                ),
                tooltip: service.tr('notifications'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showSettingsDialog(context),
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF483D8B).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        currentUser.role == UserRole.staff
                            ? Icons.badge
                            : Icons.volunteer_activism,
                        size: 18,
                        color: const Color(0xFF483D8B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${currentUser.shelterName} • ${currentUser.name} (${currentUser.roleLabel})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF483D8B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    service.tr('main_menu'),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      children: [
                        _buildActionCard(
                          context,
                          icon: Icons.qr_code_scanner,
                          label: service.tr('scan_item'),
                          cardBg: cardBg,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ScannerScreen()),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          icon: Icons.backpack_outlined,
                          label: service.tr('spaces'),
                          cardBg: cardBg,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const SpacesScreen()),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          icon: Icons.history,
                          label: service.tr('history'),
                          cardBg: cardBg,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const HistoryScreen()),
                            );
                          },
                        ),
                        _buildActionCard(
                          context,
                          icon: Icons.settings_outlined,
                          label: service.tr('settings'),
                          cardBg: cardBg,
                          onTap: () {
                            _showSettingsDialog(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionCard(
      BuildContext context, {
        required IconData icon,
        required String label,
        required Color cardBg,
        required VoidCallback onTap,
      }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF483D8B).withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(16),
          color: cardBg,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: const Color(0xFF483D8B)),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF483D8B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    final service = InventoryService();
    final currentUser = service.currentUser;
    final isStaff = currentUser.role == UserRole.staff;
    final isAdmin = _isShelterAdmin(currentUser);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final volunteers = service.registeredVolunteers;
          final isDark = service.isDarkMode;

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF242424) : Colors.white,
            title: Text(
              isStaff ? 'Settings & Admin Controls' : service.tr('settings'),
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    title: Text(
                      service.tr('dark_mode'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    value: isDark,
                    onChanged: (val) {
                      service.toggleDarkMode();
                      setDialogState(() {});
                    },
                    secondary: const Icon(Icons.dark_mode_outlined, color: Color(0xFF483D8B)),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Divider(height: 16),

                  Text(
                    service.tr('language'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButton<String>(
                    value: service.selectedLanguage,
                    isExpanded: true,
                    dropdownColor: isDark ? const Color(0xFF242424) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    items: const [
                      DropdownMenuItem(value: 'English', child: Text('English')),
                      DropdownMenuItem(value: 'Bahasa Melayu', child: Text('Bahasa Melayu')),
                      DropdownMenuItem(value: '简体中文', child: Text('简体中文')),
                      DropdownMenuItem(value: 'தமிழ்', child: Text('தமிழ்')),
                    ],
                    onChanged: (lang) {
                      if (lang != null) {
                        service.setLanguage(lang);
                        setDialogState(() {});
                      }
                    },
                  ),
                  const Divider(height: 24),

                  if (isStaff) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          service.tr('volunteer_roster'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF483D8B),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.person_add, color: Color(0xFF483D8B), size: 20),
                          tooltip: 'Add Volunteer to Roster',
                          onPressed: () {
                            _showAddVolunteerDialog(context, service, setDialogState);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Column(
                      children: volunteers
                          .map(
                            (vol) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.volunteer_activism,
                            size: 18,
                            color: Color(0xFF483D8B),
                          ),
                          title: Text(
                            vol,
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            onPressed: () {
                              service.removeVolunteer(vol);
                              setDialogState(() {});
                            },
                          ),
                        ),
                      )
                          .toList(),
                    ),

                    if (isAdmin) ...[
                      const Divider(height: 24),
                      const Text(
                        'Shelter Staff Management',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF483D8B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.person_add_alt_1,
                          size: 20,
                          color: Color(0xFF483D8B),
                        ),
                        title: Text(
                          'Add Staff to Shelter',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        subtitle: Text(
                          'Shelter: ${currentUser.shelterName}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        onTap: () {
                          showAddStaffDialog(
                            context,
                            shelterId: currentUser.shelterId,
                            shelterName: currentUser.shelterName,
                          );
                        },
                      ),
                    ],
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                        );
                      },
                      icon: const Icon(Icons.logout, color: Colors.white, size: 18),
                      label: Text(
                        service.tr('log_out'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[700],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(service.tr('close')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddVolunteerDialog(
      BuildContext context,
      InventoryService service,
      StateSetter parentSetState,
      ) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(service.tr('volunteer_roster')),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Volunteer Name (e.g. Emily)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(service.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                service.addVolunteer(controller.text.trim());
                parentSetState(() {});
                Navigator.pop(context);
              }
            },
            child: Text(service.tr('add')),
          ),
        ],
      ),
    );
  }
}

Future<void> showAddStaffDialog(
    BuildContext context, {
      required String shelterId,
      required String shelterName,
    }) async {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController(text: '123');
  bool isSaving = false;

  await showDialog(
    context: context,
    barrierDismissible: !isSaving,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Add Shelter Staff'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Staff Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Staff Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(labelText: 'Initial Password'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: isSaving
                ? null
                : () async {
              final name = nameController.text.trim();
              final email = emailController.text.trim();
              final pwd = passwordController.text.trim();

              if (name.isEmpty || email.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter both staff name and email.')),
                );
                return;
              }

              setDialogState(() => isSaving = true);
              try {
                await FirebaseService().addShelterStaff(
                  shelterId: shelterId,
                  shelterName: shelterName,
                  staffName: name,
                  staffEmail: email,
                  password: pwd,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added $name to $shelterName.')),
                  );
                }
              } catch (e) {
                setDialogState(() => isSaving = false);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                    ),
                  );
                }
              }
            },
            child: isSaving
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text('Add'),
          ),
        ],
      ),
    ),
  );

  nameController.dispose();
  emailController.dispose();
  passwordController.dispose();
}