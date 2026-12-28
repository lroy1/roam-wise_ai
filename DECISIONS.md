# Decisions

Newest questions at the bottom. "Lavanya" means she decided; "Default" means a practical choice that is easy to change.

| # | Decision | Why | By | Revisit when |
|---|---|---|---|---|
| D1 | Prove the data first. A Milestone 0 gate sits before any app code | A travel app without prices is a demo | Lavanya | Gate passes |
| D2 | Providers sit behind adapters; none is required | The best free flight API closed in July 2026 | Default | |
| D3 | ~~SerpApi allowed for personal use only~~ | Replaced by D14 | Lavanya, 2026-12-28 | |
| D4 | Nuitee is the main hotel and villa source, always labelled as one seller and shown beside the hotel's own site | Self-serve, free to search, and has a booking page we can link to. Was a benchmark only while SerpApi was in the plan | Default, revised 2026-12-28 | If its prices often lose to direct booking |
| D5 | Our code controls the workflow; Claude does four judgement tasks. Not Anthropic's hosted agents | Fixed steps, a hard cost ceiling, per-step retry, and no invented prices. Hosted agents suit open-ended work and add session charges | Default | If research needs open-ended exploration |
| D6 | Opus 5.6 reasons, Haiku 5.5 reads pages. Both set by environment variable | About $0.50 a run by list price | Default | When a test set exists |
| D7 | One codebase and image: API plus worker on Azure Container Apps; jobs queued in Postgres | Free grant, familiar to Lavanya, outlasts Supabase's 150 second function limit | Default | |
| D8 | The worker's hourly schedule replaces Supabase Cron | One schedule covers both monitoring and crash recovery | Default, differs from the brief | |
| D9 | A basic price watch moves from Milestone 5 to Milestone 3 | History starts only when recording starts, and June is close | Default, differs from the brief | |
| D10 | Claude refers to offers by ID and never writes prices | Makes invented prices structurally hard | Default | Never |
| D11 | "Validated" deals need a real checkout or provider quote | Codes cannot honestly be tested automatically | Default | Never |
| D12 | Flights: Amadeus Travel Builder first when available, Ignav for everything else. Parallel Flights is a cross-check only | No single source covers every airline. Ignav is held to personal use until it names its source | Default, 2026-12-28 | After the data check, or if the Amadeus seat is refused |
| D13 | No AI agent browsing Google or airline sites for prices | Terms, bot checks, cost, and misread prices | Default, 2026-12-28 | |
| D14 | SerpApi dropped, and no other scraping reseller takes its place | Sign-up failed and Lavanya did not trust it. The rest of the plan covers most of its jobs | Lavanya (dropping it); Default (no substitute), 2026-12-28 | If villas prove too thin |
| D15 | Open-destination search prices our own list of places | Needs no extra provider, and every price is live | Default, 2026-12-28 | |
| D16 | Parallel is an optional second opinion on hotels and villas. Live display only, nothing stored, never required. Corrects the earlier rejection, which looked only at its flights | It compares sellers and lists rentals, but hides its source and restricts reuse of results | Proposed, 2026-12-28; Lavanya decides by adding a key or not | After the data check, or when Parallel answers on source and storage |

## Assumptions to correct if wrong

- The New York hotel target of $250 to $300 a night is all-in, taxes and fees included.
- You drive to the airport and park. Cost per mile and value of an hour are editable preferences, blank until you set them.
- Spain budget is per person and includes flights, stays, spa and boat.

## Open

| Question | Settled by |
|---|---|
| Is flight and hotel data good enough? | Milestone 0 |
| Google Maps terms on using Places data as model input | Re-reading terms before Milestone 4 |
| Licensed flight source for a commercial version | Conversations with Duffel and Nuitee, after personal use proves the idea |
