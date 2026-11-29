import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/platform_image.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  String? _photoPath;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _photoPath = pickedFile.path;
      });
    }
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: context.palette.primary,
              onPrimary: context.palette.onPrimary,
              surface: context.palette.surface,
              onSurface: context.palette.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate != null) {
      setState(() {
        _dobController.text = "${pickedDate.toLocal()}".split(' ')[0];
      });
    }
  }

  Future<void> _completeSetup() async {
    final name = _nameController.text.trim();
    final dob = _dobController.text.trim();

    if (name.isEmpty || dob.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name and date of birth.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      await UserDataService.instance.completeProfileSetup(
        fullName: name,
        dateOfBirth: dob,
        profilePhotoPath: _photoPath,
      );
      
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/main');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: pal.backgroundGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: GlassCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Set Up Your Profile',
                        style: TextStyle(
                          color: pal.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Let us get to know you better.',
                        style: TextStyle(color: pal.textSecondary, fontSize: 14),
                      ),
                      const SizedBox(height: 32),
                      
                      GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: pal.mutedFill,
                                border: Border.all(color: pal.primary.withValues(alpha: 0.5), width: 2),
                                image: _photoPath != null
                                    ? DecorationImage(
                                        image: platformImageProvider(_photoPath!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: _photoPath == null
                                  ? Icon(Icons.person, size: 50, color: pal.textSecondary)
                                  : null,
                            ),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: pal.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.camera_alt, color: pal.onPrimary, size: 16),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      TextField(
                        controller: _nameController,
                        style: TextStyle(color: pal.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Display Name',
                          labelStyle: TextStyle(color: pal.textSecondary),
                          prefixIcon: Icon(Icons.person_outline, color: pal.primary),
                          filled: true,
                          fillColor: pal.mutedFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: pal.primary, width: 2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      GestureDetector(
                        onTap: _selectDate,
                        child: AbsorbPointer(
                          child: TextField(
                            controller: _dobController,
                            style: TextStyle(color: pal.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'Date of Birth',
                              labelStyle: TextStyle(color: pal.textSecondary),
                              prefixIcon: Icon(Icons.cake_outlined, color: pal.primary),
                              filled: true,
                              fillColor: pal.mutedFill,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: pal.primary, width: 2),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _completeSetup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: pal.primary,
                            foregroundColor: pal.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 5,
                            shadowColor: pal.primary.withValues(alpha: 0.5),
                          ),
                          child: _isLoading
                              ? CircularProgressIndicator(color: pal.onPrimary)
                              : const Text(
                                  'Continue',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
