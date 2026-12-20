import express from 'express';
import { supabase } from '../db.js';
import { verifyAuth } from '../middleware/auth.js';
import { asyncHandler, ApiError } from '../middleware/errorHandler.js';

const router = express.Router();

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function shape(row) {
  return {
    id: row.id,
    type: row.type,
    title: row.title,
    body: row.body,
    booking_id: row.booking_id,
    data: row.data ?? {},
    read: row.read_at !== null,
    created_at: row.created_at,
  };
}

// GET /api/notifications
// The signed-in user's latest notifications, newest first, and how many are unread
router.get(
  '/',
  verifyAuth,
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const limit = Math.min(Math.max(parseInt(req.query.limit ?? '50', 10) || 50, 1), 100);

    const [listResult, unreadResult] = await Promise.all([
      supabase
        .from('notifications')
        .select('id, type, title, body, booking_id, data, read_at, created_at')
        .eq('user_id', userId)
        .order('created_at', { ascending: false })
        .limit(limit),
      supabase
        .from('notifications')
        .select('id', { count: 'exact', head: true })
        .eq('user_id', userId)
        .is('read_at', null),
    ]);

    if (listResult.error || unreadResult.error) {
      throw new ApiError(
        `Could not load notifications: ${(listResult.error ?? unreadResult.error).message}`,
        500
      );
    }

    res.json({
      notifications: listResult.data.map(shape),
      unread_count: unreadResult.count ?? 0,
    });
  })
);

// POST /api/notifications/read
// Marks the given notifications read, or every unread one when no ids are sent
router.post(
  '/read',
  verifyAuth,
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { ids } = req.body ?? {};

    if (ids !== undefined && (!Array.isArray(ids) || !ids.every((id) => UUID.test(id)))) {
      throw new ApiError('ids must be a list of notification ids', 400, 'invalid_ids');
    }

    let query = supabase
      .from('notifications')
      .update({ read_at: new Date().toISOString() })
      .eq('user_id', userId)
      .is('read_at', null);

    if (ids !== undefined) query = query.in('id', ids);

    const { error } = await query;
    if (error) {
      throw new ApiError(`Could not update notifications: ${error.message}`, 500);
    }

    res.json({ ok: true });
  })
);

export default router;
