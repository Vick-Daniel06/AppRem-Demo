import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/entities/user.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Domain/usecases/User/get_or_create_user_use_case.dart';
import 'package:apprem_v1/Domain/usecases/User/migrate_user_from_cloud_usecase.dart';
import 'package:apprem_v1/Domain/usecases/User/update_user_profile_usecase.dart';
import 'package:apprem_v1/Domain/usecases/account/get_or_create_account_use_case.dart';
import 'package:apprem_v1/Domain/usecases/account/migrate_account_from_cloud_usecase.dart';
import 'package:apprem_v1/Domain/usecases/account/update_account_profile_use_case.dart';
import 'package:apprem_v1/Domain/usecases/account/update_account_subscription_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/capture_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_signature_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/save_signature_usecase.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_event.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  final GetOrCreateAccountUseCase _getOrCreateAccount;
  final UpdateAccountProfileUseCase _updateAccountProfile;
  final MigrateAccountFromCloudUsecase _migrateAccountFromCloud;
  final UpdateAccountSubscriptionUsecase _updateAccountSubscription;

  final GetOrCreateUserUseCase _getOrCreateUser;
  final UpdateUserProfileUsecase _updateUserProfile;
  final MigrateUserFromCloudUsecase _migrateUserFromCloud;

  final CaptureImageUsecase _captureImage;
  final DeleteLocalImageUsecase _deleteLocalImage;
  final SaveSignatureUsecase _saveSignature;
  final DeleteLocalSignatureUsecase _deleteLocalSignature;

  SessionBloc({
    required GetOrCreateAccountUseCase getOrCreateAccount,
    required UpdateAccountProfileUseCase updateAccountProfile,
    required MigrateAccountFromCloudUsecase migrateAccountFromCloud,
    required UpdateAccountSubscriptionUsecase updateAccountSubscription,
    required GetOrCreateUserUseCase getOrCreateUser,
    required UpdateUserProfileUsecase updateUserProfile,
    required MigrateUserFromCloudUsecase migrateUserFromCloud,
    required CaptureImageUsecase captureImage,
    required DeleteLocalImageUsecase deleteLocalImage,
    required SaveSignatureUsecase saveSignature,
    required DeleteLocalSignatureUsecase deleteLocalSignature,
  })  : _getOrCreateAccount = getOrCreateAccount,
        _updateAccountProfile = updateAccountProfile,
        _migrateAccountFromCloud = migrateAccountFromCloud,
        _updateAccountSubscription = updateAccountSubscription,
        _getOrCreateUser = getOrCreateUser,
        _updateUserProfile = updateUserProfile,
        _migrateUserFromCloud = migrateUserFromCloud,
        _captureImage = captureImage,
        _deleteLocalImage = deleteLocalImage,
        _saveSignature = saveSignature,
        _deleteLocalSignature = deleteLocalSignature,
        super(const SessionState()) {
    on<InitializeSessionEvent>(_onInitializeSession);
    on<UpdateCompanyProfileEvent>(_onUpdateCompanyProfile);
    on<PickCompanyLogoEvent>(_onPickCompanyLogo);
    on<RemoveCompanyLogoEvent>(_onRemoveCompanyLogo);
    on<UpdateSellerNameEvent>(_onUpdateSellerName);
    on<SaveSellerSignatureEvent>(_onSaveSellerSignature);
    on<RemoveSellerSignatureEvent>(_onRemoveSellerSignature);
    on<ReconcileCloudSessionEvent>(_onReconcileCloudSession);
    on<UpdateSubscriptionStatusEvent>(_onUpdateSubscriptionStatus);
  }

  Future<void> _onInitializeSession(
    InitializeSessionEvent event,
    Emitter<SessionState> emit,
  ) async {
    emit(state.copyWith(status: SessionStatus.loading));

    final accountResult = await _getOrCreateAccount();
    if (accountResult is Failure<Account>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        errorMessage: accountResult.errorMessage,
      ));
      return;
    }
    final account = (accountResult as Success<Account>).value;
    final userResult = await _getOrCreateUser(accountId: account.id);

    if (userResult is Failure<User>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        account: account,
        errorMessage: userResult.errorMessage,
      ));
      return;
    }

    final user = (userResult as Success<User>).value;
    emit(state.copyWith(
      status: SessionStatus.ready,
      account: account,
      user: user,
    ));
  }
  String get _currentCompanyName {
    final name = state.account?.companyName?.trim();
    return (name != null && name.isNotEmpty) ? name : 'Company';
  }

  Future<void> _onUpdateCompanyProfile(
    UpdateCompanyProfileEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final result = await _updateAccountProfile(
      companyName: event.companyName,
    );

    switch (result) {
      case Success(value: final updatedAccount):
        emit(state.copyWith(
          status: SessionStatus.ready,
          account: updatedAccount,
          successMessage: 'Datos del negocio actualizados.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onPickCompanyLogo(
    PickCompanyLogoEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final imageResult = await _captureImage(
      source: event.source,
      category: ImageCategory.companyLogo,
    );

    if (imageResult is Failure<String?>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        errorMessage: imageResult.errorMessage,
      ));
      return;
    }

    final newLogoPath = (imageResult as Success<String?>).value;
    // El usuario cerró la cámara/galería sin elegir foto
    if (newLogoPath == null) {
      emit(state.copyWith(status: SessionStatus.ready));
      return;
    }

    final updateResult = await _updateAccountProfile(
      companyName: _currentCompanyName,
      companyLogoUrl: newLogoPath,
    );

    switch (updateResult) {
      case Success(value: final updatedAccount):
        emit(state.copyWith(
          status: SessionStatus.ready,
          account: updatedAccount,
          successMessage: 'Logotipo actualizado.',
        ));
      case Failure(errorMessage: final msg):
        // Rollback del archivo recién creado para evitar basura en disco
        await _deleteLocalImage(newLogoPath);
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onRemoveCompanyLogo(
    RemoveCompanyLogoEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final result = await _updateAccountProfile(
      companyName: _currentCompanyName,
      clearLogo: true,
    );
    switch (result) {
      case Success(value: final updatedAccount):
        emit(state.copyWith(
          status: SessionStatus.ready,
          account: updatedAccount,
          successMessage: 'Logotipo eliminado del perfil.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onUpdateSellerName(
    UpdateSellerNameEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final result = await _updateUserProfile(
      userName: event.userName,
      clearUserName: event.clearUserName,
    );

    switch (result) {
      case Success(value: final updatedUser):
        emit(state.copyWith(
          status: SessionStatus.ready,
          user: updatedUser,
          successMessage: 'Nombre de usuario actualizado.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onSaveSellerSignature(
    SaveSellerSignatureEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final sigResult = await _saveSignature(
      pngBytes: event.pngBytes,
      owner: SignatureOwner.seller,
    );

    if (sigResult is Failure<String>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        errorMessage: sigResult.errorMessage,
      ));
      return;
    }

    final newSignaturePath = (sigResult as Success<String>).value;
    final updateResult = await _updateUserProfile(
      userSignatureUrl: newSignaturePath,
    );

    switch (updateResult) {
      case Success(value: final updatedUser):
        emit(state.copyWith(
          status: SessionStatus.ready,
          user: updatedUser,
          successMessage: 'Firma del vendedor guardada.',
        ));
      case Failure(errorMessage: final msg):
        // Rollback del PNG recién generado si falló SQLite
        await _deleteLocalSignature(newSignaturePath);
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onRemoveSellerSignature(
    RemoveSellerSignatureEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final result = await _updateUserProfile(clearSignature: true);

    switch (result) {
      case Success(value: final updatedUser):
        emit(state.copyWith(
          status: SessionStatus.ready,
          user: updatedUser,
          successMessage: 'Firma eliminada del perfil.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  /// Flujo V2: 1) Migra AccountId en cascada -> 2) Alinea UserId y correo verificado
  Future<void> _onReconcileCloudSession(
    ReconcileCloudSessionEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final accountResult = await _migrateAccountFromCloud(event.cloudAccountId);
    if (accountResult is Failure<Account>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        errorMessage: accountResult.errorMessage,
      ));
      return;
    }

    final migratedAccount = (accountResult as Success<Account>).value;
    final userResult = await _migrateUserFromCloud(
      cloudUserId: event.cloudUserId,
      cloudAccountId: migratedAccount.id,
      verifiedEmail: event.verifiedEmail,
    );

    if (userResult is Failure<User>) {
      emit(state.copyWith(
        status: SessionStatus.error,
        account: migratedAccount,
        errorMessage: userResult.errorMessage,
      ));
      return;
    }

    final migratedUser = (userResult as Success<User>).value;
    emit(state.copyWith(
      status: SessionStatus.ready,
      account: migratedAccount,
      user: migratedUser,
      successMessage: 'Cuenta vinculada correctamente.',
    ));
  }

  Future<void> _onUpdateSubscriptionStatus(
    UpdateSubscriptionStatusEvent event,
    Emitter<SessionState> emit,
  ) async {
    if (!state.isInitialized) return;
    emit(state.copyWith(status: SessionStatus.updating));

    final result = await _updateAccountSubscription(
      isSubscribed: event.isSubscribed,
      expirationDate: event.expirationDate,
    );

    switch (result) {
      case Success(value: final updatedAccount):
        emit(state.copyWith(
          status: SessionStatus.ready,
          account: updatedAccount,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: SessionStatus.error,
          errorMessage: msg,
        ));
    }
  }
  
}

