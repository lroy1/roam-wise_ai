# Integrations

Checked against provider pages on 2026-12-28. "Checked" means the documentation was read. **No provider has been called live yet**; that is what `npm run feasibility` is for.

## Verdict

The product is feasible for one person at low cost, **without SerpApi**, which was dropped on 2026-12-28 after sign-up failed ([DECISIONS.md](DECISIONS.md), D14).

| Job | Source now | What we give up |
|---|---|---|
| Flights | Ignav, plus Amadeus Travel Builder if you get a key | Google Flights as a cross-check |
| Hotels | Nuitee, with booking on your own Nuitee site. Optional: Parallel to compare sellers | Without Parallel, a side-by-side of Booking.com and others |
| Villas | Nuitee's villa and holiday-home types, plus web research for local agencies. Optional: Parallel | Vrbo; and Airbnb unless Parallel proves to have it for Mallorca |
| "Where can we go?" | Our own list of places, priced with Ignav and Nuitee | Google's ready-made map of destinations |

The weakest point is villas. The data check shows how many Nuitee really has, and Parallel if you add its key.

## Matrix

| Provider | Gives us | Individual access | Cost | Main catch | Use |
|---|---|---|---|---|---|
| [Amadeus Travel Builder](https://github.com/AmadeusITGroup/amadeus-travel-toolkit/tree/main/plugins/amadeus-travel-builder) | Live fares, multi-city, included checked bags, airline links; also tours and activities | Request form; [limited beta seats](https://amadeus.com/en/engineering-blog/articles/amadeus-travel-builder-plugin-claude-code) | Free, limits not published | [22 airlines](https://github.com/AmadeusITGroup/amadeus-travel-toolkit/blob/main/plugins/amadeus-travel-builder/skills/flight-search/references/merchants.md): Delta and United yes; American, Southwest, Allegiant, Iberia, Lufthansa no. "No monetization opportunity" today | **Yes, first choice if accepted** |
| [Ignav](https://ignav.com/pricing) | Live fares, [multi-city up to 4 legs](https://ignav.com/docs/search), bag costs, booking links | Self-serve, no card | 1,000 requests free once, then $2 per 1,000 | Does not say where fares come from or list its airlines. Small vendor, no company details in its [terms](https://ignav.com/terms) | **Yes, fills the gaps** |
| [Nuitee Connect](https://docs.nuitee.com/docs/faq) (was LiteAPI) | Live hotel rates, tax breakdown, refund terms, [villas, apartments and holiday homes](https://docs.nuitee.com/docs/integrate-a-hotels-list-widget), reviews with sentiment, and [links to a booking page](https://docs.nuitee.com/docs/deeplinking-to-whitelabel) | Self-serve; production key needs a card on file | Rates free within 5,000 searches per booking and fair use; place lookup $0.01 | One seller's prices. You would book through a Nuitee-run site attached to your account, not Booking.com or the hotel | **Yes: main source for hotels and villas** |
| [Parallel Hotels](https://docs.parallel.ai/hotel-search/hotel-search-quickstart) | Hotels and vacation rentals with offers from several sellers and a link to each | Self-serve | $5 per 1,000 requests; [$5 credit a month](https://parallel.ai/blog/free-tier-parallel) with a card on file | Does not name its source. Totals only "can" include tax. Reuse of old results is restricted | **Optional: second opinion on hotels and villas, personal use only** |
| [Parallel Flights](https://docs.parallel.ai/api-reference/search/flight-search) | One-way and same-airline round-trip fares with airline links | Same account | $5 per 1,000 requests | No trips into one city and home from another, no baggage, some results have no price | Cross-check only: Ignav does more for less |
| [Claude API](https://platform.claude.com/docs/en/about-claude/pricing) web search and fetch | Deals, restaurants, events, policies, with source links | Self-serve | $10 per 1,000 searches plus tokens; fetch is tokens only | Finds advertised offers, not live inventory | **Yes** |
| [Google Places and Routes](https://developers.google.com/maps/billing-and-pricing/pricing) | Opening hours, ratings, travel times | Self-serve, billing account | Free per month: 10,000 basic, 5,000 Pro, 1,000 Enterprise calls per product | Names, addresses and reviews may not be saved; must not sit beside a non-Google map | **Yes, from Milestone 4** |
| [Frankfurter](https://frankfurter.dev/) | Reference exchange rates | No key | Free | Published once or a few times a day, not card rates | **Yes** |
| [Resend](https://resend.com/pricing.md) | Email alerts | Self-serve | 3,000/mo free, 100/day | | **Yes, from Milestone 3** |
| [Duffel](https://duffel.com/pricing) | Bookable airline fares | Test mode self-serve; live needs business verification | $3 per order; $0.005 per search over 1,500 per booking | [Agreement](https://duffel.com/services-agreement) bars metasearch use and is for "business operations" | Later, only if we sell tickets |
| [Nuitee Flights](https://docs.nuitee.com/docs/getting-access-to-flights) | Bookable fares | Sandbox yes; production on request | EUR 0.005 per search over 1,500 per booking | They may ask for use case and traffic | Later candidate |
| [Travelpayouts data API](https://support.travelpayouts.com/hc/en-us/articles/203956163-Aviasales-Data-API) | Cached fares other people found | Self-serve token | Free | 2 to 7 days old, so never a live price | Optional: free destination ideas, always re-priced live |
| [Viator](https://partnerresources.viator.com/travel-commerce/affiliate/basic-access/golden-path/) | Tours, spa and boat experiences | Affiliate account | Not stated on the pages read | Affiliate relationship; must never affect ranking | Evaluate in Milestone 4 |
| [Tripadvisor Content](https://tripadvisor-content-api.readme.io/reference/faq) | Reviews | Self-serve | 5,000 calls/mo free | [Terms](https://docs.terra.tripadvisor.com/docs/api-master-terms) allow AI use only for internal, non-commercial grounding | No |
| [SerpApi](https://serpapi.com/pricing) | Google Flights, Hotels, rentals | Lavanya's sign-up failed, 2026-12-28 | | Scrapes Google | **No, dropped** |
| [trivago assistant connector](https://mcp.trivago.com/docs) | Hotel prices across booking sites, with links | No key needed | Free | [Site terms](https://www.trivago.com/en-US/st/terms-of-service) bar automated access and copying without written permission, and do not mention this connector | Not in the app unless they agree in writing |
| [trivago partner API](https://connect.trivago.com/) | The same, for products | By application | Negotiated | For companies building a product | Later candidate |
| [Kiwi.com assistant connector](https://www.kiwi.com/ag/pages/mcp/) | Round-trip and one-way fares with links | No key needed | Free | Meant for chat assistants; no multi-city | Not now |
| [StayingAPI](https://stayingapi.com/vrbo-api) | Airbnb and Vrbo listings | Self-serve | 300 credits free, then from $19/mo | Resells data [collected from public pages](https://stayingapi.com/terms); Vrbo totals are estimates and fees are often missing | No: same worry as SerpApi, weaker prices |
| [Expedia XAP](https://developers.expediagroup.com/xap/products/xap/set-up/getting-started) | Expedia and vacation rentals | No: partners with an account manager | | | No |
| [Amadeus Self-Service](https://www.phocuswire.com/amadeus-shut-down-self-service-apis-portal-developers) | | **Closed 17 July 2026** | | Enterprise only now | No |
| [Skyscanner](https://www.partners.skyscanner.net/contact/travel-api) | | No: 100,000 monthly users minimum | | Excludes non-commercial individuals | No |
| [Booking.com Demand](https://developers.booking.com/demand/docs/getting-started/prerequisites) | | No: managed affiliate partners only | | | No |
| [Expedia Rapid](https://partner.expediagroup.com/en-us/join-us/rapid-api) | | Reviewed case by case | | | Not for the MVP |
| Kiwi Tequila | | No: [reported](https://parallel.ai/articles/flight-search-api) invitation only since May 2024 | | Secondary source | No |

Many tutorials still recommend Amadeus. They are out of date.

## Amadeus Travel Builder and Ignav

Checked 2026-12-28 from documentation only; neither has been called.

- **This is not the old Amadeus Self-Service API**, which closed in July. It is a new, separate beta with its own key.
- **Price comparison:** Amadeus's own documentation describes the flight search as for "a flight comparison feature" and "fare aggregation tooling". The binding terms sit behind the request form and have **not been read**. Read them before accepting, looking for limits on storing prices and on scheduled checks.
- **Appleton and Green Bay:** Delta and United serve both ([Appleton traffic report](https://atwairport.com/wp-content/uploads/2026/09/July-Airline-Statistics_2026.pdf), [Green Bay routes](https://www.flightconnections.com/flights-to-green-bay-grb)), so Amadeus should return something from each. It would miss American at both, and Allegiant, the largest airline at Appleton.
- **Ignav's terms** let us store and publish returned fares and only bar reselling the API itself. But with an undisclosed source we cannot tell whether it scrapes, so it sits behind a personal-only switch until they answer that question.
- **If Ignav fails or vanishes**, Amadeus covers Delta and United routes and Nuitee Flights is the next to request.
- Neither searches several home airports in one request, so four airports cost four requests.

## Parallel

Checked 2026-12-28 from its own documentation and terms; not called yet. An earlier version of this page looked only at its flight search and rejected it. Its hotel search is the useful part.

- **What it adds:** the two things we lost with SerpApi. Its [guide](https://parallel.ai/articles/hotel-search-api) shows Airbnb and Booking.com as sellers, though only on a San Francisco hotel, and it can search vacation rentals alone. Vrbo is not mentioned in the pages read.
- **Cost:** up to 40 results a request. The monthly $5 equals 1,000 hotel or flight requests at list price. The credit covers "Parallel's APIs and platform"; the post does not name Hotels and Flights individually. Use above $5 is charged to the card, and its [spending limits](https://docs.parallel.ai/resources/faqs) only send an email, they never block requests. Our own limit has to hold.
- **Taxes:** `total_price` is "as the seller lists it" and [can include taxes and fees](https://docs.parallel.ai/hotel-search/best-practices). It cannot be called all-in, so it is never ranked against a Nuitee all-in total without a warning.
- **Source:** not disclosed for travel. Its [FAQ](https://docs.parallel.ai/resources/faqs) says it focuses on public web information and does not access data behind a login. That is the worry we had with SerpApi, so like Ignav it is personal use only until they answer.
- **Terms:** the [customer terms](https://parallel.ai/customer-terms) (effective 10 November 2026) limit use to "business purposes", bar building databases, and restrict "making available Customer Outputs from previous queries for future uses". Price history may fall under that. Until Parallel confirms otherwise in writing, its results are shown live and **not stored, and it does not feed price watches**.
- **Not a base:** nothing may depend on it. It cannot turn a failed data check into a GO.

## Why not have an AI agent browse the sites?

- **It breaks the rules we set.** Google's [terms](https://policies.google.com/terms?hl=en-US) bar automated access that ignores its robots instructions. Travel sites also use bot checks, which we do not bypass.
- **Airlines are reacting.** United's contract of 11 November 2026 [bars AI agents from making or changing tickets](https://ppc.land/united-bans-ai-agents-from-buying-its-tickets-seats-and-upgrades/) and lets it cancel such bookings. Reports read it as still allowing price searches. We only link out, and you book yourself.
- **It costs more and is less reliable.** Each page read uses AI tokens, layouts change, and a misread price looks just like a real one. An API call is a fraction of a cent and returns a labelled number.
- **Where agents do belong:** open-web research on deals, restaurants, events and policies. That is already in the design.

## Hotel prices without a comparison site

Nuitee is one seller, so its price can be beaten elsewhere. The app handles that openly:

- Each Nuitee offer says "sold by Nuitee" and links to that hotel and those dates on your Nuitee site. You turn that site on in your Nuitee account; it has a "Require Login" setting.
- For the finalists, Claude finds the hotel's **own website** and any direct-booking benefit on it. You get the link to compare. We do not claim a price from it unless the page states one for your dates.
- You can paste a price you found elsewhere, and the budget uses it, labelled "entered by you".
- The API can return rates with no markup. Rates below Nuitee's suggested price [must not be public](https://docs.nuitee.com/docs/revenue-management-and-commission), so they stay behind login. Whether the booking site can also be set to zero markup is not documented; check it before booking there.

## What each scenario can and cannot get

| Need | Source | Confidence before testing |
|---|---|---|
| NYC flights from 4 airports | Ignav, checked with Amadeus if available | Medium until tested. Ignav does not list its airlines |
| Manhattan hotel, all-in total | Nuitee, plus the hotel's own site | High for availability, medium for best price. A [city rule](https://www.nyc.gov/site/dca/news/007-26/mamdani-administration-bans-hotel-hidden-fees-and-unexpected-credit-card-holds) in force since 21 February 2026 requires total prices including mandatory fees |
| Chicago to Barcelona, home from Mallorca | Ignav and Amadeus | Medium. Amadeus says some airlines return no booking link for these trips |
| Mallorca villa, private pool, 3 separate beds | Nuitee villa types; optionally Parallel; web research for local agencies | **Low.** Supply is unknown, and pool and beds must be confirmed on the listing. Agency prices usually need an enquiry, so they stay "unverified" |
| Barcelona to Mallorca ferry | Web search and operator sites | Medium. About 6.5 to 8.5 h to Palma ([Ferryhopper](https://www.ferryhopper.com/en/ferry-routes/direct/ferry-barcelona-mallorca)). No API |
| "Where can we go for $2,500?" | Our list of about 40 places, filtered by season and trip style, then priced with Ignav and Nuitee | Medium. Only finds places on the list, but every price is live and any date works |
| Universal Orlando tickets and packages | Web research on official pages | **Advertised prices only.** No accessible API found |
| Cancun all-inclusive | Hotel rates filtered by meal plan, plus web research | Medium for rooms, **low for flight-inclusive packages**. Member-only sites such as Costco Travel stay off limits |
| Promo codes | Web search | Finding: medium. **Proving a code works: not automatable.** Only a checkout proves it |

## Request arithmetic

| Work | Ignav requests |
|---|---|
| One New York research run: 4 airports, 3 booking lookups | 7 |
| One open-destination run: 15 places, 3 booking lookups | 18 |
| One daily flight watch, per month | about 30 |

The 1,000 free requests cover, for example, 35 New York runs plus two daily watches for a year. After that it is $2 per 1,000, or about 6 cents a month for a daily watch. Set the monthly spending limit in Ignav's dashboard.

Nuitee hotel searches are free. Its fair-use rule expects roughly one booking per 5,000 searches, which personal use will not approach soon.

## Storage rules

| Source | Keep | Do not keep |
|---|---|---|
| Google Places / Routes | Place ID; coordinates for 30 days | Names, addresses, reviews, hours |
| Ignav | Fares, indefinitely per its terms | |
| Amadeus Travel Builder | Undecided until its terms are read. Its docs advise searching again instead of storing | |
| Parallel | Nothing until they confirm price history is allowed | Results, and photos (its docs say the links stop working) |
| Nuitee | Our price observations | Raw payloads; confirm hotel-content caching terms before storing content |
| Web pages | Link, title, excerpt up to 600 characters | Full articles |

Reviews labelled as coming from Tripadvisor inside Nuitee are not sent to Claude until the licence is confirmed. Use Nuitee's own sentiment scores instead.

## Not verified

- Amadeus Travel Builder: its terms, usage limits, and whether a seat is still open.
- Ignav: data source, airline list, and who runs it.
- Parallel: data source, Mallorca coverage, whether totals include tax, whether the credit covers hotel search, and whether personal price history is allowed.
- Nuitee: how many Mallorca villas it has, how its prices compare with other sites, and whether its booking site allows zero markup.
- Live quality, coverage and price accuracy of every provider above.
- Current Google Maps terms on passing Places data to an AI model as input. The terms ban training and most storage and do not mention prompts. Re-read before Milestone 4.
