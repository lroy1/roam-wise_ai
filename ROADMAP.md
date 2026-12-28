# Roadmap

Each milestone ends with something you can use, and does not start until the one before it works.

| Milestone | You can... | Done when |
|---|---|---|
| **0. Data gate** (now) | See whether real data covers your trips | `npm run feasibility` says GO, and you have compared 5 flight prices with the airline's page and 5 hotel prices with the hotel's own site |
| **1. Foundation** | Sign in, create, edit and archive trips | Schema live on Supabase; a second test user cannot see your trips; tests, lint and types pass; hosted at a private address |
| **2. Research engine** | Type a trip and watch research happen, with sources | Scenario A text is understood correctly; a killed worker recovers; the spending cap stops a run; a web page carrying hostile instructions changes nothing |
| **3. Live flights and hotels, first watch** | Compare real options and get your first price email | Scenario A returns flights from every airport that has them and all-in hotels; Scenario D passes, including one alert from a forced double run |
| **4. Whole trips** | Get three costed options and a day-by-day plan | Scenarios A, B and C pass; totals add up to the cent; Scenario B is reported as infeasible if it is; locked items survive |
| **5. Deals and full monitoring** | See legitimate offers; watch whole trips and refundable bookings | Every offer has a source and status; charts show only real observations; pause, snooze and delete work |
| **6. Polish** | Rely on it daily | Preferences editable and deletable; accessibility and mobile checks; restore from backup rehearsed |

**Dates that matter.** New York is 6 June 2027, so aim for the first price watch (Milestone 3) by the end of February. Spain is 7 September, so whole-trip planning (Milestone 4) is useful by spring.

## Changes from your original plan

- Milestone 0 is new.
- A basic price watch moves from 5 to 3.
- Pages arrive with the milestone that gives them real data. No empty screens.

## Main risks

| Risk | Early sign | Response |
|---|---|---|
| Ignav, a small vendor, fails or its source is a problem | Check failures; no answer about its source | Amadeus for Delta and United; request Nuitee Flights; say plainly what is missing |
| Too few Mallorca villas | Milestone 0 | Parallel if its test looks good; web research for agencies, and you paste quotes in |
| Displayed price differs at checkout | Spot checks under 18 of 20 | Re-price finalists; widen the label to "recently observed" |
| Appleton and Green Bay poorly covered | Milestone 0 | Search them separately, already built into the check |
| Scope: 15 pages, 8 roles, one builder | A milestone drags | Cut pages, never the evidence rules |

## Before charging anyone

A licensed flight source, a terms review of every provider, `APP_MODE=commercial` proven to block personal-only providers, paid Supabase with backups, a privacy policy, and evidence that people other than you would pay.
