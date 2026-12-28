# Architecture

Status: design. Only the feasibility check and the draft database schema exist. The schema has been run and tested on Postgres 16 with a stand-in for Supabase, not on Supabase itself.

## Shape

One repository, one TypeScript codebase, one container image started two ways: as the API and as the worker.

```mermaid
flowchart LR
  B["Browser: React + Vite"] -->|"login, read own rows"| S[("Supabase: Postgres + Auth")]
  B -->|"start research, edit trip"| A["API: Node + Fastify"]
  A -->|"add tasks"| S
  A -->|"start"| W["Worker: same image"]
  C["Hourly schedule"] -->|"start"| W
  W -->|"claim tasks, save offers"| S
  W --> P["Provider adapters"]
  W --> L["Claude API"]
  P --> X["Amadeus, Ignav, SerpApi, Nuitee, Google, Frankfurter"]
  W -->|"alerts"| R["Resend"]
```

| Part | Choice | Why |
|---|---|---|
| Web | React, Vite, TypeScript, Tailwind, shadcn/ui | You know it |
| API and worker | Node 22, Fastify, Zod | Plain TypeScript, small, well established |
| Data and login | Supabase Postgres, Auth, row-level security | You know it; free to start |
| Job queue | A Postgres table with leases | No extra service. About 20 lines of SQL, already tested |
| Hosting | Azure Container Apps: API scales to zero, worker is a scheduled and on-demand Job | Your home ground. [Free monthly grant](https://azure.microsoft.com/en-us/pricing/details/container-apps/) of 180,000 vCPU-seconds and 2 million requests |
| Image registry | GitHub Container Registry | Avoids paying for Azure Container Registry |
| Email | Resend | Free tier is ample |

Nothing is hosted until the end of Milestone 1. Before that it runs on your Mac.

### Why not Supabase Edge Functions for research

They stop after [150 seconds on the free plan](https://supabase.com/docs/guides/functions/limits), with 2 seconds of CPU. A research run can outlast that.

### Why not Supabase Cron

You asked for it, and it would work, but it only starts things: a worker would still be needed to do the checking. The worker already needs a schedule for recovering crashed tasks, so one hourly schedule does both and there is one place to look when an alert fails. The "what is due" logic lives in a SQL function, so switching to Supabase Cron later is a one-line job.

## How a research run works

```mermaid
sequenceDiagram
  participant U as You
  participant A as API
  participant Q as Postgres
  participant W as Worker
  participant P as Providers
  U->>A: "NYC, June 6 to 9, two of us..."
  A->>A: Claude turns it into a structured trip
  A->>U: Confirm what I understood
  U->>A: Go
  A->>Q: Save run and tasks, with a spending cap
  par Independent tasks
    W->>P: Flights
    W->>P: Hotels
    W->>P: Web: deals, food, events
  end
  W->>W: Normalise, remove duplicates, verify (code)
  W->>W: Build and cost combinations (code)
  W->>W: Claude explains the trade-offs using offer IDs only
  W->>Q: Save options
  Q-->>U: Progress as each task finishes
```

**The rule that prevents invented prices:** Claude never writes a price into the database or the page. It receives offers with IDs and answers with IDs and prose. Code looks up each ID and prints the stored price. An unknown ID, or a money amount in the prose, fails validation.

## The eight roles

| Role | Built as | Uses Claude? |
|---|---|---|
| Orchestrator | Fixed plan template per trip type, plus the task queue | Only to understand the request |
| Flight Hunter | Provider adapters, filters, door-to-door cost | No |
| Accommodation Research | Adapters, duplicate matching | Only for unclear name matches and complaint themes |
| Deal Detective | Web search and fetch, extracted into a strict format | Yes |
| Local Experience | Web search, later Google Places | Yes |
| Budget Optimization | Pure functions on whole cents | No |
| Itinerary Architect | Claude proposes; code checks hours, travel time and locks | Yes |
| Price Monitoring | Scheduled code | No |
| Verification | Code checks, plus Claude only when two sources conflict | Rarely |

We own the control flow rather than handing Claude an open-ended loop. Steps are predictable, each can be retried, and cost has a ceiling. Anthropic's hosted agents were considered and suit open-ended work better ([DECISIONS.md](DECISIONS.md), D5).

### Models

Set by environment variable, never in code.

| Variable | Start with | For | Price per million tokens, in / out |
|---|---|---|---|
| `CLAUDE_MODEL_REASONING` | `claude-opus-5-6` | Intake, trade-offs, itinerary | $4 / $20 |
| `CLAUDE_MODEL_EXTRACTION` | `claude-haiku-5-5` | Reading pages into structured records | $0.10 / $0.50 up to 100,000 tokens |

If a test set shows Sonnet 5.6 ($2 / $10) does the reasoning equally well, switch.

**Estimated cost per full run: about $0.50.** Assumes 35,000 in and 9,000 out on Opus ($0.32), 12 web searches ($0.12) and 200,000 in and 12,000 out on Haiku across several calls ($0.03). This is arithmetic from list prices, not a measurement. The default cap is $1.50 a run and $15 a month.

## Finding, comparing and verifying prices

1. **Discover.** Search for the exact dates and party. Search the likely nearby dates only if the trip is flexible.
2. **Normalise.** Convert each result to one offer format: whole-party total, currency, what tax is included, bags, refund terms, seller, link, time.
3. **Match equivalents.** Each offer gets an *equivalence key*. Prices are compared only within the same key.
   - Flight: airports, dates, cabin, party, bags, stops
   - Hotel: property, room class, dates, guests, meals, refundable or not, tax scope
4. **Verify the finalists.** Re-price the top three flights and top five hotels at the booking-options step. Check the dates and party in the response match the request. Get a second provider's view where one exists.
5. **Label.** Live, recently observed, estimate, unverified or unavailable.
6. **Show disagreement.** If two sources differ by more than 5% for the same key, show both and the likely reason.

**Fees unknown is not fees zero.** Missing bag or tax data stays "unknown" and lowers the option's confidence.

**Deals** start as *unverified*. An official brand page makes them *advertised*. Membership or card conditions make them *eligibility restricted*. A past end date makes them *expired*. The database refuses *validated* without a record of who validated it and when.

## Price monitoring

- The worker wakes hourly, asks Postgres which watches are due, and checks them with ordinary code. No AI call.
- **Pace follows the calendar.** Every 3 days when the trip is over 120 days out, daily inside 120, twice daily for the 14 days before a free-cancellation deadline. You can override it; the minimum gap is 6 hours.
- **Quota first.** Before each check, compare the month's usage with the provider's allowance. If it is running short, slow the least urgent watches and say so in the app.
- **Alert when** an equivalent price is at or below target, confirmed by a second fetch that skips the cache.
- **One alert per crossing.** After alerting, the watch disarms until the price rises 3% above target. A unique key in the database blocks duplicates even if two workers collide.
- **Missing is not cheap.** No result is recorded as unavailable and never as a drop. Three failures in a row send one "this watch is broken" email.

## Database

22 tables from your brief plus a usage ledger: [docs/database/schema.sql](docs/database/schema.sql).

```mermaid
erDiagram
  APP_USERS ||--o{ TRIPS : owns
  TRIPS ||--o{ TRIP_CONSTRAINTS : has
  TRIPS ||--o{ RESEARCH_RUNS : has
  RESEARCH_RUNS ||--o{ RESEARCH_TASKS : contains
  SOURCE_REFERENCES ||--o{ FLIGHT_OFFERS : proves
  SOURCE_REFERENCES ||--o{ ACCOMMODATION_OFFERS : proves
  TRIPS ||--o{ FLIGHT_OFFERS : has
  ACCOMMODATIONS ||--o{ ACCOMMODATION_OFFERS : priced_as
  TRIPS ||--o{ ACCOMMODATION_OFFERS : has
  TRIPS ||--o{ ITINERARIES : has
  ITINERARIES ||--o{ ITINERARY_ITEMS : contains
  TRIPS ||--o{ PRICE_WATCHLISTS : has
  PRICE_WATCHLISTS ||--o{ PRICE_OBSERVATIONS : records
  PRICE_WATCHLISTS ||--o{ NOTIFICATIONS : triggers
```

Rules the database itself enforces: money is whole cents; an offer needs a source; a row cannot point at another user's trip; users see only their own rows and cannot raise their own spending cap; a run cannot exceed its budget; duplicate alerts are impossible.

## Reliability

| Risk | Handling |
|---|---|
| Worker crashes mid-task | Task lease expires after 3 minutes and another worker takes it; 4 attempts at most |
| Provider slow or down | 20 second timeout, retry with growing delays, then mark that task blocked and finish the rest |
| Run partly fails | Status is "partial", the gap is shown, and that task can be retried alone |
| Double click or double schedule | Unique idempotency key per task |
| Runaway spend | Money is reserved in the database *before* each paid call |
| Provider changes its format | Responses are validated on arrival; saved samples are replayed in tests |

## Security

- API keys live in Azure secrets and a local `.env` that Git ignores. The browser only gets Supabase's public key.
- **Web pages are data, never instructions.** The step that reads pages has no other tools and no secrets, and can only return a fixed format. Links are kept only if they appeared in the search results.
- No code path can buy, change or cancel anything.
- Free-text from pages is displayed as text, never as HTML.

## Monthly cost

| | Start | Heavier use |
|---|---|---|
| Claude, 10 / 25 runs | about $5 | about $13 |
| SerpApi | $0 | $25 |
| Supabase | $0 | $0 |
| Azure, Resend, Nuitee, Google, Frankfurter | $0 expected | $0 expected |
| **Total** | **about $5** | **about $38** |

SerpApi's paid plan becomes less likely with flights on Amadeus or Ignav. Supabase Pro ($25) *and* SerpApi Starter ($25) together with Claude pass $50, so take one at a time. Supabase Free [pauses after a week without enough activity](https://supabase.com/docs/guides/platform/free-project-pausing) and has no automatic backups. The worker's daily queries should keep it awake, but Supabase does not promise that. A weekly database export covers the backup gap.

## Path to a commercial product

Already in the design: per-user isolation, per-user limits, a cost ledger. Needed later: a licensed flight source, review of every provider's terms, billing, and Supabase Pro.
