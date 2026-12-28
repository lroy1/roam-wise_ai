// All data here is invented for testing. None of it is a real fare or rate.
import test from 'node:test';
import assert from 'node:assert/strict';
import { run } from './check.mjs';
import { priceBasis, checkLinks, searchUrls, byOrigin, stayTotal } from './lib.mjs';

const KEYS = { SERPAPI_API_KEY: 'serp-secret-key', NUITEE_API_KEY: 'prod-secret-key', AMADEUS_API_KEY: 'ama-secret-key', IGNAV_API_KEY: 'ign-secret-key', ANTHROPIC_API_KEY: 'ant-secret-key' };
const flight = (id, price, extra = {}) => ({ price, flights: [{ flight_number: `XX ${id}`, departure_airport: { id, time: 't' } }], ...extra });
const property = { total_rate: { extracted_lowest: 840, extracted_after_taxes_fees: 840 }, property_token: 'p', amenities: ['Pool'] };
const goodClaude = async () => ({ text: 'Offer https://example.com/a.', urls: new Set(['https://example.com/a']), searches: 1, costUsd: 0.02, stop: 'end_turn' });

function fakeFetch({ onlyChicago = false, fail = false, noAppleton = false } = {}) {
  const calls = [];
  const fn = async (url, init) => {
    calls.push({ url: String(url), init });
    const reply = (body, status = 200) => new Response(JSON.stringify(body), { status });
    if (fail) return reply({ error: 'Invalid API key: serp-secret-key' }, 401);
    if (url.includes('api.amadeus.com')) {
      const origin = new URL(url).searchParams.get('origins');
      if (noAppleton && origin.startsWith('ATW')) return reply({ results: [], errors: { DL: '120 - none' } });
      return reply({ results: [{ merchant: 'DL', deep_link: 'https://x', fare: { currency: 'USD', itinerary_price: { total_fare: 410.5 } } }] });
    }
    if (url.includes('ignav.com')) return reply({ itineraries: [{ price: { amount: 400, currency: 'USD', status: 'verified' }, outbound: { carrier: 'Test Air' } }] });
    if (url.includes('liteapi')) return reply({ data: [{ roomTypes: [{ rates: [{ retailRate: { total: [{ amount: 900 }] }, taxesAndFees: null, cancellationPolicies: { refundableTag: 'RFN' } }] }] }] });
    const q = new URL(url).searchParams;
    if (q.get('engine') === 'google_travel_explore') return reply({ destinations: [{ flight_price: 100, hotel_price: 90 }] });
    if (q.get('engine') === 'google_hotels') return q.get('property_token') ? reply({ prices: [{ link: 'x', free_cancellation: true }] }) : reply({ properties: Array(6).fill(property) });
    if (q.get('booking_token')) return reply({ booking_options: [{ together: { booking_request: { url: 'x' }, baggage_prices: ['1 free carry-on'] } }] });
    if (q.get('departure_token')) return reply({ best_flights: [flight('LGA', 300, { booking_token: 'b' })] });
    const n = Number(q.get('adults'));
    const from = (q.get('departure_id') ?? 'ORD').split(',');
    const shown = onlyChicago && from.length > 1 ? ['ORD'] : from;
    return reply({ best_flights: shown.map((o) => flight(o, 150 * n, { departure_token: 'd' })) });
  };
  return { fn, calls };
}
const go = (opts, env = KEYS, askClaude = goodClaude) => { const f = fakeFetch(opts); return run({ env, fetch: f.fn, askClaude, log() {} }).then((r) => ({ ...r, calls: f.calls })); };
const status = (r, id) => r.results.find((x) => x.id === id).status;

test('healthy providers give a GO within the search limit', async () => {
  const r = await go();
  assert.deepEqual(r.results.filter((x) => x.status !== 'pass'), []);
  assert.match(r.text, /\*\*GO/);
  assert.ok(r.usage.serpapi <= 12);
});
test('airports crowded out of the combined search are searched alone', async () => {
  const r = await go({ onlyChicago: true });
  assert.equal(status(r, 'nyc-flights'), 'pass');
  assert.ok(r.usage.serpapi <= 12, `used ${r.usage.serpapi}`);
  assert.equal(r.results.filter((x) => x.status === 'fail').length, 0, 'the limit must leave room for every check');
});
test('missing keys are skipped, never replaced by pretend data', async () => {
  const r = await go({}, {});
  assert.ok(r.results.every((x) => x.status === 'skipped'));
  assert.equal(r.calls.length, 0);
  assert.match(r.text, /NOT YET/);
});
test('failures are reported and keys never reach the report', async () => {
  const r = await go({ fail: true });
  assert.equal(status(r, 'nyc-flights'), 'fail');
  for (const k of Object.values(KEYS)) assert.ok(!JSON.stringify(r.text).includes(k));
});
test('a sandbox hotel key is not mistaken for live data', async () => {
  assert.equal(status(await go({}, { ...KEYS, NUITEE_API_KEY: 'sand_123456' }), 'nuitee'), 'warn');
});
test('a link Claude did not find is flagged', async () => {
  const bad = async () => ({ ...(await goodClaude()), text: 'https://example.com/a and https://example.com/made-up' });
  assert.equal(status(await go({}, KEYS, bad), 'web'), 'warn');
});
test('a hotel total without tax information is not called all-in', () => {
  assert.equal(stayTotal({ total_rate: { extracted_lowest: 700 } }).allIn, false);
  assert.equal(stayTotal({}), null);
});
test('flights can pass without SerpApi, but hotels still need it', async () => {
  const r = await go({}, { ...KEYS, SERPAPI_API_KEY: '' });
  assert.equal(status(r, 'amadeus'), 'pass');
  assert.match(r.text, /still missing hotels\./);
});
test('an airport a flight source does not cover is reported, not hidden', async () => {
  const r = await go({ noAppleton: true });
  const a = r.results.find((x) => x.id === 'amadeus');
  assert.equal(a.status, 'warn');
  assert.ok(a.facts.includes('ATW: nothing found'));
  const sent = r.calls.find((c) => c.url.includes('amadeus')).url;
  assert.ok(sent.includes('ATW%2B'), 'the airport-only marker must be encoded');
});
test('helpers', () => {
  const i = (key, price) => ({ key, price, origin: 'ORD' });
  assert.equal(priceBasis([i('a', 100)], [i('a', 200)]).basis, 'whole party');
  assert.equal(priceBasis([i('a', 100)], [i('a', 101)]).basis, 'per person');
  assert.equal(priceBasis([i('a', 100)], [i('b', 200)]).basis, 'unknown');
  assert.equal(byOrigin([i('a', 9)], ['ORD', 'ATW']).ATW, null);
  assert.deepEqual(checkLinks('see (https://x.com/a/).', new Set(['https://x.com/a'])).invented, []);
  assert.deepEqual([...searchUrls([{ content: [{ type: 'web_search_result', url: 'u' }] }])], ['u']);
});
