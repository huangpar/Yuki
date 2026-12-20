/// One message in a person's inbox: a request came in, a job was accepted, an
/// arrival time moved.
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String? body;
  final String? bookingId;
  final DateTime? createdAt;
  final bool read;

  /// The arrival time this message is about, when it's about one.
  final DateTime? estimatedArrivalAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.read,
    this.body,
    this.bookingId,
    this.createdAt,
    this.estimatedArrivalAt,
  });

  /// Messages for the provider side; everything else is about the customer's booking.
  bool get isForProvider => type == 'booking_requested';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    return AppNotification(
      id: json['id'] as String,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String?,
      bookingId: json['booking_id'] as String?,
      read: json['read'] as bool? ?? false,
      createdAt: _parse(json['created_at']),
      estimatedArrivalAt: _parse(data['estimated_arrival_at']),
    );
  }

  static DateTime? _parse(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;
}

/// The latest notifications plus how many are still unread.
class NotificationFeed {
  final List<AppNotification> notifications;
  final int unreadCount;

  const NotificationFeed({required this.notifications, required this.unreadCount});

  factory NotificationFeed.fromJson(Map<String, dynamic> json) {
    return NotificationFeed(
      notifications: [
        for (final n in json['notifications'] as List? ?? const [])
          AppNotification.fromJson(n as Map<String, dynamic>),
      ],
      unreadCount: json['unread_count'] as int? ?? 0,
    );
  }
}
