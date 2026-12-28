# Progress

Last updated: 2026-12-28

## Done

- Provider access, prices and terms researched ([INTEGRATIONS.md](INTEGRATIONS.md))
- SerpApi dropped; flights moved to Ignav and Amadeus Travel Builder, hotels and villas to Nuitee, in the plan and the data check
- Parallel re-checked: added to the data check as an optional second opinion on hotels, rentals and flights
- Requirements, architecture, roadmap and decisions written
- Database schema drafted and tested on Postgres 16: queue recovery, spending caps, user isolation, duplicate-alert prevention
- Feasibility check written and tested with invented fixtures

## Not done

- **No live provider call has been made.** The development container cannot reach the providers and has no keys.
- No application code exists.

## Next

1. Lavanya: create the accounts in [README.md](README.md) and run `npm run feasibility`.
2. Lavanya: compare 5 flight and 5 hotel prices with the seller's own page.
3. Claude: adjust the provider plan to the results, then start Milestone 1.

## Blockers

Milestone 1 waits on the Milestone 0 result.
