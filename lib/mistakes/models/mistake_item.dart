import 'mistake_subject.dart';

class MistakeItem {
  const MistakeItem({
    required this.id,
    required this.subject,
    required this.imagePath,
    required this.createdAt,
    this.removedAt,
  });

  final String id;
  final MistakeSubject subject;
  final String imagePath;
  final DateTime createdAt;
  final DateTime? removedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject.name,
    'imagePath': imagePath,
    'createdAt': createdAt.toIso8601String(),
    'removedAt': removedAt?.toIso8601String(),
  };

  factory MistakeItem.fromJson(Map<String, dynamic> json) {
    return MistakeItem(
      id: '${json['id']}',
      subject: MistakeSubject.values.firstWhere(
        (item) => item.name == json['subject'],
        orElse: () => MistakeSubject.chinese,
      ),
      imagePath: '${json['imagePath']}',
      createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
      removedAt: json['removedAt'] == null
          ? null
          : DateTime.tryParse('${json['removedAt']}'),
    );
  }

  MistakeItem copyWith({
    String? id,
    MistakeSubject? subject,
    String? imagePath,
    DateTime? createdAt,
    DateTime? removedAt,
    bool clearRemovedAt = false,
  }) {
    return MistakeItem(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      removedAt: clearRemovedAt ? null : (removedAt ?? this.removedAt),
    );
  }
}
