import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:chat_project/services/profile_service.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({ProfileService? profileService})
      : _profile = profileService ?? ProfileService();

  final ProfileService _profile;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> updateProfile({
    String? displayName,
    String? email,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (displayName != null) {
        await _profile.updateDisplayName(displayName);
      }
      if (email != null && email.trim().isNotEmpty) {
        await _profile.updateEmail(email);
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.code == 'requires-recent-login'
          ? 'For security, please sign out and sign back in, then try again.'
          : (e.message ?? 'Update failed');
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates the account password.
  Future<bool> updatePassword(String newPassword) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _profile.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.code == 'requires-recent-login'
          ? 'For security, please sign out and sign back in, then try again.'
          : (e.message ?? 'Update failed');
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAccount() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _profile.deleteAccount();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.code == 'requires-recent-login'
          ? 'For security, please sign out and sign back in, then delete your account.'
          : (e.message ?? 'Delete failed');
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
