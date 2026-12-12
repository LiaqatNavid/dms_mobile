import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiService = ApiService();
  final _urlController = TextEditingController();

  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _urlController.text = _apiService.currentBaseUrl;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final res = await _apiService.testConnection(_urlController.text.trim());

    setState(() {
      _isTesting = false;
      _testSuccess = res['success'] == true;
      _testResult = res['success'] == true
          ? "Connected! ${res['message']} (${res['company']})"
          : "Connection Failed: ${res['message']}";
    });
  }

  void _saveUrl() async {
    await _apiService.setBaseUrl(_urlController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Server settings saved successfully!"), backgroundColor: Colors.green),
      );
    }
  }

  void _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Log Out"),
        content: const Text("Are you sure you want to log out from this device?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Log Out"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _apiService.logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _apiService.currentUser;
    final company = _apiService.companyInfo;

    return Scaffold(
      appBar: AppBar(
        title: const Text("App & Server Settings", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.12),
                      child: Text(
                        user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? "Logged In User",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                          ),
                          const SizedBox(height: 2),
                          Text("Role: ${user?.roleName ?? 'Salesman'}", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                          Text("Company: ${company?['name'] ?? 'Prime FMCG'}", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified_user, color: Colors.green, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  "Software Login Access: Active (Web Portal)",
                                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Server Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.link, color: AppTheme.primaryPurple, size: 20),
                        SizedBox(width: 8),
                        Text("Software Address & Link Configuration", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Set the address/link of the software server. For remote order booking, enter your public IP, dynamic DNS domain, or cloud endpoint. When connected to local Wi-Fi, enter your LAN IP.",
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _urlController,
                      decoration: const InputDecoration(
                        labelText: "API Server Base URL",
                        prefixIcon: Icon(Icons.link),
                        hintText: "https://dms.liaqatnavid.com/api",
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.cloud_done, size: 14),
                          label: const Text("Production (dms.liaqatnavid.com)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => setState(() => _urlController.text = "https://dms.liaqatnavid.com/api"),
                        ),
                        ActionChip(
                          label: const Text("LAN IP (192.168.1.250)", style: TextStyle(fontSize: 11)),
                          onPressed: () => setState(() => _urlController.text = "http://192.168.1.250:8080/dms/api"),
                        ),
                        ActionChip(
                          label: const Text("Localhost", style: TextStyle(fontSize: 11)),
                          onPressed: () => setState(() => _urlController.text = "http://localhost:8080/dms/api"),
                        ),
                        ActionChip(
                          label: const Text("Emulator (10.0.2.2)", style: TextStyle(fontSize: 11)),
                          onPressed: () => setState(() => _urlController.text = "http://10.0.2.2:8080/dms/api"),
                        ),
                      ],
                    ),
                    if (_testResult != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _testSuccess ? Colors.green.shade50 : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _testSuccess ? Colors.green.shade300 : Colors.red.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(_testSuccess ? Icons.check_circle : Icons.error, color: _testSuccess ? Colors.green : Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _testResult!,
                                style: TextStyle(fontSize: 12, color: _testSuccess ? Colors.green.shade900 : Colors.red.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.primaryPurple),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _isTesting ? null : _testConnection,
                            child: _isTesting
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text("Test Connection", style: TextStyle(color: AppTheme.primaryPurple, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryPurple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _saveUrl,
                            child: const Text("Save URL", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // About Application Card
            Card(
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("About Order Booking App", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Divider(height: 16),
                    Text("App Version: 1.0.0 (Release Build)", style: TextStyle(fontSize: 12, color: AppTheme.textDark)),
                    SizedBox(height: 4),
                    Text("Platform: Flutter Android Native Client", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    SizedBox(height: 4),
                    Text("Engine: CodeIgniter 4 Enterprise DMS Gateway", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Logout Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text("Log Out from Application", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                onPressed: _handleLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
