import 'package:apprem_v1/Domain/core/result.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class Account extends Equatable {
  final String id;
  final String? companyName;
  final String? companyLogoUrl;
  final bool isSubscribed;
  final DateTime? subscriptionExpiration;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;

  const Account._({
    required this.id,
    this.companyName,
    this.companyLogoUrl,
    required this.isSubscribed,
    this.subscriptionExpiration,
    required this.createdAt,
    required this.updatedAt,
    required this.isSynced,
  });

  static Result<Account> create({
    String? id,
    String? companyName,
    String? companyLogoUrl,
    bool isSubscribed = false,
    DateTime? subscriptionExpiration,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool isSynced = false,
  }) {
    return Success(Account._(
      id: id ?? const Uuid().v7(), 
      companyName: companyName,
      companyLogoUrl: companyLogoUrl,
      isSubscribed: isSubscribed,
      subscriptionExpiration: subscriptionExpiration,
      createdAt: createdAt ?? DateTime.now().toUtc(),
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
      isSynced: isSynced,
    ));
  }

  // To recover an account from the cloud
  Result<Account> updateFromServer(String newId) {
      return Success(Account._(
          id: newId,
          companyName: companyName,
          companyLogoUrl: companyLogoUrl,
          isSubscribed: isSubscribed,
          subscriptionExpiration: subscriptionExpiration,
          createdAt: createdAt,
          updatedAt: DateTime.now().toUtc(),
          isSynced: false,
      ));
  }
  
  Account copyWith({
    String? companyName,
    String? companyLogoUrl,
    bool? isSubscribed,
    DateTime? subscriptionExpiration,
    bool? isSynced,
    bool clearLogo = false,
    bool clearCompanyName = false,
  }) {
    return Account._(
      id: id,
      companyName: clearCompanyName ? null : (companyName ?? this.companyName),
      companyLogoUrl: clearLogo ? null : (companyLogoUrl ?? this.companyLogoUrl),
      isSubscribed: isSubscribed ?? this.isSubscribed,
      subscriptionExpiration: subscriptionExpiration ?? this.subscriptionExpiration,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      isSynced: isSynced ?? false,
    );
  }

  @override
  List<Object?> get props => [id, companyName, companyLogoUrl, isSubscribed, subscriptionExpiration, createdAt, updatedAt, isSynced];
}