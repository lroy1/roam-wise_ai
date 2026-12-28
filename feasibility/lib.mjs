// Pure logic for the feasibility check. No network here, so it can be tested with fixtures.

export const TRIPS = {
  nyc: { from: ['ATW', 'GRB', 'MKE', 'ORD'], out: '2027-06-06', back: '2027-06-09', nights: 3, adults: 2, maxNight: 300 },
  spain: { out: '2027-09-07', back: '2027-09-13', adults: 3, villaIn: '2027-09-10', villaNights: 3 },
  // A sample of places for "where can we go for $2,500?". The app will use a longer, editable list.
  discover: { from: 'ORD', to: ['CHS', 'SAV', 'MSY', 'SAF', 'SJU'], out: '2027-04-23', back: '2027-04-26', adults: 2 },
};

// Nuitee property type numbers, from docs.nuitee.com, checked 2026-12-28.
export const VILLA_TYPES = [213, 220, 250]; // villas, holiday homes, private vacation homes

export const result = (id, title, status, facts = []) => ({ id, title, status, facts });
export const lowest = (list) => (list.length ? Math.min(...list) : null);

/** Do two adults cost about twice as much as one on the same cheapest search? */
export function priceBasis(one, two) {
  if (!one || !two) return { basis: 'unknown' };
  const ratio = Number((two / one).toFixed(2));
  return { ratio, basis: ratio > 1.8 && ratio < 2.2 ? 'whole party' : ratio > 0.9 && ratio < 1.1 ? 'per person' : 'unknown' };
}

/**
 * Reads a Nuitee rates response. Per their docs: null taxesAndFees means everything is included,
 * and an entry with included:false is paid at the property, so it is added here.
 * If the field is missing altogether, the total is not called all-in.
 */
export function stays(json) {
  return (json.data ?? []).flatMap((hotel) => {
    const rates = (hotel.roomTypes ?? []).flatMap((r) => r.rates ?? []).flatMap((rate) => {
      const paid = rate.retailRate?.total?.[0]?.amount;
      if (!Number.isFinite(paid)) return [];
      const holder = rate.retailRate && 'taxesAndFees' in rate.retailRate ? rate.retailRate : rate;
      const known = 'taxesAndFees' in holder;
      const later = (holder.taxesAndFees ?? []).filter((t) => t.included === false).reduce((sum, t) => sum + (t.amount ?? 0), 0);
      return [{ total: paid + later, allIn: known, refund: rate.cancellationPolicies?.refundableTag, room: rate.name ?? '', board: rate.boardName ?? '' }];
    });
    return rates.length ? [{ hotelId: hotel.hotelId, cheapest: rates.reduce((a, b) => (b.total < a.total ? b : a)), rates }] : [];
  });
}

/**
 * Reads a Parallel hotel response. Its docs say total_price "can include" taxes and fees,
 * so a total from here is never called all-in.
 */
export function sellerStays(results) {
  return results.map((h) => {
    const offers = h.offers ?? [];
    const totals = [h, ...offers].filter((o) => (o.currency ?? h.currency) === 'USD' && o.total_price > 0).map((o) => o.total_price);
    return { total: lowest(totals), sellers: offers.map((o) => o.seller).filter(Boolean), pool: (h.amenities ?? []).some((a) => /\bpool\b(?! table)/i.test(a)) };
  });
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
  const usable = (id) => ['pass', 'warn'].includes(results.find((r) => r.id === id)?.status);
  // Any one flight source is enough; hotels and web research have one each.
  const need = { flights: ['ignav', 'amadeus'], hotels: ['hotels'], 'web research': ['web'] };
  const missing = Object.entries(need).filter(([, ids]) => !ids.some(usable)).map(([name]) => name);
  // Test-key hotel rates prove the connection, not the data.
  if (results.find((r) => r.id === 'hotels')?.sandbox) missing.push('live hotel rates (production Nuitee key)');
  return { go: !missing.length, missing };
}

export function report(results, usage, when) {
  const icon = { pass: 'PASS', warn: 'CHECK', fail: 'FAIL', skipped: 'SKIPPED' };
  const v = verdict(results);
  return [
    `# Feasibility results, ${when}`, '',
    v.go ? '**GO: flights, hotels and web research all returned usable live data.**' : `**NOT YET: still missing ${v.missing.join(', ')}.**`, '',
    ...results.flatMap((r) => [`## ${icon[r.status]}: ${r.title}`, ...r.facts.map((f) => `- ${f}`), '']),
    `Used: ${usage.ignav} Ignav requests, ${usage.amadeus} Amadeus, ${usage.nuitee} Nuitee, ${usage.parallel} Parallel, about $${usage.claudeUsd.toFixed(3)} of Claude.`, '',
  ].join('\n');
}
