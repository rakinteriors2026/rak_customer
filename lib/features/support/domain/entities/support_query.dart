class SupportReply {
  const SupportReply({
    required this.id,
    required this.author,
    required this.authorName,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String authorName;
  final String message;
  final DateTime createdAt;
}

class SupportQuery {
  const SupportQuery({
    required this.id,
    required this.accountId,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
    this.projectId,
    this.orderId,
    this.queueLabel,
    this.replies = const [],
  });

  final String id;
  final String accountId;
  final String? projectId;
  final String? orderId;
  final String subject;
  final String message;
  final String status;
  final String? queueLabel;
  final DateTime createdAt;
  final List<SupportReply> replies;

  String get contextLabel {
    if (projectId != null) return 'Project';
    if (orderId != null) return 'Order';
    return 'Support';
  }

  String get statusLabel => switch (status.toLowerCase()) {
    'open' => 'Open',
    'replied' => 'Consultant replied',
    'closed' => 'Closed',
    _ => status.isEmpty
        ? 'Sent'
        : '${status[0].toUpperCase()}${status.substring(1)}',
  };

  String? get consultantReply {
    if (replies.isNotEmpty) {
      return replies.last.message;
    }
    if (status == 'replied' || status == 'closed') {
      return 'Thanks for writing. I have your note and will confirm the next step on this ${contextLabel.toLowerCase()}.';
    }
    return null;
  }
}

class SupportContextOption {
  const SupportContextOption.project({required this.id, required this.label})
    : kind = SupportContextKind.project;
  const SupportContextOption.order({required this.id, required this.label})
    : kind = SupportContextKind.order;

  final SupportContextKind kind;
  final String id;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is SupportContextOption && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}

enum SupportContextKind { project, order }

class SupportContexts {
  const SupportContexts({required this.options});
  final List<SupportContextOption> options;
  bool get isEmpty => options.isEmpty;
}
