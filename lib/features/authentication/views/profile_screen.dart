import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/bd_locations.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';
import 'login_screen.dart';

typedef BoolNotifier = ValueNotifier<bool>;

class ProfileScreen extends StatefulWidget {
  final BoolNotifier isBanglaNotifier;
  final UserModel user;

  const ProfileScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final ImagePicker _imagePicker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  late UserModel _currentUser;
  late String _photoBase64;
  Uint8List? _photoBytes;

  late TextEditingController _nameController;
  late TextEditingController _unionController;
  late TextEditingController _landController;

  late String _selectedZilla;
  late String _selectedUpazila;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _photoBase64 = _currentUser.photoBase64;
    _decodePhoto(_photoBase64);

    _nameController = TextEditingController(text: _currentUser.name);
    _unionController = TextEditingController(text: _currentUser.union);
    _landController = TextEditingController(
      text: _currentUser.totalLandDecimal.toString(),
    );
    _selectedZilla = BdLocations.zillas.contains(_currentUser.zilla)
        ? _currentUser.zilla
        : 'Mymensingh';
    final upazilas = BdLocations.getUpazilas(_selectedZilla);
    _selectedUpazila = upazilas.contains(_currentUser.upazila)
        ? _currentUser.upazila
        : (upazilas.isNotEmpty ? upazilas.first : '');
  }

  void _decodePhoto(String base64Str) {
    if (base64Str.isEmpty) {
      _photoBytes = null;
      return;
    }
    try {
      _photoBytes = base64Decode(base64Str);
    } catch (_) {
      _photoBytes = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unionController.dispose();
    _landController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage(bool isBn) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 65,
      );
      if (picked == null) return;

      final Uint8List bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 400 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBn
                  ? 'ছবির সাইজ অনেক বড়! অনুগ্রহ করে অপেক্ষাকৃত ছোট ছবি দিন।'
                  : 'Image is too large! Please pick a smaller image.',
            ),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoBase64 = base64Encode(bytes);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'ছবি নির্বাচন করা যায়নি: $e' : 'Failed to pick image: $e',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _removeProfileImage() {
    setState(() {
      _photoBytes = null;
      _photoBase64 = '';
    });
  }

  Future<void> _handleUpdate(bool isBn) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final double land = double.tryParse(_landController.text.trim()) ?? 0.0;
      await _authRepository.updateUserProfile(
        uid: _currentUser.uid,
        name: _nameController.text,
        zilla: _selectedZilla,
        upazila: _selectedUpazila,
        union: _unionController.text,
        totalLandDecimal: land,
        photoBase64: _photoBase64,
      );

      final updated = _currentUser.copyWith(
        name: _nameController.text.trim(),
        zilla: _selectedZilla,
        upazila: _selectedUpazila,
        union: _unionController.text.trim(),
        totalLandDecimal: land,
        photoBase64: _photoBase64,
      );

      if (!mounted) return;
      setState(() {
        _currentUser = updated;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'প্রোফাইল ও ছবি সফলভাবে আপডেট হয়েছে!'
                : 'Profile & photo updated successfully!',
          ),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _showChangePasswordDialog(bool isBn) async {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool dialogLoading = false;
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorMsg;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  const Icon(Icons.lock_reset, color: AppColors.primaryGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isBn ? 'পাসওয়ার্ড পরিবর্তন' : 'Change Password',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          errorMsg!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: currentPassCtrl,
                      obscureText: obscureCurrent,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'বর্তমান পাসওয়ার্ড'
                            : 'Current Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureCurrent
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscureCurrent = !obscureCurrent;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'নতুন পাসওয়ার্ড (কমপক্ষে ৮ অক্ষর)'
                            : 'New Password (Min 8 chars)',
                        prefixIcon: const Icon(Icons.vpn_key_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureNew
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscureNew = !obscureNew;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassCtrl,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'নতুন পাসওয়ার্ড নিশ্চিত করুন'
                            : 'Confirm New Password',
                        prefixIcon: const Icon(Icons.check_circle_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureConfirm
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscureConfirm = !obscureConfirm;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: dialogLoading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(isBn ? 'বাতিল' : 'Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: dialogLoading
                      ? null
                      : () async {
                          if (newPassCtrl.text.trim().length < 8) {
                            setDialogState(() {
                              errorMsg = isBn
                                  ? 'নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে!'
                                  : 'New password must be at least 8 characters!';
                            });
                            return;
                          }
                          if (newPassCtrl.text.trim() !=
                              confirmPassCtrl.text.trim()) {
                            setDialogState(() {
                              errorMsg = isBn
                                  ? 'নতুন পাসওয়ার্ড দুটি মিলছে না!'
                                  : 'New passwords do not match!';
                            });
                            return;
                          }

                          final messenger = ScaffoldMessenger.of(this.context);
                          setDialogState(() {
                            dialogLoading = true;
                            errorMsg = null;
                          });

                          try {
                            await _authRepository.changePassword(
                              currentPassword: currentPassCtrl.text,
                              newPassword: newPassCtrl.text,
                            );
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isBn
                                      ? 'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে!'
                                      : 'Password changed successfully!',
                                ),
                                backgroundColor: AppColors.primaryGreen,
                              ),
                            );
                          } catch (e) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() {
                              dialogLoading = false;
                              errorMsg = e.toString().replaceAll(
                                'Exception: ',
                                '',
                              );
                            });
                          }
                        },
                  child: dialogLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isBn ? 'পরিবর্তন করুন' : 'Update'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      currentPassCtrl.dispose();
      newPassCtrl.dispose();
      confirmPassCtrl.dispose();
    }
  }

  Future<void> _confirmAndDeleteAccount(bool isBn) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isBn ? 'অ্যাকাউন্ট ডিলিট করতে চান?' : 'Delete Account?'),
        content: Text(
          isBn
              ? 'সতর্কতা: অ্যাকাউন্ট ডিলিট করলে আপনার সকল তথ্য স্থায়ীভাবে মুছে যাবে এবং এটি আর ফিরিয়ে আনা সম্ভব নয়।'
              : 'Warning: Deleting your account permanently removes all your data and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isBn ? 'হ্যাঁ, ডিলিট করুন' : 'Yes, Delete',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await _authRepository.deleteUserAccount(_currentUser.uid);
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) =>
                LoginScreen(isBanglaNotifier: widget.isBanglaNotifier),
          ),
          (route) => false,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final upazilaList = BdLocations.getUpazilas(_selectedZilla);
        final String validUpazila = upazilaList.contains(_selectedUpazila)
            ? _selectedUpazila
            : (upazilaList.isNotEmpty ? upazilaList.first : '');

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              Navigator.pop(context, _currentUser);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context, _currentUser),
              ),
              title: Text(
                isBn ? 'প্রোফাইল ম্যানেজমেন্ট' : 'Profile Management',
              ),
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 52,
                                backgroundColor: _currentUser.isAdmin
                                    ? Colors.deepOrange.shade700
                                    : AppColors.primaryGreen,
                                backgroundImage: _photoBytes != null
                                    ? MemoryImage(_photoBytes!)
                                    : null,
                                child: _photoBytes == null
                                    ? Icon(
                                        _currentUser.isAdmin
                                            ? Icons.admin_panel_settings
                                            : Icons.person,
                                        size: 52,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: InkWell(
                                  onTap: _isLoading
                                      ? null
                                      : () => _pickProfileImage(isBn),
                                  child: const CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Colors.white,
                                    child: CircleAvatar(
                                      radius: 16,
                                      backgroundColor: AppColors.primaryGreen,
                                      child: Icon(
                                        Icons.camera_alt,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: _isLoading
                                  ? null
                                  : () => _pickProfileImage(isBn),
                              icon: const Icon(Icons.photo_library, size: 18),
                              label: Text(
                                isBn ? 'ছবি পরিবর্তন করুন' : 'Change Photo',
                              ),
                            ),
                            if (_photoBytes != null)
                              TextButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : _removeProfileImage,
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                label: Text(
                                  isBn ? 'মুছুন' : 'Remove',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                          ],
                        ),
                        Center(
                          child: Chip(
                            avatar: Icon(
                              _currentUser.isAdmin
                                  ? Icons.verified
                                  : Icons.agriculture,
                              size: 16,
                              color: _currentUser.isAdmin
                                  ? Colors.deepOrange.shade800
                                  : AppColors.primaryGreen,
                            ),
                            label: Text(
                              _currentUser.isSuperAdmin
                                  ? (isBn ? 'সুপার অ্যাডমিন' : 'Super Admin')
                                  : (_currentUser.isAdmin
                                        ? (isBn ? 'সাব-অ্যাডমিন' : 'Sub-Admin')
                                        : (isBn
                                              ? 'নিবন্ধিত কৃষক'
                                              : 'Registered Farmer')),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _currentUser.isAdmin
                                    ? Colors.deepOrange.shade800
                                    : AppColors.primaryGreen,
                              ),
                            ),
                            backgroundColor: _currentUser.isAdmin
                                ? Colors.deepOrange.shade50
                                : Colors.green.shade50,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _currentUser.phone.isNotEmpty
                              ? (isBn
                                    ? 'মোবাইল: ${_currentUser.phone}'
                                    : 'Mobile: ${_currentUser.phone}')
                              : (isBn
                                    ? 'ইমেইল: ${_currentUser.email}'
                                    : 'Email: ${_currentUser.email}'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 20),

                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: isBn ? 'পূর্ণ নাম' : 'Full Name',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? (isBn ? 'নাম লিখুন' : 'Name is required')
                              : null,
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          initialValue: _selectedZilla,
                          decoration: InputDecoration(
                            labelText: isBn ? 'জেলা' : 'District (Zilla)',
                            prefixIcon: const Icon(Icons.map),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: BdLocations.zillas.map((z) {
                            return DropdownMenuItem(value: z, child: Text(z));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedZilla = val;
                                final list = BdLocations.getUpazilas(val);
                                _selectedUpazila = list.isNotEmpty
                                    ? list.first
                                    : '';
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          initialValue: validUpazila,
                          decoration: InputDecoration(
                            labelText: isBn ? 'উপজেলা' : 'Upazila',
                            prefixIcon: const Icon(Icons.location_city),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: upazilaList.map((u) {
                            return DropdownMenuItem(value: u, child: Text(u));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedUpazila = val);
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _unionController,
                          decoration: InputDecoration(
                            labelText: isBn
                                ? 'ইউনিয়ন / বাজার'
                                : 'Union / Bazar',
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? (isBn ? 'ইউনিয়ন লিখুন' : 'Union is required')
                              : null,
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _landController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: isBn
                                ? 'মোট জমির পরিমাণ (শতাংশ)'
                                : 'Total Land (Decimal)',
                            prefixIcon: const Icon(Icons.landscape),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return null;
                            final parsed = double.tryParse(val.trim());
                            if (parsed == null || parsed < 0) {
                              return isBn
                                  ? 'সঠিক জমির পরিমাণ দিন'
                                  : 'Enter valid land area';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 26),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () => _handleUpdate(isBn),
                          icon: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(
                            isBn ? 'প্রোফাইল আপডেট করুন' : 'Update Profile',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreen,
                            side: const BorderSide(
                              color: AppColors.primaryGreen,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () => _showChangePasswordDialog(isBn),
                          icon: const Icon(Icons.lock_reset),
                          label: Text(
                            isBn
                                ? 'পাসওয়ার্ড পরিবর্তন করুন'
                                : 'Change Password',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 14),

                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () => _confirmAndDeleteAccount(isBn),
                          icon: const Icon(Icons.delete_forever),
                          label: Text(
                            isBn
                                ? 'অ্যাকাউন্ট স্থায়ীভাবে ডিলিট করুন'
                                : 'Delete Account Permanently',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
