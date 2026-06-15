import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pulse_hear/features/auth/screens/sign_in_screen.dart';
import 'package:pulse_hear/features/auth/screens/sign_up_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191834),
      body: Stack(
        children: [
          // Waves at the bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/waves.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Logo
                Image.asset(
                  'assets/images/logo.png',
                  width: 200,
                  height: 200,
                ),
                const Spacer(),
                // Buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    children: [
                      // Sign In Button
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: () => Get.to(() => const SignInScreen()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F4D78),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            'sign_in_start'.tr,
                            style: GoogleFonts.sarala(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFEFF0F7),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Sign Up Button
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: () => Get.to(() => const SignUpScreen()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEFF0F7),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            'sign_up_start'.tr,
                            style: GoogleFonts.sarala(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF4F4D78),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}