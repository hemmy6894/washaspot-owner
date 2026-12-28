import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';

class SignInController extends ChangeNotifier {
  SignInController(this._repository);

  final AuthRepository _repository;
  bool isLoading = false;
  String? errorMessage;
  List<String> ownerIds = const [];
  Map<String, String> ownerNames = const {};

  Future<SignInChallenge?> submit(
    String email,
    String password, {
    String? ownerId,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _repository.startSignIn(
        email: email,
        password: password,
        ownerId: ownerId,
      );
    } on OwnerRepositoryException catch (error) {
      errorMessage = error.messageKey;
      ownerIds = error.ownerIds;
      ownerNames = error.ownerNames;
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

class MfaController extends ChangeNotifier {
  MfaController(this._repository);

  final AuthRepository _repository;
  bool isLoading = false;
  String? errorMessage;

  Future<OwnerProfile?> verify(SignInChallenge challenge, String code) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _repository.verifyEmailCode(
        challenge: challenge,
        code: code,
      );
    } on OwnerRepositoryException catch (error) {
      errorMessage = error.messageKey;
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<SignInChallenge?> resend(SignInChallenge challenge) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _repository.resendEmailCode(challenge);
    } on OwnerRepositoryException catch (error) {
      errorMessage = error.messageKey;
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
