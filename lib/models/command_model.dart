import 'package:cloud_firestore/cloud_firestore.dart';

enum CommandType { lock, unlock, message, wipe, locate, ring, enableApp, disableApp }

enum CommandStatus { pending, executed, failed }

class CommandModel {
  final String id;
  final String targetDeviceId;
  final CommandType type;
  final Map<String, dynamic> payload;
  final CommandStatus status;
  final DateTime createdAt;
  final DateTime? executedAt;

  CommandModel({
    this.id = '',
    required this.targetDeviceId,
    required this.type,
    this.payload = const {},
    this.status = CommandStatus.pending,
    DateTime? createdAt,
    this.executedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get typeString => type.name;
  String get statusString => status.name;

  factory CommandModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommandModel(
      id: doc.id,
      targetDeviceId: data['targetDeviceId'] ?? '',
      type: CommandType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => CommandType.message,
      ),
      payload: Map<String, dynamic>.from(data['payload'] ?? {}),
      status: CommandStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => CommandStatus.pending,
      ),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      executedAt: (data['executedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'targetDeviceId': targetDeviceId,
      'type': type.name,
      'payload': payload,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      if (executedAt != null) 'executedAt': Timestamp.fromDate(executedAt!),
    };
  }
}
