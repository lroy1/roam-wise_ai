// Pure logic for the feasibility check. No network here, so it can be tested with fixtures.

export const TRIPS = {
  nyc: { from: ['ATW', 'GRB', 'MKE', 'ORD'], to: ['LGA', 'JFK', 'EWR'], out: '2027-06-06', back: '2027-06-09', adults: 2 },
  spain: { out: '2027-09-07', back: '2027-09-13', adults: 3 },
};

export const result = (id, title, status, facts = []) => ({ id, title, status, facts });

/** Flight itineraries from a SerpApi Google Flights response, with a price. */
export function itineraries(json) {
  return [...(json.best_flights ?? []), ...(json.other_flights ?? [])]
    .filter((f) => Number.isFinite(f.price) && f.flights?.length)
    .map((f) => ({
      price: f.price,
      origin: f.flights[0].departure_airport?.id,
      key: f.flights.map((s) => `${s.flight_number}@${s.departure_airport?.time}`).join('|'),
      departureToken: f.departure_token,
      bookingToken: f.booking_token,
    }));
}

export function byOrigin(items, wanted) {
  return Object.fromEntries(wanted.map((o) => {
    const prices = items.filter((i) => i.origin === o).map((i) => i.price);
    return [o, prices.length ? { count: prices.length, lowest: Math.min(...prices) } : null];
  }));
}

/** Same flights priced for 1 and 2 adults: does the price cover the party or one person? */
export function priceBasis(one, two) {
  const single = new Map(one.map((i) => [i.key, i.price]));
  const ratios = two.filter((i) => single.has(i.key)).map((i) => i.price / single.get(i.key)).sort((a, b) => a - b);
  if (!ratios.length) return { basis: 'unknown', matched: 0 };
  const median = ratios[Math.floor(ratios.length / 2)];
  const basis = median > 1.8 && median < 2.2 ? 'whole party' : median > 0.9 && median < 1.1 ? 'per person' : 'unknown';
  return { basis, matched: ratios.length, median: Number(median.toFixed(2)) };
}

/** Only a figure the provider labels "after taxes and fees" counts as all-in. */
export function stayTotal(p) {
  const after = p.total_rate?.extracted_after_taxes_fees;
  if (Number.isFinite(after)) return { amount: after, allIn: true };
  const shown = p.total_rate?.extracted_lowest;
  return Number.isFinite(shown) ? { amount: shown, allIn: false } : null;
}

export function hotelFacts(properties = []) {
  const priced = properties.filter((p) => stayTotal(p) !== null);
  const allIn = priced.filter((p) => stayTotal(p).allIn);
  return { listed: properties.length, priced: priced.length, allIn: allIn.length, priceList: priced };
}

export function nuiteeFacts(json) {
  const hotels = json.data ?? [];
  const rates = hotels.flatMap((h) => (h.roomTypes ?? []).flatMap((r) => r.rates ?? []));
  return {
    hotels: hotels.length,
    rates: rates.length,
    priced: rates.filter((r) => Number.isFinite(r.retailRate?.total?.[0]?.amount)).length,
    refundTerms: rates.filter((r) => r.cancellationPolicies?.refundableTag).length,
    // null means all taxes are included; an array itemises them. Missing entirely means unknown.
    taxTerms: rates.filter((r) => r.retailRate && 'taxesAndFees' in r.retailRate).length
      || rates.filter((r) => 'taxesAndFees' in r).length,
  };
}

/** Every link in the answer must be one the search really returned. */
export function checkLinks(text, searchedUrls) {
  const norm = (u) => u.replace(/[).,;\]>*"'`]+$/, '').replace(/\/$/, '');
  const known = new Set([...searchedUrls].map(norm));
  const cited = [...new Set((text.match(/https?:\/\/[^\s|<>]+/g) ?? []).map(norm))];
  return { cited, invented: cited.filter((u) => !known.has(u)) };
}

/** Find search results wherever they sit in the response. */
export function searchUrls(node, out = new Set()) {
  if (Array.isArray(node)) node.forEach((n) => searchUrls(n, out));
  else if (node && typeof node === 'object') {
    if (node.type === 'web_search_result' && node.url) out.add(node.url);
    Object.values(node).forEach((v) => searchUrls(v, out));
  }
  return out;
}

export function redact(text, secrets) {
  return secrets.filter((s) => s && s.length > 6).reduce((t, s) => t.split(s).join('[key hidden]'), String(text));
}

export function verdict(results) {
  const state = (id) => results.find((r) => r.id === id)?.status ?? 'skipped';
  const usable = (id) => ['pass', 'warn'].includes(state(id));
  // Any one flight source is enough; hotels and web research have one each.
  const need = { flights: ['nyc-flights', 'amadeus', 'ignav'], hotels: ['nyc-hotels'], web: ['web'] };
  const missing = Object.entries(need).filter(([, ids]) => !ids.some(usable)).map(([name]) => name);
  return missing.length ? { go: false, missing } : { go: true, missing: [] };
}

export function report(results, usage, when) {
  const icon = { pass: 'PASS', warn: 'CHECK', fail: 'FAIL', skipped: 'SKIPPED' };
  const v = verdict(results);
  return [
    `# Feasibility results, ${when}`, '',
    v.go ? '**GO: flights, hotels and web research all returned usable live data.**'
      : `**NOT YET: still missing ${v.missing.join(', ')}.**`, '',
    ...results.flatMap((r) => [`## ${icon[r.status]}: ${r.title}`, ...r.facts.map((f) => `- ${f}`), '']),
    `Used: ${usage.serpapi} SerpApi searches, ${usage.nuitee} Nuitee, ${usage.amadeus} Amadeus, ${usage.ignav} Ignav, about $${usage.claudeUsd.toFixed(3)} of Claude.`, '',
  ].join('\n');
}
