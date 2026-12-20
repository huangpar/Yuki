import { supabase } from '../db.js';
import { logger } from '../middleware/logger.js';

// Notifications are a courtesy on top of the thing that actually happened. A
// booking that was accepted stays accepted even if we couldn't tell the
// customer, so nothing here throws: a failure is logged and the caller moves on.

async function firstNameOf(userId) {
  const { data } = await supabase
    .from('profiles')
    .select('first_name')
    .eq('id', userId)
    .maybeSingle();
  return data?.first_name?.trim() || 'Someone';
}

function readable(category) {
  return String(category ?? 'a job').replace(/_/g, ' ');
}

async function notify({ userId, type, title, body, bookingId = null, data = {} }) {
  try {
    const { error } = await supabase.from('notifications').insert([
      {
        user_id: userId,
        type,
        title,
        body,
        booking_id: bookingId,
        data,
      },
    ]);
    if (error) {
      logger.warn('Could not create notification', { type, userId, error: error.message });
    }
  } catch (err) {
    logger.warn('Could not create notification', { type, userId, error: err.message });
  }
}

/** A customer asked a provider for a job. Tells the provider. */
export async function notifyBookingRequested({ bookingId, customerId, providerId, serviceCategory }) {
  try {
    const customer = await firstNameOf(customerId);
    await notify({
      userId: providerId,
      type: 'booking_requested',
      title: 'New job request',
      body: `${customer} requested ${readable(serviceCategory)}. Accept or decline within 10 minutes.`,
      bookingId,
    });
  } catch (err) {
    logger.warn('Could not notify provider of request', { bookingId, error: err.message });
  }
}

/** A provider accepted a booking. Tells the customer. */
export async function notifyBookingAccepted({ bookingId, customerId, providerId, estimatedArrivalAt }) {
  try {
    const provider = await firstNameOf(providerId);
    await notify({
      userId: customerId,
      type: 'booking_accepted',
      title: 'Request accepted',
      body: `${provider} accepted your request.`,
      bookingId,
      data: { estimated_arrival_at: estimatedArrivalAt },
    });
  } catch (err) {
    logger.warn('Could not notify customer of acceptance', { bookingId, error: err.message });
  }
}

/** A provider changed when they'll arrive. Tells the customer. */
export async function notifyArrivalUpdated({ bookingId, customerId, providerId, estimatedArrivalAt }) {
  try {
    const provider = await firstNameOf(providerId);
    await notify({
      userId: customerId,
      type: 'arrival_updated',
      title: 'Arrival time updated',
      body: `${provider} changed their arrival time.`,
      bookingId,
      data: { estimated_arrival_at: estimatedArrivalAt },
    });
  } catch (err) {
    logger.warn('Could not notify customer of new arrival time', { bookingId, error: err.message });
  }
}
