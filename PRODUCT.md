# Product requirements

Status: agreed scope for the first version. Nothing here is built yet. See [PROGRESS.md](PROGRESS.md).

## What Roamwise is

An independent travel advisor that finds the best **whole trip** for the money, shows its evidence, and keeps watching prices after you stop looking. It takes no commission and never books anything for you.

## Assumptions we are challenging

1. **"Eight AI agents."** Only four jobs need language-model judgement: understanding the request, reading the web, judging trade-offs and writing the plan. Flight search, hotel search, budget maths, monitoring and most verification are ordinary code. That is cheaper, testable, and cannot invent a price. The eight roles survive as modules.
2. **"It will find working promo codes."** It can find *advertised* codes. Only a checkout proves one works, so "validated" needs your confirmation or a provider quote. The savings that matter will mostly come from airport choice, dates, refundable rebooking and all-in comparison.
3. **"Compare everything."** Flight-inclusive packages, member-only rates and some airlines will be missing. The app must say what it did not check.
4. **"Monitoring comes at Milestone 5."** Price history only exists from the day we start recording. Your first trip is in June, so a basic watch moves up to Milestone 3.
5. **"This can become a SaaS."** Possibly, but not on scraped data. Replacing the flight source is a gate before charging anyone.

## Your trips, honestly

- **New York, 6 to 9 June 2027** runs Sunday to Wednesday, 3 nights. Best first test: the data is richest here. I treat $250 to $300 a night as the **all-in** price unless you change it. Adda is now in the East Village.
- **Spain, 7 to 13 September 2027.** An overnight flight on Tuesday the 7th lands on the 8th, leaving **5 nights** on the ground. Split across two bases plus a transfer, a spa day and a boat day, that is tight on time as well as on $1,500 to $2,000 each. The app must be willing to say so and price three versions: Mallorca only, Barcelona only, and both.
- **Flexible romantic getaway, $2,500 for two.** Tests destination discovery and the budget logic.
- **Universal Orlando and Cancun.** Both depend on packages no accessible API sells. We support them with hotel and flight data plus advertised prices from official pages, labelled as such.

## MVP

**One sentence:** type a trip, get three complete costed options built from traceable prices, then get one email when the price you care about drops.

### In

| # | Requirement | Done when |
|---|---|---|
| R1 | Create a trip from a sentence or a form, then confirm what was understood | Scenario A text yields the right dates, party, airports, budget and hard limits; one question at most |
| R2 | Flights from several home airports, compared door to door | Each option includes fare, bags, driving, parking and total hours; unknowns are shown as unknown |
| R3 | Hotels with all-in totals | Every price shows tax scope, refund terms, seller, link and time checked |
| R4 | Three options: lowest cost, best experience, best within budget | Totals add up exactly; hard limits always hold; an impossible budget gets the smallest fixes |
| R5 | Evidence for every price | No source record means the offer cannot be saved |
| R6 | Visible progress and spend | Each step shows running, done, blocked or failed; one step can be retried alone |
| R7 | Price watch with one email per crossing | Scenario D passes, including no duplicate after a forced double run |
| R8 | Day-by-day plan with locks | Locked items survive a regenerate |
| R9 | Editable preferences | Explicit and inferred are separate; both can be deleted |
| R10 | Clearly separate demo mode | Demo rows can never appear in a live trip |

### Not in the first version

Booking, payments, group accounts, native apps, loyalty points valuation, billing, and any source that needs a partnership.

## What makes it different

Existing tools compare tickets. These four use data we will already have, in the order I would build them:

1. **Door-to-door airport comparison.** Appleton at $420 can beat Chicago at $290 once fuel, parking, a pre-dawn drive and your time are counted. Few tools answer this, and you hit it on every trip. (Illustrative figures, not quotes.)
2. **The price of a preference.** "The private pool adds $X each. Leaving Monday saves $Y." Re-run the budget with one rule relaxed and show the difference.
3. **Rebooking watch.** After you book something refundable, keep looking for the same room and terms for less, and alert you before the free-cancellation deadline.
4. **Whole-trip watch.** Alert on the total, not the flight alone. A fare drop that coincides with a hotel jump is not a deal.

Later: girls'-trip voting and cost splitting; Oreo mode (pet fees against boarding costs); a "book now or wait" signal from observed price history, never presented as a prediction we cannot support.

## Rules for prices

| Label | Meaning |
|---|---|
| Live quote | Returned by a provider for these exact dates and party, less than 60 minutes ago |
| Recently observed | The same, but older. Shows its age |
| Estimate | Calculated or typical. Never mixed silently into a "live" total |
| Unverified | Found on a page, terms not confirmed |
| Unavailable | We looked and got nothing, or the provider failed |

A trip total takes the **weakest** label of its parts, for example "82% live, 18% estimated".

## Success for the personal phase

- You plan the June trip in it and trust it enough to book.
- Spot checks of 20 prices against the seller's page: at least 18 within 2% or correctly labelled as changed.
- Running cost below $50 a month, typically below $10.
- Zero invented prices, links or codes. One is a stop-the-line bug.
