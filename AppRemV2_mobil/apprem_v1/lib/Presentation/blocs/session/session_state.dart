import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/entities/user.dart';
import 'package:equatable/equatable.dart';

enum SessionStatus {initial, loading, ready, updating, error}

class SessionState extends Equatable{
  final SessionStatus status;
  final Account? account;
  final User? user;
  final String? errorMessage;
  final String? successMessage;

  const SessionState({
    this.status = SessionStatus.initial,
    this.account,
    this.user,
    this.errorMessage,
    this.successMessage
  });
  //both entities already exist
  bool get isInitialized => account != null && user != null;

  bool get isBusy => status == SessionStatus.loading || status == SessionStatus.updating;

  //If the account have a active sub
  bool get hasActiveSubscription {
    final acc = account;
    if(acc == null || !acc.isSubscribed) return false;
    final exp = acc.subscriptionExpiration;
    return exp != null && exp.isAfter(DateTime.now().toUtc());
  }

  SessionState copyWith({
    SessionStatus? status,
    Account? account,
    User? user,
    String? errorMessage,
    String? successMessage,
  }){
    return SessionState(
      status: status ?? this.status,
      account: account ?? this.account,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
      successMessage: successMessage ?? this.successMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    account,
    user,
    errorMessage,
    successMessage,
  ];
}