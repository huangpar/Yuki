// Dev helper: proves the three notifications reach the right person, and nobody else.
//   - a customer asks a provider for a job            -> the provider is told
//   - the provider accepts                            -> the customer is told
//   - the provider changes their arrival time         -> the customer is told
// It also checks read/unread, that people only see their own, and that an
// arrival time can't be changed once a job is no longer accepted.
//
//   node scripts/test_notification_flow.mjs <customer-email> <provider-email>
//
// The booking it creates is deleted at the end (which removes its notifications).

import { createClient } from '@supabase/supabase-js';
import config from '../src/config.js';

const [customerEmail, providerEmail] = process.argv.slice(2);
if (!customerEmail || !providerEmail) {
  console.error('usage: node scripts/test_notification_flow.mjs <customer-email> <provider-email>');
  process.exit(1);
}

const API = 'http://localhost:3000/api';
const admin = createClient(config.supabase.url, config.supabase.serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

async function tokenFor(email) {
  const link = await admin.auth.admin.generateLink({ type: 'magiclink', email });
  if (link.error) throw new Error(`generateLink(${email}): ${link.error.message}`);
  const anon = createClient(config.supabase.url, config.supabase.anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const session = await anon.auth.verifyOtp({
    type: 'magiclink',
    token_hash: link.data.properties.hashed_token,
  });
  if (session.error) throw new Error(`verifyOtp(${email}): ${session.error.message}`);
  return session.data.session.access_token;
}

async function call(method, path, token, body) {
  const res = await fetch(`${API}${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  if (!res.ok) {
    const error = new Error(`${method} ${path} -> ${res.status} ${text}`);
    error.status = res.status;
    throw error;
  }
  return text ? JSON.parse(text) : null;
}

const iso = (date) => `${date.toISOString().slice(0, 19)}Z`;
let failures = 0;
function check(label, ok, detail = '') {
  if (!ok) failures += 1;
  console.log(`   ${ok ? 'ok  ' : 'FAIL'} ${label}${detail ? ` (${detail})` : ''}`);
}

const customer = await tokenFor(customerEmail);
const provider = await tokenFor(providerEmail);
const providerAccount = await call('GET', '/providers/me', provider);

const customerBefore = await call('GET', '/notifications', customer);
const providerBefore = await call('GET', '/notifications', provider);

console.log('1. Customer asks the provider for a job');
const booking = await call('POST', '/bookings', customer, {
  provider_id: providerAccount.id,
  service_category: providerAccount.categories[0],
  description: 'Notification flow test.',
  address: '123 Main St, Sumner, WA 98390',
  latitude: 47.2032,
  longitude: -122.2401,
  estimated_duration_minutes: 60,
  asap: true,
});
const bookingId = booking.booking_id;

try {
  let providerFeed = await call('GET', '/notifications', provider);
  const request = providerFeed.notifications.find(
    (n) => n.booking_id === bookingId && n.type === 'booking_requested'
  );
  check('provider received "New job request"', Boolean(request), request?.body);
  check(
    'provider unread count went up by one',
    providerFeed.unread_count === providerBefore.unread_count + 1
  );
  let customerFeed = await call('GET', '/notifications', customer);
  check(
    'customer was not told about their own request',
    customerFeed.notifications.every((n) => n.booking_id !== bookingId)
  );

  console.log('\n2. Provider accepts');
  const firstArrival = new Date(Date.now() + 30 * 60 * 1000);
  await call('POST', `/bookings/${bookingId}/accept`, provider, {
    estimated_arrival_at: iso(firstArrival),
  });
  customerFeed = await call('GET', '/notifications', customer);
  const accepted = customerFeed.notifications.find(
    (n) => n.booking_id === bookingId && n.type === 'booking_accepted'
  );
  check('customer received "Request accepted"', Boolean(accepted), accepted?.body);
  check(
    'it carries the arrival time',
    accepted && new Date(accepted.data.estimated_arrival_at).getTime() === Date.parse(iso(firstArrival))
  );

  console.log('\n3. Provider changes their arrival time');
  const newArrival = new Date(Date.now() + 75 * 60 * 1000);
  await call('POST', `/bookings/${bookingId}/arrival`, provider, {
    estimated_arrival_at: iso(newArrival),
  });
  customerFeed = await call('GET', '/notifications', customer);
  const updated = customerFeed.notifications.find(
    (n) => n.booking_id === bookingId && n.type === 'arrival_updated'
  );
  check('customer received "Arrival time updated"', Boolean(updated), updated?.body);
  check(
    'it carries the new arrival time',
    updated && new Date(updated.data.estimated_arrival_at).getTime() === Date.parse(iso(newArrival))
  );
  const stored = await admin
    .from('booking_requests')
    .select('estimated_arrival_at')
    .eq('id', bookingId)
    .single();
  check(
    'the booking itself holds the new time',
    new Date(stored.data.estimated_arrival_at).getTime() === Date.parse(iso(newArrival))
  );
  check(
    'customer unread count went up by two',
    customerFeed.unread_count === customerBefore.unread_count + 2
  );

  console.log('\n4. Reading');
  await call('POST', '/notifications/read', customer, { ids: [accepted.id] });
  customerFeed = await call('GET', '/notifications', customer);
  check(
    'marking one read lowers the count by one',
    customerFeed.unread_count === customerBefore.unread_count + 1
  );
  check(
    'the other is still unread',
    customerFeed.notifications.find((n) => n.id === updated.id)?.read === false
  );
  try {
    await call('POST', '/notifications/read', customer, { ids: ['not-an-id'] });
    check('a bad id is refused', false);
  } catch (e) {
    check('a bad id is refused', e.status === 400);
  }
  providerFeed = await call('GET', '/notifications', provider);
  const theirs = new Set(providerFeed.notifications.map((n) => n.id));
  check(
    "nobody sees someone else's notifications",
    !theirs.has(accepted.id) && !theirs.has(updated.id)
  );

  console.log('\n5. After the job is done the arrival time is fixed');
  await call('POST', `/bookings/${bookingId}/complete`, provider, {});
  try {
    await call('POST', `/bookings/${bookingId}/arrival`, provider, {
      estimated_arrival_at: iso(new Date(Date.now() + 120 * 60 * 1000)),
    });
    check('changing a completed job is refused', false);
  } catch (e) {
    check('changing a completed job is refused', e.status === 409);
  }
} finally {
  console.log('\nCleaning up the test booking');
  const removed = await admin.from('booking_requests').delete().eq('id', bookingId);
  console.log(removed.error ? `   could not delete it: ${removed.error.message}` : '   deleted');
  const left = await admin
    .from('notifications')
    .select('id', { count: 'exact', head: true })
    .eq('booking_id', bookingId);
  console.log(`   notifications left for it: ${left.count ?? 'unknown'}`);
}

console.log(failures === 0 ? '\nAll checks passed.' : `\n${failures} check(s) FAILED.`);
process.exit(failures === 0 ? 0 : 1);
