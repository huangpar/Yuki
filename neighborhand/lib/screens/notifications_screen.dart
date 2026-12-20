import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'customer_bookings_screen.dart';

/// Everything the app has told this person: requests that came in, jobs that
/// were accepted, arrival times that moved.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationFeed? _feed;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final feed = await SupabaseService.instance.getNotifications();
      if (!mounted) return;
      setState(() {
        _feed = feed;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load your notifications. Check your connection and try again.');
      }
    }
  }

  Future<void> _markAllRead() async {
    try {
      await SupabaseService.instance.markNotificationsRead();
      await _load();
    } catch (_) {
      // The list stays as it was; they can try again.
    }
  }

  Future<void> _open(AppNotification notification) async {
    if (!notification.read) {
      try {
        await SupabaseService.instance.markNotificationsRead(ids: [notification.id]);
      } catch (_) {
        // Still take them where the message points.
      }
    }
    if (!mounted) return;

    if (notification.isForProvider) {
      // New requests are waiting on the provider's home screen.
      Navigator.of(context).pop();
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CustomerBookingsScreen()),
      );
      if (mounted) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = _feed;

    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications', style: AppTypography.h3),
        actions: [
          if (feed != null && feed.unreadCount > 0)
            TextButton(onPressed: _markAllRead, child: const Text('Mark all read')),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: _buildBody(feed),
        ),
      ),
    );
  }

  Widget _buildBody(NotificationFeed? feed) {
    if (feed == null && _error == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (feed == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: AppColors.textSecondary),
              const SizedBox(height: AppSpacing.md),
              Text(_error!, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    if (feed.notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.notifications_none, size: 48, color: AppColors.textSecondary),
              const SizedBox(height: AppSpacing.md),
              Text('Nothing yet', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'New requests, accepted jobs and arrival changes show up here.',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: feed.notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, i) => _NotificationTile(
          notification: feed.notifications[i],
          onTap: () => _open(feed.notifications[i]),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  IconData get _icon => switch (notification.type) {
        'booking_requested' => Icons.mark_email_unread_outlined,
        'booking_accepted' => Icons.check_circle_outline,
        'arrival_updated' => Icons.schedule,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    final arrival = notification.estimatedArrivalAt;
    final created = notification.createdAt;
    final unread = !notification.read;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppBorderRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppBorderRadius.lg),
          border: Border.all(color: unread ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, color: unread ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (notification.body != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(notification.body!, style: AppTypography.bodyMedium),
                  ],
                  if (arrival != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Arriving around ${formatArrival(context, arrival)}',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (created != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      formatWhen(context, created),
                      style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
