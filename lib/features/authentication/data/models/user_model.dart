// File: lib/features/authentication/data/models/user_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.name,
    required super.isOnline,
    required super.lastSeen,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedLastSeen;
    final lastSeenRaw = map['lastSeen'];
    if (lastSeenRaw is Timestamp) {
      parsedLastSeen = lastSeenRaw.toDate();
    } else if (lastSeenRaw is String) {
      parsedLastSeen = DateTime.tryParse(lastSeenRaw) ?? DateTime.now();
    } else if (lastSeenRaw is int) {
      parsedLastSeen = DateTime.fromMillisecondsSinceEpoch(lastSeenRaw);
    } else {
      parsedLastSeen = DateTime.now();
    }

    return UserModel(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? 'Anonymous',
      isOnline: map['isOnline'] as bool? ?? false,
      lastSeen: parsedLastSeen,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'isOnline': isOnline,
      'lastSeen': Timestamp.fromDate(lastSeen),
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    bool? isOnline,
    DateTime? lastSeen,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}
