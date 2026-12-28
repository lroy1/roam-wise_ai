// All data here is invented for testing. None of it is a real fare or rate.
import test from 'node:test';
import assert from 'node:assert/strict';
import { run } from './check.mjs';
import { priceBasis, checkLinks, searchUrls, stays, sellerStays } from './lib.mjs';

const KEYS = { NUITEE_API_KEY: 'prod-secret-key', AMADEUS_API_KEY: 'ama-secret-key', IGNAV_API_KEY: 'ign-secret-key', PARALLEL_API_KEY: 'par-secret-key', ANTHROPIC_API_KEY: 'ant-secret-key' };
const goodClaude = async () => ({ text: 'Offer https://example.com/a.', urls: new Set(['https://example.com/a']), searches: 1, costUsd: 0.02, stop: 'end_turn' });
const hotel = (id, amount, taxes) => ({ hotelId: id, roomTypes: [{ rates: [{ name: 'Room', retailRate: { total: [{ amount }] }, ...(taxes === undefined ? {} : { taxesAndFees: taxes }), cancellationPolicies: { refundableTag: 'RFN' } }] }] });

function fakeFetch({ fail = false, gap = '', noTax = false } = {}) {
  const calls = [];
  const fn = async (url, init) => {
    const body = init?.body ? JSON.parse(init.body) : {};
    calls.push({ url: String(url), body });
    const reply = (data, status = 200) => new Response(JSON.stringify(data), { status });
    if (fail) return reply({ error: 'Invalid key: ign-secret-key prod-secret-key ama-secret-key par-secret-key' }, 401);
    if (url.endsWith('/v1/hotels/search')) return reply({ results: [{ currency: 'USD', total_price: 900, amenities: ['Outdoor pool'], offers: [{ seller: 'Test Seller', currency: 'USD', total_price: 850 }] }] });
    if (url.endsWith('/v1/flights/search')) return reply({ results: [{}, { price: 390 }] }); // the first has no known fare
    if (url.includes('api.amadeus.com')) {
      if (gap && new URL(url).searchParams.get('origins').startsWith(gap)) return reply({ results: [], errors: { DL: '120 - none' } });
      return reply({ results: [{ merchant: 'DL', deep_link: 'https://x', fare: { currency: 'USD', itinerary_price: { total_fare: 410.5 } } }] });
    }
    if (url.endsWith('booking-links')) return reply({ booking_options: [{ legs: ['outbound', 'inbound'], links: [{ url: 'https://x', specificity: 'exact_flight' }] }] });
    if (url.includes('ignav.com')) {
      if (gap && body.origin === gap) return reply({ itineraries: [] });
      return reply({ itineraries: [{ ignav_id: 'i', price: { amount: 200 * body.adults, currency: 'USD', status: 'verified' }, outbound: { carrier: 'Test Air' } }] });
    }
    return reply({ data: Array.from({ length: 6 }, (_, i) => hotel(`h${i}`, 800, noTax ? undefined : null)) });
  };
  return { fn, calls };
}
const go = (opts, env = KEYS, askClaude = goodClaude) => { const f = fakeFetch(opts); return run({ env, fetch: f.fn, askClaude, log() {} }).then((r) => ({ ...r, calls: f.calls })); };
const find = (r, id) => r.results.find((x) => x.id === id);

test('healthy providers give a GO within the promised number of calls', async () => {
  const r = await go();
  assert.match(r.text, /\*\*GO/);
  assert.equal(find(r, 'ignav').status, 'pass');
  assert.equal(find(r, 'hotels').status, 'pass');
  assert.ok(r.usage.ignav <= 12 && r.usage.amadeus <= 5 && r.usage.nuitee <= 2 && r.usage.parallel <= 6, JSON.stringify(r.usage));
});
test('the check works without the optional Amadeus key', async () => {
  const r = await go({}, { ...KEYS, AMADEUS_API_KEY: '' });
  assert.equal(find(r, 'amadeus').status, 'skipped');
  assert.match(r.text, /\*\*GO/);
});
test('Parallel is optional, and on its own can never give a GO', async () => {
  const without = await go({}, { ...KEYS, PARALLEL_API_KEY: '' });
  assert.equal(find(without, 'parallel-stays').status, 'skipped');
  assert.match(without.text, /\*\*GO/);
  const only = await go({}, { PARALLEL_API_KEY: KEYS.PARALLEL_API_KEY });
  assert.equal(find(only, 'parallel-stays').status, 'warn');
  assert.match(only.text, /NOT YET/);
});
test('Parallel totals: cheapest seller wins, other currencies and missing prices are ignored', () => {
  const [a, b] = sellerStays([
    { currency: 'USD', total_price: 900, offers: [{ seller: 'A', currency: 'USD', total_price: 850 }, { seller: 'B', currency: 'EUR', total_price: 10 }] },
    { currency: 'USD', amenities: ['Pool table'] }]);
  assert.equal(a.total, 850);
  assert.equal(b.total, null);
  assert.equal(b.pool, false);
});
test('missing keys are skipped, never replaced by pretend data', async () => {
  const r = await go({}, {});
  assert.ok(r.results.every((x) => x.status === 'skipped'));
  assert.equal(r.calls.length, 0);
  assert.match(r.text, /NOT YET/);
});
test('failures are reported and keys never reach the report', async () => {
  const r = await go({ fail: true });
  assert.equal(find(r, 'ignav').status, 'fail');
  for (const k of Object.values(KEYS)) assert.ok(!r.text.includes(k));
});
test('test hotel rates can never produce a GO', async () => {
  const r = await go({}, { ...KEYS, NUITEE_API_KEY: 'sand_123456' });
  assert.equal(find(r, 'hotels').status, 'warn');
  assert.match(r.text, /NOT YET: still missing live hotel rates/);
});
test('an airport without fares is reported, not hidden', async () => {
  const r = await go({ gap: 'ATW' });
  for (const id of ['ignav', 'amadeus']) {
    assert.equal(find(r, id).status, 'warn');
    assert.ok(find(r, id).facts.includes('ATW: nothing found'));
  }
  assert.ok(r.calls.find((c) => c.url.includes('amadeus')).url.includes('ATW%2B'), 'the airport-only marker must be encoded');
});
test('hotel totals add fees paid at the property, and unknown tax is never all-in', async () => {
  const [a] = stays({ data: [hotel('a', 600, [{ included: true, amount: 80 }, { included: false, amount: 45 }])] });
  assert.equal(a.cheapest.total, 645);
  assert.equal(a.cheapest.allIn, true);
  assert.equal(stays({ data: [hotel('b', 600)] })[0].cheapest.allIn, false);
  assert.deepEqual(stays({ data: [{ hotelId: 'c', roomTypes: [] }] }), []);
  assert.equal(find(await go({ noTax: true }), 'hotels').status, 'warn');
});
test('a link Claude did not find is flagged', async () => {
  const bad = async () => ({ ...(await goodClaude()), text: 'https://example.com/a and https://example.com/made-up' });
  assert.equal(find(await go({}, KEYS, bad), 'web').status, 'warn');
});
test('helpers', () => {
  assert.equal(priceBasis(100, 200).basis, 'whole party');
  assert.equal(priceBasis(100, 101).basis, 'per person');
  assert.equal(priceBasis(null, 200).basis, 'unknown');
  assert.deepEqual(checkLinks('see (https://x.com/a/).', new Set(['https://x.com/a'])).invented, []);
  assert.deepEqual([...searchUrls([{ content: [{ type: 'web_search_result', url: 'u' }] }])], ['u']);
});
