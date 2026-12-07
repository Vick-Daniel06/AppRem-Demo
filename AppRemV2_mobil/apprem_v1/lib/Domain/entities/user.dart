import 'package:apprem_v1/Domain/core/result.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class User extends Equatable {
  final String id;
  final String accountId;
  final String? userName;
  final String? email;
  final String? userSignatureUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;

  const User._({
    required this.id,
    required this.accountId,
    this.userName,
    this.email,
    this.userSignatureUrl,
    required this.createdAt,
    required this.updatedAt,
    required this.isSynced,
  });

  static Result<User> create({
    String? id,
    required String accountId,
    String? userName,
    String? email,
    String? userSignatureUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool isSynced = false,
  }) {
    return Success(User._(
      id: id ?? const Uuid().v7(), 
      accountId: accountId,
      userName: userName,
      email: email,
      userSignatureUrl: userSignatureUrl,
      createdAt: createdAt ?? DateTime.now().toUtc(),
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
      isSynced: isSynced,
    ));
  }
  
 Result<User> updateFromServer({
    required String newId,
    required String newAccountId,
    String? verifiedEmail,
  }) {
    return Success(User._(
      id: newId,
      accountId: newAccountId,
      userName: userName,
      email: verifiedEmail ?? email,
      userSignatureUrl: userSignatureUrl,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      isSynced: false,
    ));
  }

  User copyWith({
    String? userName,
    String? email,
    String? userSignatureUrl,
    bool? isSynced,
    bool clearUserName = false,
    bool clearSignature = false,
  }) {
    return User._(
      id: id,
      accountId: accountId,
      userName: clearUserName ? null : (userName ?? this.userName),
      email: email ?? this.email,
      userSignatureUrl:
          clearSignature ? null : (userSignatureUrl ?? this.userSignatureUrl),
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      isSynced: isSynced ?? false,
    );
  }

  @override
  List<Object?> get props => [id, accountId, userName, email, userSignatureUrl, createdAt, updatedAt, isSynced];
}