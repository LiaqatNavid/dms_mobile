import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? initialErrorMessage;

  const LoginScreen({super.key, this.initialErrorMessage});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _apiService = ApiService();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialErrorMessage != null) {
      _errorMessage = widget.initialErrorMessage;
    }
    _checkExistingSession();
  }

  void _checkExistingSession() async {
    if (_apiService.isAuthenticated) {
      // Check live access status: if closed from Web Portal, refuse access
      final check = await _apiService.checkAccess();
      if (check['access_closed'] == true) {
        if (mounted) {
          setState(() {
            _errorMessage = "Grant Software Login Access (For Order Views & App Access) is Closed from Web Portal. Please contact Administrator.";
          });
        }
        return;
      }
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res = await _apiService.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    setState(() => _isLoading = false);

    if (res['success'] == true) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } else {
      final bool isClosed = res['access_closed'] == true;
      setState(() {
        _errorMessage = res['message'] ?? 'Login failed. Please check credentials.';
      });

      // If Grant Software Login Access was closed from Web Portal, show alert popup
      if (isClosed && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.gpp_bad, color: Colors.red, size: 28),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Software Login Closed",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Text(
                    "Grant Software Login Access (For Order Views & App Access) is Closed from Web Portal.",
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Your account is restricted from logging into the mobile application.\n\nTo regain access, please contact your System Administrator to enable 'Grant Software Login Access' in the DMS Web Portal under Employee Directory.",
                  style: TextStyle(fontSize: 13, height: 1.4, color: AppTheme.textDark),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx),
                child: const Text("I Understand"),
              ),
            ],
          ),
        );
      }
    }
  }

  // Setting Menu for Software Address / Server URL (Link)
  void _showServerSettingsDialog() async {
    final currentUrl = await _apiService.getBaseUrl();
    final urlController = TextEditingController(text: currentUrl);
    bool testing = false;
    String? testResult;
    bool testSuccess = false;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.dns, color: AppTheme.primaryPurple),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Software Address & Link Menu",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Set the address/link of the DMS software server for remote order booking and synchronization:",
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: urlController,
                  decoration: const InputDecoration(
                    labelText: "Software Server Link (URL)",
                    hintText: "https://dms.liaqatnavid.com/api",
                    prefixIcon: Icon(Icons.link, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                const Text("Quick Presets:", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.cloud_done, size: 14),
                      label: const Text("Production (dms.liaqatnavid.com)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      onPressed: () => setDialogState(() => urlController.text = "https://dms.liaqatnavid.com/api"),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.wifi, size: 14),
                      label: const Text("LAN IP (Office)", style: TextStyle(fontSize: 11)),
                      onPressed: () => setDialogState(() => urlController.text = "http://192.168.1.250:8080/dms/api"),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.computer, size: 14),
                      label: const Text("Localhost", style: TextStyle(fontSize: 11)),
                      onPressed: () => setDialogState(() => urlController.text = "http://localhost:8080/dms/api"),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.phone_android, size: 14),
                      label: const Text("Emulator", style: TextStyle(fontSize: 11)),
                      onPressed: () => setDialogState(() => urlController.text = "http://10.0.2.2:8080/dms/api"),
                    ),
                  ],
                ),
                if (testResult != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: testSuccess ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: testSuccess ? Colors.green.shade300 : Colors.red.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(testSuccess ? Icons.check_circle : Icons.error, color: testSuccess ? Colors.green : Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            testResult!,
                            style: TextStyle(fontSize: 12, color: testSuccess ? Colors.green.shade900 : Colors.red.shade900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        testResult = "Pinging software address...";
                      });
                      final ping = await _apiService.testConnection(urlController.text.trim());
                      setDialogState(() {
                        testing = false;
                        testSuccess = ping['success'] == true;
                        testResult = ping['success'] == true
                            ? "Connected! ${ping['company']}"
                            : "Failed: ${ping['message']}";
                      });
                    },
              child: testing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("Test Ping"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryPurple, foregroundColor: Colors.white),
              onPressed: () async {
                await _apiService.setBaseUrl(urlController.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Software server address saved!"), backgroundColor: Colors.green),
                  );
                }
              },
              child: const Text("Save & Apply"),
            ),
          ],
        ),
      ),
    );
  }

  // Forgot Password Dialog
  void _showForgotPasswordDialog() {
    final accountController = TextEditingController(text: _usernameController.text.trim());
    bool isSubmitting = false;
    String? resultMessage;
    bool isSuccess = false;
    Map<String, dynamic>? adminContact;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Color(0xFFFBE9E7),
                    child: Icon(Icons.lock_reset, color: AppTheme.accentOrange),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Forgot Password",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                        ),
                        Text(
                          "Request password assistance from Administrator",
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "Enter your Username or Registered Email. We will log a reset request to your Portal Administrator:",
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: accountController,
                decoration: const InputDecoration(
                  labelText: "Username or Email Address",
                  hintText: "e.g. aslam.sales or admin@dms.pk",
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              if (resultMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSuccess ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isSuccess ? Colors.green.shade300 : Colors.red.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isSuccess ? Icons.check_circle : Icons.error_outline,
                            color: isSuccess ? Colors.green.shade700 : Colors.red.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              resultMessage!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isSuccess ? Colors.green.shade900 : Colors.red.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (adminContact != null) ...[
                        const Divider(height: 16),
                        Text(
                          "Company: ${adminContact!['company'] ?? 'Prime FMCG'}",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        if (adminContact!['phone'] != null && adminContact!['phone'].toString().isNotEmpty)
                          Text(
                            "Admin Helpline: ${adminContact!['phone']}",
                            style: const TextStyle(fontSize: 12, color: AppTheme.primaryPurple, fontWeight: FontWeight.bold),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final val = accountController.text.trim();
                        if (val.isEmpty) {
                          setSheetState(() {
                            resultMessage = "Please enter your username or email address.";
                            isSuccess = false;
                          });
                          return;
                        }
                        setSheetState(() {
                          isSubmitting = true;
                          resultMessage = null;
                        });
                        final res = await _apiService.forgotPassword(val);
                        setSheetState(() {
                          isSubmitting = false;
                          isSuccess = res['success'] == true;
                          resultMessage = res['message'];
                          adminContact = res['admin_contact'];
                        });
                      },
                child: isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        "Send Reset Request",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Close", style: TextStyle(color: AppTheme.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _fillDemo(String username, String password) {
    _usernameController.text = username;
    _passwordController.text = password;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Gradient
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 24,
                bottom: 30,
                left: 20,
                right: 20,
              ),
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "DMS REMOTE ORDERING",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      // Top Setting Menu Button for Server Software Link
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        icon: const Icon(Icons.settings, size: 16),
                        label: const Text("Setting Menu", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        onPressed: _showServerSettingsDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.accentOrange, width: 2.5),
                    ),
                    child: const Icon(Icons.local_shipping, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Order Booking App",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Field Sales & Customer Order Dispatch",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            // Form Body
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Software Address & Link Card
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.primaryPurple.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.link, color: AppTheme.primaryPurple, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Software Server Address (Link):",
                                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  _apiService.currentBaseUrl,
                                  style: const TextStyle(fontSize: 12, color: AppTheme.primaryPurple, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.1),
                            ),
                            icon: const Icon(Icons.tune, size: 14, color: AppTheme.primaryPurple),
                            label: const Text("Change", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple)),
                            onPressed: _showServerSettingsDialog,
                          ),
                        ],
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(color: Colors.red.shade900, fontSize: 13, height: 1.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    const Text(
                      "Sign In to Your Account",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Enter your credentials granted from the Web Portal.",
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 18),

                    // Username Input
                    TextFormField(
                      controller: _usernameController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: "Username or Email",
                        prefixIcon: Icon(Icons.person_outline),
                        hintText: "admin or salesman username",
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? "Please enter username" : null,
                    ),
                    const SizedBox(height: 14),

                    // Password Input
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleLogin(),
                      decoration: InputDecoration(
                        labelText: "Password",
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? "Please enter password" : null,
                    ),

                    // Forgot Password Button (Requirement 2)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.help_outline, size: 14, color: AppTheme.accentOrange),
                        label: const Text(
                          "Forgot Password?",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.accentOrange,
                          ),
                        ),
                        onPressed: _showForgotPasswordDialog,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Submit Button
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppTheme.orangeButtonGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentOrange.withValues(alpha: 0.35),
                            offset: const Offset(0, 4),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isLoading ? null : _handleLogin,
                        child: _isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.login, color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    "Sign In to DMS",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Quick Demo Logins
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.key, color: AppTheme.accentOrange, size: 16),
                              SizedBox(width: 6),
                              Text("Quick Demo Credentials:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    side: const BorderSide(color: AppTheme.primaryPurple),
                                  ),
                                  onPressed: () => _fillDemo("admin", "Admin@123"),
                                  child: const Text("Super Admin", style: TextStyle(fontSize: 12, color: AppTheme.primaryPurple)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    side: const BorderSide(color: AppTheme.textMuted),
                                  ),
                                  onPressed: () => _fillDemo("dealer01", "Dealer@123"),
                                  child: const Text("Dealer 01", style: TextStyle(fontSize: 12, color: AppTheme.textDark)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Setting Menu Link Button (Requirement 3)
                    Center(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.primaryPurple),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: const Icon(Icons.settings_ethernet, size: 18, color: AppTheme.primaryPurple),
                        label: const Text(
                          "Configure Software Server Address / Link",
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
                        ),
                        onPressed: _showServerSettingsDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
