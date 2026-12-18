# Sleigh Board

*Holiday supply chain command center for InterSystems Supply Chain Orchestrator.*

**[Online demo](http://163.176.71.47:52774/csp/sleighboard/index.html)** (user `demo`, password `demo`) ·
[Video](https://youtu.be/boLTSM3s48E) · [Article](https://community.intersystems.com/post/sleigh-board-what-are-your-mondays-sam%E2%80%99s-are-about-get-better) · [3-minute tour](#3-minute-tour) · [API docs](http://163.176.71.47:52774/crunchco/api/v1/docs) ·
[Install](#installation) · [Power BI report](#power-bi-report-business-intelligence) · [Bonus table](#bonus-table)

**Sam's Monday, in the contest data (frozen on Friday 11 December 2026):** 51 of the 181 gift-basket orders due by
18 December wait for Candy Canes on late trucks, half the stock (61,189 of 122,783 units) expires within 21 days,
5,091 units have already expired, and only 63.2% of the sales orders due so far shipped on time. Sleigh Board reads
the SCO data and tells Sam what to do first: call Harvest Hollow Nut Co. and Cocoa Ridge Chocolatiers about their late
trucks, use 2,774 Milk Chocolate Truffles before they are lost, and move the cookies away from the dock when damp
air comes.

![The Today tab of the Sleigh Board page: the Monday brief, five status tiles and the ranked actions](docs/screenshots/today.png)

## TL;DR

Sleigh Board is an InterSystems IRIS app for Sam, the warehouse manager at CrunchCo Distribution.
On one page it answers Monday-morning questions with a ranked to-do list: will this week's gift baskets ship,
which supplier to call, which stock to use before it is lost, which lot to pack first, and where humidity threatens
the stock. It runs on the SCO Community Edition image with the contest dataset preloaded:

```bash
docker compose up -d --build
```

When the containers are up (log in with the default credentials of the SCO Community Edition image; IRIS asks you
to choose a new password at the first login, see [First login](#first-login)):

| What | Where |
| --- | --- |
| **Sleigh Board page (start here)** | <http://localhost:52773/csp/sleighboard/index.html> |
| Next-lot and Monday to-do API, interactive docs | <http://localhost:52773/crunchco/api/v1/docs> |
| Humidity alert (SCO issue) | SCO Issue Management, or the Humidity tab of the page |
| Management Portal (`SC` namespace) | <http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen?$NAMESPACE=SC> |
| Power BI report | [`bi/SleighBoard.pbix`](bi/SleighBoard.pbix) in Power BI Desktop, see [Power BI report](#power-bi-report-business-intelligence) |

**Online demo, no install:** <http://163.176.71.47:52774/csp/sleighboard/index.html>, user `demo`, password `demo`
(API docs: <http://163.176.71.47:52774/crunchco/api/v1/docs>). It runs on a small ARM64 server with the contest
dataset.

Inside: a supplier on-time KPI (F1), a next-lot API (F2), humidity alerts raised as SCO issues (F3), the
Sleigh Board page in a light or dark theme (F4), Sam's Monday decisions built on the basket recipes, demand plan and stock limits (F5),
interactive API docs for any `%CSP.REST` class (Community Idea DPI-I-767), and a Power BI report on SQL views of the
same IRIS BI cubes.

## 3-minute tour

Open the [online demo](http://163.176.71.47:52774/csp/sleighboard/index.html) (user `demo`, password `demo`) or your
own install at <http://localhost:52773/csp/sleighboard/index.html>. The numbers below come from the contest data at
the reference date, so you should see the same ones.

1. **Today** answers in one sentence, then ranks the work. The brief reads *"call 6 suppliers about late trucks;
   130 of 181 basket orders due by 18 Dec are ready; 49.8% of the stock expires within 21 days"*. The first actions:
   protect the cookies from humidity, call Harvest Hollow Nut Co. (13 trucks past their ETA; 61 baskets in 51 orders
   wait for Candy Canes) and use 2,774 Milk Chocolate Truffles.
2. **Suppliers** (task 1): 82.8% of 1,667 deliveries arrived by the promised date, against a 90% target. Prairie
   Crunch Snacks (59.6%) and Golden Oven Bakery (63.7%) are CRITICAL. The call list says whom to chase first.
3. **Stock** (task 2): in the lot picker, choose *Gingerbread Cookies (10 ct)*. Pack lot `d205327a`: it expires on
   2027-01-01, exactly 21 days after the reference date, so it can still ship; lots with fewer days left are skipped.
   The packing station gets the same lot (`batchId` `d205327a-…`, 70 on hand) from
   `GET /crunchco/api/v1/items/PART004/next-batch` ([API docs](http://163.176.71.47:52774/crunchco/api/v1/docs)).
4. **Humidity** (task 3): with the bundled weather feed (a stand-in for Open-Meteo), humidity is 74% now, the 48-hour
   forecast peaks at 83% and the alert line is 70%. The alert has opened an SCO issue, shown on the tab with the
   humidity-sensitive stock to move away from the dock.
5. **Sales**: 274 baskets in 181 orders are due by Friday 18 December: 213 baskets can be built from stock, 61 wait
   on trucks, none is at risk yet. Sales orders on time: 63.2%, against a 95% target.
6. The **sun and moon button** in the header switches between the light and the dark theme.

<p>
<a href="docs/screenshots/suppliers.png"><img src="docs/screenshots/suppliers.png" width="32%" alt="Suppliers tab: on-time rate of each supplier against the 90% target, and the call list"></a>
<a href="docs/screenshots/lot-picker.png"><img src="docs/screenshots/lot-picker.png" width="32%" alt="Stock tab: the lot picker names the lot of Gingerbread Cookies to pack next"></a>
<a href="docs/screenshots/humidity-dark.png"><img src="docs/screenshots/humidity-dark.png" width="32%" alt="Humidity tab in the dark theme: the observed reading, the 48-hour forecast and the 70% alert line"></a>
</p>

[Demo: Sam's Monday morning](#demo-sams-monday-morning) walks through the same morning in more detail.

## Sam's problem and the solution

| Problem | Feature | Status |
| --- | --- | --- |
| Suppliers deliver late | Supplier on-time delivery KPI | Done (see below) |
| Stock expires before it is packed | Next-expiring lot API (FEFO) | Done (see below) |
| Humidity softens cookies and candy canes | Humidity alerts raised as SCO issues | Done (see below) |
| No single view of the warehouse | Sleigh Board page, light or dark | Done (see below) |
| Too many numbers, no clear first step | Sam's Monday to-do: ranked actions with the reason in numbers | Done (see below) |
| Will this week's baskets ship? | Basket check against the recipes (BOM), stock on hand and trucks on the road | Done (see below) |
| Late trucks, but whom to call first? | Call list ranked by the baskets waiting on each supplier | Done (see below) |
| Stock the forecast will never use | Use it or lose it, from the SCO demand plan | Done (see below) |

## Prerequisites

- Docker Desktop (Windows, macOS) or Docker Engine with Compose v2 (Linux).
- Internet access during the image build only: the SCO image (`containers.intersystems.com`), `nginx:1.27-alpine`
  for the weather stand-in (Docker Hub), the pinned IPM release and the contest dataset (GitHub). The running app needs no internet.
- Free ports 52773 (web) and 1972 (superserver), or other ports set with `SB_WEB_PORT` / `SB_SUPERSERVER_PORT`.

**Platforms.** Built and tested on Windows 11 with Docker Desktop (x86-64; shell commands in Git Bash or PowerShell)
and on an ARM64 Ubuntu 24.04 server with 1 CPU core and 6 GB of RAM (the online demo). The SCO image exists for both
architectures, so Apple silicon Macs work too. On a single core the first build takes about 10 minutes. On Linux
and macOS the same commands work. No `sudo` is needed if your user can run `docker` (on Linux, membership of the
`docker` group); otherwise prefix the `docker compose` commands with `sudo`. The stack uses no bind mounts or volumes:
the app and the data are inside the image, so there is no host folder to create or `chown` before the first start.
`./scripts/test.sh` is a Bash script (Git Bash on Windows).

### First login

The SCO Community Edition image ships its predefined users (`SuperUser`, `_SYSTEM`, `Admin`) with the password marked
"change at next login". Log in once with the image's documented default credentials, choose a new password when
IRIS asks, and use it from then on, in the Management Portal, the Sleigh Board page and the API. Sleigh Board does not change
these accounts.

## Installation

### Docker Compose (recommended)

```bash
git clone https://github.com/muriloprzy-code/crunchco-sleigh-board.git
cd crunchco-sleigh-board
docker compose up -d --build
```

The build installs IPM, loads the module with IPM, downloads the contest dataset from the official contest setup
repository (pinned commit, each file checked against its SHA-256, so the build needs internet access to GitHub), loads it
and the own dataset into the `SC` namespace, builds the cubes and registers the SCO Business KPIs.
When it finishes, the Management Portal is at
http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen?$NAMESPACE=SC.
Log in with the default credentials of the SCO Community Edition image.
The API and its interactive docs are at http://localhost:52773/crunchco/api/v1/docs.

If the contest setup stack already uses ports 52773 and 1972, start Sleigh Board on other ports:

```bash
SB_WEB_PORT=52790 SB_SUPERSERVER_PORT=1990 docker compose up -d --build
```

### IPM (into an existing SCO instance)

In the `SC` namespace of an SCO instance with [IPM](https://github.com/intersystems/ipm) installed, from the
community registry:

```objectscript
zpm "install crunchco-sleigh-board"
```

or from a local copy of this repository:

```objectscript
zpm "load /path/to/crunchco-sleigh-board"
```

The package carries the classes, the own dataset (`data/`) and Swagger UI (`web/`); IPM copies the files to
`<install dir>/mgr/crunchco-sleigh-board/` before the installer runs. The installer keeps any configuration you
changed, downloads the contest dataset (see [data/contest](data/contest/README.md)) and loads it only if the SCO
tables are empty, loads the own dataset only once, builds
the cubes, creates the web applications and the page role, and adds the humidity hosts to SCO's production.

Check that it worked:

```objectscript
write ##class(CrunchCo.Installer).IsDatasetLoaded()      // 1
write ##class(CrunchCo.Installer).IsOwnDatasetLoaded()   // 1
write ##class(CrunchCo.Config).Get("ReferenceDate")      // 2026-12-11
write ##class(CrunchCo.Humidity.Monitor).State().status  // CRITICAL (offline demo alert)
```

Then open the Sleigh Board page and the API docs at the URLs in the [TL;DR](#tldr), on your instance's web port.

## Configuration

All settings live in `CrunchCo.Config` and can be changed at runtime, without recompiling:

| Setting | Default | Meaning |
| --- | --- | --- |
| `ReferenceDate` | `2026-12-11` | Business "today" (the dataset snapshot date). The system clock is never used. |
| `ExpiryWindowDays` | `21` | Lots expiring sooner cannot reach stores in time |
| `HumidityThreshold` | `70` | Relative humidity (%) at or above which an alert opens (current or 48-hour forecast); it closes when both are below this minus 5 |
| `OnTimeTarget` | `90` | Supplier on-time target (%): at or above is OK |
| `OnTimeWarningFloor` | `80` | Supplier on-time rate (%) at or above which the status is WARNING; below it, CRITICAL |
| `WarehouseLocationId` | `LOC-WARE-001` | The warehouse shown. The own test dataset lives in `LOC-TEST-001` |
| `HumiditySourceMode` | `offline` (`mock` in Docker) | `mock` (the `weather-mock` container), `live` (Open-Meteo) or `offline` (readings bundled in the database) |
| `HumidityMockUrl` | `http://weather-mock` | Base URL of the Open-Meteo stand-in used in `mock` mode |
| `HumidityPollSeconds` | `3600` | Humidity polling interval (applies without a restart) |
| `DefaultLatitude` / `DefaultLongitude` | `40.26407` / `-76.79541` | Coordinates used when the SCO location has none (the contest warehouse, Harrisburg, PA) |
| `SensitiveProducts` | `PART001,PART003,PART004,PART005,PART006` | Humidity-sensitive products listed in alerts: the cookies and the candy canes |
| `SalesOnTimeTarget` | `95` | Sales orders on time (%): at or above is OK |
| `SalesOnTimeWarningFloor` | `85` | Sales orders on time (%) at or above which the status is WARNING; below it, CRITICAL |
| `NearExpiryWarningPct` | `20` | Near-expiry stock (%) above which the status is WARNING; up to it, OK |
| `NearExpiryCriticalPct` | `35` | Near-expiry stock (%) above which the status is CRITICAL |
| `ShortageHorizonDays` | `7` | Open sales orders committed up to this many days after the reference date (overdue ones too) are checked by "Will the baskets ship?" |
| `MondayActionLimit` | `7` | Most actions in Sam's Monday to-do |

The cubes are built for the reference date and the expiry window. After changing `ReferenceDate` or
`ExpiryWindowDays`, rebuild them (or run the installer again):

```objectscript
do ##class(CrunchCo.Installer).BuildCubes(##class(CrunchCo.Installer).#APPCUBES)
```

```objectscript
do ##class(CrunchCo.Config).Set("HumidityThreshold", 75)
```

## Supplier on-time delivery (F1)

**Sam's question:** which supplier should I chase this week?

| Piece | Name |
| --- | --- |
| Analytics cube | `SupplierDeliveries` (`CrunchCo.Supplier.DeliveryCube`): one fact per SCO supply shipment; dimensions Supplier, Product, Warehouse, Promised date (month, week), Delivery status; measures Deliveries, On-time, Late, At risk, Average and max delay, On-time rate |
| KPI | `OnTimeDelivery` (`%DeepSee.KPI`): on-time rate, counts, target, warning floor and a status text (OK, WARNING, CRITICAL, NO DATA) |
| KPI | `WorstSuppliers`: the 5 worst suppliers, worst first |
| SCO Business KPI | `OnTimeDelivery`, registered in SCO's KPI engine over the same cube (`GET /api/SC/scbi/v1/kpi/values/OnTimeDelivery`) |
| Service | `CrunchCo.Supplier.Metrics`: `SupplierStats()`, `Overall()`, `WorstSuppliers()`, `ExcludedDeliveries()` |
| Embedded Python | `CrunchCo.Supplier.Metrics.DelayStats()`: average, max and P90 delay per supplier |

Rules:

- A delivery is one SCO supply shipment to the warehouse. The promised date is the date CrunchCo requested on the
  PO (`requestedTimeOfArrival`). Dates are compared by day: arriving on the promised day is on time.
- Only deliveries that arrived by the reference date count. A partial delivery counts like any other.
- A shipment that arrived before its PO was placed is inconsistent: it is left out and logged in
  `^CrunchCo.Log("ExcludedDelivery")`.
- *At risk*: the promised day has passed and nothing arrived (a shipment in transit, or an open PO with no shipment).
- Average and P90 delay count late deliveries only ("when they are late, how late").
- A supplier with no counted delivery shows *NO DATA*, never 0%, and is left out of the worst-suppliers list.
- Worst suppliers: on-time rate ascending, then average delay descending.

Result on the contest data (reference date 2026-12-11): 1,381 of 1,667 deliveries on time, **82.8%, WARNING**.
Worst suppliers: Prairie Crunch Snacks (59.6%), Golden Oven Bakery (63.7%), Cocoa Ridge Chocolatiers (89.5%),
Harvest Hollow Nut Co. (92.7%), North Pole Confections (94.4%).

```objectscript
write ##class(CrunchCo.Supplier.Metrics).WorstSuppliers(5).%ToJSON()
```

The cube classifies deliveries at the reference date in force when it is built. After changing `ReferenceDate`,
rebuild it: `do ##class(CrunchCo.Installer).BuildCubes("SupplierDeliveries")`. The service methods always use the
current settings.

## Next lot to pack (F2)

**Sam's question:** which lot of this item do I pack now?

`GET /crunchco/api/v1/items/{itemId}/next-batch[?asOf=YYYY-MM-DD]` answers with the FEFO rule (first expired,
first out), in the configured warehouse (`WarehouseLocationId`):

1. Only lots with quantity above zero.
2. Expired lots are skipped (expiration day before the reference date).
3. Lots expiring within `ExpiryWindowDays` (21) are skipped: they cannot reach a store in time. A lot with exactly
   21 days left is eligible.
4. The earliest expiration day wins. Ties: smaller quantity, then lowest lot id. Dates are compared by day.

"Today" is the reference date (`ReferenceDate`, 2026-12-11) unless `asOf` is given. The lot id (`batchId`) is the
SCO `ProductInventory` uid, because the contest data has no lot numbers (`lotNumber` is returned when SCO has one).
The service is `CrunchCo.Batch.Service.NextBatch()`; the REST class `CrunchCo.Batch.API` is a thin layer over it.

The API needs an IRIS login (HTTP Basic). Replace `<user>:<password>` with an IRIS account, for example the
image's default one:

```bash
curl -u <user>:<password> http://localhost:52773/crunchco/api/v1/items/PART003/next-batch
```

```json
{"itemId":"PART003","batchId":"111f92ef-a269-4ef6-8e60-475015b0d418","lotNumber":null,
 "expirationDate":"2027-01-11","daysToExpire":31,"quantityOnHand":2960,"quantityUom":"Each",
 "location":"LOC-WARE-001","asOf":"2026-12-11"}
```

Errors always have the same shape, `{"error": {"code", "message"}}`:

| HTTP | Code | When |
| --- | --- | --- |
| 404 | `ITEM_NOT_FOUND` | No such product in SCO (ids are exact, case-sensitive) |
| 404 | `NO_ELIGIBLE_BATCH` | The item exists but no lot qualifies; `error.details` counts the lots checked, expired, expiring within the window and out of stock |
| 400 | `INVALID_AS_OF` | `asOf` is not a valid `YYYY-MM-DD` date |
| 401 | `UNAUTHORIZED` | No IRIS login |
| 404 | `ROUTE_NOT_FOUND` | Unknown route |

```bash
curl -u <user>:<password> "http://localhost:52773/crunchco/api/v1/items/PART003/next-batch?asOf=2026-12-20"
curl -u <user>:<password> http://localhost:52773/crunchco/api/v1/items/NOPE/next-batch       # 404 ITEM_NOT_FOUND
```

The own dataset has the edge cases (expired lot, lot expiring in 10 days, exactly 21 days, zero quantity, ties).
To see them, point the app at the test warehouse:
`do ##class(CrunchCo.Config).Set("WarehouseLocationId", "LOC-TEST-001")`; then `PART003` returns
`TEST-LOT-003-D` (exactly 21 days left), `PART004` returns `TEST-LOT-004-B` (tie on day and quantity), and `PART001`
returns `NO_ELIGIBLE_BATCH` (one lot expired, one expiring in 9 days).

The OpenAPI document is also in [docs/openapi.yaml](docs/openapi.yaml), generated from the class
(`./scripts/export-openapi.sh`; a test fails if it is out of date).

## Humidity alerts (F3)

**Sam's question:** will humidity soften my cookies and candy canes before I can protect them?

An Interoperability flow, added to SCO's own running production (`SC.Core.BP.SCDefaultProduction`), polls the
warehouse humidity every `HumidityPollSeconds`:

| Host | Class | Role |
| --- | --- | --- |
| `CrunchCo Humidity Poll` | `CrunchCo.Humidity.PollService` | Business service: starts a poll for the configured warehouse |
| `CrunchCo Humidity Alert` | `CrunchCo.Humidity.AlertProcess` | Business process: gets readings, stores them, opens or closes the SCO issue |
| `CrunchCo Open-Meteo` | `CrunchCo.Humidity.WeatherOperation` | Business operation: HTTP to the weather source (the `weather-mock` container or Open-Meteo), `relative_humidity_2m`, current and next 48 h |

Rules (`CrunchCo.Humidity.Monitor`):

- *Current* is the latest observed reading; the *forecast peak* is the highest forecast in the 48 hours after it.
  Readings are stored in the table `CrunchCo_Humidity.HumidityReading`.
- An alert opens when the current value **or** the forecast peak is at or above `HumidityThreshold` (70%), so Sam is
  warned before the humidity arrives. It opens **one SCO issue per episode**: while humidity stays high nothing new is
  raised. It closes, and the SCO issue is closed (`noLongerValid`), when both are below 65% (5-point hysteresis).
- The issue (Issue Management, `SC_Data.Issue`) names the warehouse, the value, the threshold and the forecast peak,
  and lists the humidity-sensitive products in stock (`issueData`, JSON: id, name, quantity). Episodes are kept in
  `CrunchCo_Humidity.Episode`.
- Coordinates come from the SCO location (`coordinates`); without them, from `DefaultLatitude` / `DefaultLongitude`.
- If the weather source fails, the poll is logged as a warning, the last reading is kept and the data is marked *STALE*; the
  production keeps running.
- KPI `WarehouseHumidity`: current value, forecast peak, threshold, status (OK, WARNING, CRITICAL), alert open, reading
  time, data FRESH or STALE, SCO issue id.

**Weather source.** The data comes from outside IRIS, over HTTP, in Open-Meteo's format. Three modes
(`HumiditySourceMode`):

| Mode | Source | Used by |
| --- | --- | --- |
| `mock` | The `weather-mock` container of `docker-compose.yml`: an Open-Meteo stand-in (nginx serving a recorded response, no code) at `HumidityMockUrl` (`http://weather-mock`) | Docker (default there) |
| `live` | Open-Meteo on the internet, HTTPS, TLS configuration `CrunchCo Open-Meteo` | Anyone with internet access |
| `offline` | The same readings, bundled in the database from `data/humidity_fixture.csv` | IPM installs without a weather service; the tests |

The recorded readings sit around the reference date: 74% observed on 2026-12-11 at 08:00 and a forecast peak of 83%
at 16:00. In Docker the production polls `weather-mock` about a minute after the containers start, so there is an
open issue: *"Humidity 74% at LOC-WARE-001 (threshold 70%), forecast peak 83%; 5 sensitive products in stock"*.
See it in SCO's Issue Management, or:

```objectscript
write ##class(CrunchCo.Humidity.Monitor).State().%ToJSON()
```

**Live mode.** With internet access, switch to Open-Meteo (HTTPS, TLS configuration `CrunchCo Open-Meteo`); the next
poll uses real data for the warehouse coordinates:

```objectscript
do ##class(CrunchCo.Config).Set("HumiditySourceMode", "live")
```

The dataset is from 2026 and the reference date is fixed, so the recorded readings are the main demo path; live mode
shows today's real humidity.

The TLS configuration verifies Open-Meteo's certificate with the system CA certificates that stay valid for at least
another year, which the installer copies to `<install dir>/mgr/crunchco-sleigh-board/ca-certificates.pem`. About a
minute after it starts, IRIS checks the certificates of every TLS configuration and raises an alert for an expired one.
The image's own bundle has a root that expired on 2026-11-27, and that alert made the container unhealthy.

## Sleigh Board page (F4)

**Sam's question:** on Monday morning, what needs me first?

### The page

The short link <http://localhost:52773/csp/sleighboard/index.html> opens the **Sleigh Board page**
([`CrunchCo.Board.Home`](src/CrunchCo/Board/Home.cls)), the one screen of the app: plain HTML, CSS and JavaScript
in one page served by IRIS, with no build step, no framework and no external request. It reads one JSON document
([`CrunchCo.Board.Data`](src/CrunchCo/Board/Data.cls), built by [`CrunchCo.Board.Service`](src/CrunchCo/Board/Service.cls))
from the same code as the API, the IRIS BI KPIs and the SCO Business KPIs, so the numbers are the same everywhere.
It works on a phone too.

Log in with any IRIS user of the `SC` namespace. The web application `/csp/sleighboard` accepts password login only
and grants the role `CrunchCo_Dashboard`, created by the installer: use of IRIS BI (the page reads the KPIs and cubes
as the logged-in user) and `SELECT` on the SCO tables, nothing more. It serves no IRIS BI page.

| Tab | What Sam sees |
| --- | --- |
| Today | One-sentence brief of the day, five status tiles (humidity, baskets this week, near expiry, sales and suppliers on time, each with the status written out and a bar to the target), the ranked actions with their priority (Now, Today, Watch) and references (SCO issue, supplier, item, lot), the call list and the next lots to pack. "Copy the brief" copies it as text for an email or chat. |
| Suppliers | On-time rate of every supplier against the 90% target, late and at-risk deliveries, the call list |
| Stock | Shelf life of the stock in one stacked bar, the lot picker (F2: choose a product, see the lot to pack and why), pack first, use it or lose it |
| Humidity | Current humidity and status, a chart of the observed reading and the 48 h forecast with the alert line (point at it, or tap it, for the value at each hour), the SCO issue, the humidity-sensitive stock |
| Sales | Baskets due this week (ready, waiting, at risk), sales orders on time, revenue by gift basket |

**Light and dark.** The sun and moon button in the header switches between a light and a dark theme (F4.10). The
page opens in the theme chosen last on that browser, otherwise in the system setting, before anything is drawn, so
it never flashes. The button changes the colors only: the open tab, the chosen lot and the data stay as they are.
Both themes follow the same rules: every state is written out (OK, WARNING, CRITICAL) next to its color, and the four
expiry colors (expired, under 21 days, 21 to 45 days, over 45 days) were checked for color-blind readers in each
theme. Dark theme: background `#0F1F18`, cards `#16291F`, text `#F2EFE6`.

### Where the numbers come from

One screen, twelve blocks, most urgent first:

| # | Block on the page | Tab | Shows | Source |
| --- | --- | --- | --- | --- |
| 1 | What to do first | Today | Sam's Monday to-do: up to seven actions for today, each with the reason in numbers | Monday view (F5), also KPI `MondayToDo` |
| 2 | Frost Watch | Today, Humidity | Humidity now, forecast peak in the next 48 h, alert threshold, data fresh or stale, open SCO issue | Humidity monitor (F3), also KPI `WarehouseHumidity` |
| 3 | Baskets this week | Today, Sales | Open orders due this week: ready from stock, waiting on trucks, at risk | Monday view (F5), also KPI `BasketsShip` |
| 4 | Near expiry | Today | % of units expiring in fewer than 21 days, with the units and the stock | KPI `NearExpiryStockPct` |
| 5 | Sales on time | Today, Sales | % of the sales orders due that shipped complete by the committed day, with late and due counts and the target | KPI `SalesOrdersOnTimePct` |
| 6 | Suppliers on time | Today, Suppliers | Supplier deliveries on time, deliveries and the target | KPI `OnTimeDelivery` (F1) |
| 7 | Call list | Today, Suppliers | The suppliers to call: trucks past their ETA, late units, days late, baskets waiting and on what | Monday view (F5), also KPI `CallList` |
| 8 | Use it or lose it | Stock | The lots the demand plan will not use before their last shipping day | Monday view (F5), also KPI `UseOrLose` |
| 9 | Pack first | Today, Stock | The lot to ship next for the five products closest to expiry: expiry day, days left, units | KPI `PackFirst`, using the F2 rule |
| 10 | On-time delivery by supplier ("Naughty or Nice") | Suppliers | Every supplier, worst first: on-time rate against the target, average delay, deliveries at risk, status | F1 supplier metrics, also KPI `WorstSuppliers` (the five worst) |
| 11 | Shelf life of the stock ("Fresh by Christmas") | Stock | One stacked bar of the units by expiry bucket (Expired, Under 21 days, 21 to 45 days, Over 45 days), with units and % of the stock | KPI `FreshByChristmas` on cube `SleighInventory` |
| 12 | Revenue by gift basket | Sales | Sales order value per gift basket (USD) | KPI `RevenueByProduct` on SCO cube `SalesOrderLineCube` |

**SCO Business KPIs.** Besides `OnTimeDelivery` (F1), the installer registers three Sleigh Board measures in SCO's own
KPI engine ([`CrunchCo.Dashboard.SCOKpis`](src/CrunchCo/Dashboard/SCOKpis.cls)), so they are also available from
SCO's KPI API (`GET /api/SC/scbi/v1/kpi/values/{name}`):

| SCO KPI | Value (contest data) | Cube |
| --- | --- | --- |
| `NearExpiryStock` | % of the warehouse units expiring within 21 days: 61,189 of 122,783 (50%) | `SleighInventory` |
| `LateSalesOrders` | Late sales orders: 1,166 | `SleighSalesOrders` |
| `HumidityAlertsOpen` | Open humidity alerts of the warehouse: 1 | `HumidityAlerts` (alert episodes) |

**Status.** Every status tile shows its state as text (OK, WARNING, CRITICAL, NO DATA) next to its color: green for
OK, amber for WARNING, red for CRITICAL. Limits are settings (see [Configuration](#configuration)):

| KPI | OK | WARNING | CRITICAL |
| --- | --- | --- | --- |
| Near-expiry stock | up to 20% | up to 35% | above 35% |
| Sales orders on time | 95% or more | 85% or more | below 85% |
| Supplier on-time rate | 90% or more | 80% or more | below 80% |
| Frost Watch | below the threshold, no open alert | alert open or forecast at or above 70% | current humidity at or above 70% |
| Will the baskets ship? | every order ready from stock | some orders wait on trucks | some orders cannot be built in time |

**Rules.**

- *Cube `SleighInventory`* (F4.1): one fact per SCO lot (`SC_Data.ProductInventory`), with dimensions Product, Lot,
  Location and ExpiryBucket, and measures Quantity and Lots. Buckets use the reference date and the F2 boundary: a lot
  with exactly 21 days left is in "21 to 45 days", as F2 ships it.
- *Near-expiry stock* (F4.2): units in "Under 21 days" divided by all units of the warehouse, expired included (the
  dataset has no cost, so units are used). Contest data: 61,189 of 122,783 units, **49.8%, CRITICAL**.
- *Cube `SleighSalesOrders`* and *sales orders on time* (F4.3): an order is due when its `committedShipDate` is on or
  before the reference date. A complete order (`Closed`, `FullShip`) is on time when its last shipment day (shipment
  lines with quantity above 0) is on or before the committed day, late otherwise. An incomplete order (`Open`,
  `PartialShip`) is late once its committed day has passed, even if a part left on time; due today or later, it is
  *pending* and shown apart. Complete orders with a future committed day (shipped early) are not due yet. Days, not
  timestamps, are compared. Contest data: **2,006 of 3,172 on time (63.2%, CRITICAL)**, 1,166 late, 427 pending.
  Measures `OnTimeSalesOrders`, `LateSalesOrders`, `PendingSalesOrders`.
- *Revenue by product* (F4.4): the eight gift baskets add up to the total sales value, 361,968.39 USD.

```objectscript
// MDX on the cubes
set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect("SELECT [Measures].[Quantity] ON 0, [ExpiryBucket].[H1].[Bucket].Members ON 1 FROM [SleighInventory] %FILTER [Location].[H1].[Location].&[LOC-WARE-001]")
do rs.%Print()
```

**Notes.**

- IRIS serves no page at the bare application root (`/csp/sleighboard/`), so the short link names `index.html`
  (a static page that forwards to the Sleigh Board page).
- Up to version 1.1.0 the Sleigh Board was also an IRIS BI dashboard. The contest allows a custom front end, so the
  page is now the one screen, and the installer removes the old dashboards from an upgraded instance. The cubes and
  KPIs stay in IRIS BI, and the page reads them.

## Monday decisions (F5)

**Sam's question:** what do I do first today, and why?

F5 turns the numbers into actions. It uses three parts of the contest data that F1 to F4 leave aside: the basket
recipes (`BOM.csv`), the demand plan (`SC_Data.DemandPlan`) and SCO's stock limits (`SC_Data.InventoryThreshold`).
The warehouse stocks only ingredients (`PART001` to `PART016`); the eight gift baskets (`PROD001` to `PROD008`) are
built from them.

```bash
curl -u <user> "http://localhost:52773/crunchco/api/v1/monday"
```

[`CrunchCo.Monday.Service`](src/CrunchCo/Monday/Service.cls) reads SCO (read only), applies the rules in
[`CrunchCo.Monday.Planner`](src/CrunchCo/Monday/Planner.cls) and returns one view, shown on the Sleigh Board page and also behind four IRIS BI KPIs.
`GET /monday` takes the same optional `asOf` as the next-lot API and is documented at `/crunchco/api/v1/docs`.

| Part | Rule | Contest data (2026-12-11) |
| --- | --- | --- |
| Basket recipes (F5.1) | The installer loads `BOM.csv` with SCO's own `DataLoader.LoadBOM`, which `LoadData` skips; that loader cannot read the contest file as is (BUG-3), so a normalized copy is loaded and the 39 rows are checked | 39 rows, 8 baskets |
| Will the baskets ship? (F5.2) | Open orders (`Open`, `PartialShip`) committed up to the reference date + 7 days, overdue ones included. Lines go by committed day; each basket line is built whole or not at all, first expired first out, from lots that still have 21 days left on the ship day and from trucks on the road that arrive by then (assumed fresh). **Ready**: stock on hand only. **Waiting**: needs a truck. **At risk**: a part is short; the first short part blocks it | 181 orders, 274 baskets: 130 ready, 51 waiting on Candy Canes (only 70 eligible units on hand), 0 at risk |
| Call list (F5.3) | Per supplier: trucks still on the road after their ETA and open purchase order lines past the requested date. First the suppliers whose late parts baskets wait on, then the most late units | 6 suppliers, 48 trucks past ETA (up to 7 days); Harvest Hollow Nut Co. first |
| Reorder (F5.4) | Parts on hand below the SCO minimum. Position = on hand + in transit + open purchase order units not shipped. REORDER (suggest maximum - position) when the position is below the minimum too; COVERED otherwise | 4 parts below the minimum, all covered by what is on the way |
| Use it or lose it (F5.5) | The demand plan (quantity / days, times the recipe) eats the lots first expired, first out, until each lot's last shipping day (expiry - 21 days). What is left then is at risk. Lots whose last day is after the plan ends are not judged | e.g. 2,774 Milk Chocolate Truffles whose last shipping day is today |
| Monday to-do (F5.6) | Up to 7 actions: humidity critical, parts that block baskets, suppliers to call, lots to use, parts to reorder; at most 2 of each kind (1 reorder). "Nothing urgent today" when nothing is due | Humidity, two calls, two use-or-lose lots |

## Interactive API docs for any `%CSP.REST` class (Community Idea)

Idea: [DPI-I-767 "Automatically Expose Interactive API Documentation"](https://ideas.intersystems.com/ideas/DPI-I-767)
(status Community Opportunity, checked 2026-12-07).

Open http://localhost:52773/crunchco/api/v1/docs: Swagger UI lists `GET /items/{itemId}/next-batch`. Click
**Authorize**, enter an IRIS user name and password, then **Execute** to get the next lot. Sam's warehouse team
can try the API in a browser, with no curl and no Postman.

Any hand-written dispatch class gets the same by changing its superclass, with no documentation code:

```objectscript
Class My.API Extends CrunchCo.REST.DocsBase   // instead of %CSP.REST
{
XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes><Route Url="/hello/:name" Method="GET" Call="Hello"/></Routes>
}

/// Say hello
ClassMethod Hello(name As %String) As %Status
{
    write {"message": ("Hello, "_name_"!")}.%ToJSON()
    quit $$$OK
}
}
```

That is [CrunchCo.REST.Example](src/CrunchCo/REST/Example.cls), installed at
http://localhost:52773/crunchco/api/example/docs. The class gets:

- `<app>/openapi.json`: an OpenAPI 3.0 document built from the `UrlMap` routes (including `Map` forwards), the
  handler signatures (`:name` segments become path parameters) and the handlers' `///` comments (first line is the
  summary). Optional tags in those comments add what a signature cannot say: `@query name type [required] text`,
  `@response code [{Schema}] text`, `@param name text`, `@tag name`. Schemas go in an optional
  `XData OpenAPIComponents` JSON block. The document is cached and rebuilt when the class is recompiled, so it never
  goes stale.
- `<app>/docs`: Swagger UI 5.36.0, served from the database: no CDN, works without internet.
- With `DOCSREQUIRELOGIN = 1` (default), the docs open without a login but every API route still requires an IRIS
  login (401 with a Basic challenge), and the spec declares HTTP Basic auth so **Authorize** works. The web
  application allows both password and unauthenticated access for this.

### How this differs from what IRIS already provides

| | IRIS today | `CrunchCo.REST.DocsBase` |
| --- | --- | --- |
| OpenAPI for **spec-first** REST apps (`%REST.Spec`) | Yes, via `/api/mgmnt/v2/{namespace}/{app}` | Not needed |
| OpenAPI for **hand-written** `%CSP.REST` dispatch classes | No: `/api/mgmnt` and `%REST.API` ignore them | Generated from the `UrlMap` and the handlers, at `<app>/openapi.json` |
| Interactive UI | None built in; the docs suggest pointing an external Swagger UI at the spec | `<app>/docs`, bundled, offline |
| Effort per class | Write and maintain a spec by hand | Change the superclass; optional `///` tags |
| `%iKnow.REST.Utils` Swagger generation | Internal and deprecated | Not used; reference only |

Swagger UI is Apache-2.0 licensed: see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) and the `LICENSE` and
`NOTICE` files kept with it in [web/swagger-ui/](web/swagger-ui/).

## Demo: Sam's Monday morning

Open <http://localhost:52773/csp/sleighboard/index.html>: the Today tab of the Sleigh Board page answers in one
sentence, then the steps below.

1. **Sam's Monday to-do** answers first: protect the cookies from humidity, call Harvest Hollow Nut Co. and Cocoa
   Ridge Chocolatiers (trucks up to 7 days past their ETA; 61 baskets in 51 orders wait on their Candy Canes), use
   2,774 Milk Chocolate Truffles and 410 Honey Roasted Cashews today or lose them.
2. **Frost Watch** is red: humidity is 74% and the forecast peaks at 83% this afternoon. The SCO issue
   *"Humidity 74% at LOC-WARE-001 (threshold 70%), forecast peak 83%; 5 sensitive products in stock"* is already open
   in Issue Management, listing the cookies and candy canes in stock. Sam moves them to the dry room.
3. **Will the baskets ship?** is WARNING: of the 181 orders due by 2026-12-18, 130 can be built from stock and 51
   wait on late trucks; none is at risk yet. The **Call list** says whom to chase and for what.
4. **Near-expiry stock** is CRITICAL: half the stock (49.8%) expires within 21 days. **Use it or lose it** names the
   lots the forecast will not use in time; **Fresh by Christmas** shows 61,189 units under 21 days and 5,091 already
   expired.
5. **Pack first** says which lot to ship next for the products closest to expiry; the same answer comes from the API
   (`GET /crunchco/api/v1/items/{itemId}/next-batch`) for the packing station.
6. **Sales orders on time** (63.2%) and **Supplier on-time rate** (82.8%, WARNING) show the service level;
   **Naughty or Nice** names the suppliers with the worst record: Prairie Crunch Snacks and Golden Oven Bakery.
7. **Revenue by product** shows which gift baskets matter most this season.

Video: [Sleigh Board on YouTube](https://youtu.be/boLTSM3s48E).

## Own dataset

[data/own_dataset](data/own_dataset/README.md) adds a test warehouse (`LOC-TEST-001`) with five suppliers and ten lots
that cover the edge cases the contest data lacks: an always-late supplier, a punctual one, a single delivery, a supplier
with no deliveries, a partial delivery, shipments at risk, an inconsistent shipment, expired lots, lots expiring in
10 and exactly 21 days, a zero-quantity lot and ties on expiration day and quantity. It uses the contest CSV layout and
is loaded by SCO's own loaders. Sam's views filter on `WarehouseLocationId`, so it never mixes with the contest data.

## Power BI report (Business Intelligence)

![Sleigh Board report in Power BI Desktop](bi/SleighBoard.png)

[`bi/SleighBoard.pbix`](bi/SleighBoard.pbix) is a Power BI Desktop report on Sleigh Board data, with two pages.

- **Overview** (above): near expiry, sales on time, suppliers on time and total revenue, the shelf life of the stock,
  sales orders by result, on-time delivery by supplier and revenue by gift basket. It reads the same IRIS BI cubes as
  the Sleigh Board page, so the numbers are the same (contest data: 49.8%, 63.2%, 82.8%, $361,968).
- **Supplier follow-up** (below) helps Sam decide whom to call. Sam picks a supplier in the list, or clicks its column
  in *At risk by supplier*, and the page shows that supplier's on-time rate, late deliveries, average days late and
  what is at risk: every order or shipment past its promised date that has not arrived, with purchase order,
  products, units, promised and expected dates and days overdue, most overdue first. Its late deliveries come below.
  The list filters everything but the chart, which keeps comparing all suppliers. These are the F1 numbers for each
  supplier: Golden Oven Bakery has 63.7% on time, 106 late deliveries, 2.8 days late on average and 5 at risk, 1 to
  5 days overdue.

![Supplier follow-up page in Power BI Desktop, with Golden Oven Bakery selected](bi/SleighBoard-suppliers.png)

**What IRIS provides.** Four read-only SQL views in the schema `CrunchCo_BI` ([`CrunchCo.BI`](src/CrunchCo/BI)),
installed with the package, give the cube facts readable column names (the cube tables use generated names such as
`Dx3945174905`). Any ODBC or JDBC client can read them; `CrunchCo.Test.BI` checks them against the page's KPIs and
against F1's numbers for each supplier.

| View | One row per | Columns |
| --- | --- | --- |
| `CrunchCo_BI.Stock` | lot (cube `SleighInventory`) | Location, Product, ExpiryBucket, BucketOrder, Units |
| `CrunchCo_BI.SalesOrders` | sales order (cube `SleighSalesOrders`) | Result, OrderStatus, OnTime, Late, Pending |
| `CrunchCo_BI.SupplierDeliveries` | supplier delivery (cube `SupplierDeliveries`, F1), and open purchase order past its promised date with no shipment | Location, Supplier, Status, OnTime, Late, AtRisk, Counted, LateDays, Shipment, PurchaseOrder, Products, Units, Promised, Arrived, Expected, OverdueDays |
| `CrunchCo_BI.Revenue` | sales order line (SCO cube `SalesOrderLineCube`) | GiftBasket, Units, Revenue |

Like F1, `CrunchCo_BI.SupplierDeliveries` counts an open purchase order that is past its promised date and has no
shipment as at risk. `OverdueDays` is counted up to the configured reference date, which SQL reads as
`CrunchCo.Config_ReferenceDate()`.

Each table of the report imports one of these views over ODBC (the Revenue table in Power BI's TMDL view):

![Power Query source of the Revenue table: Odbc.DataSource with the InterSystems IRIS ODBC driver, schema CrunchCo_BI, view Revenue](bi/PowerBI-ODBC-query.png)

**Open the report.** Open `bi/SleighBoard.pbix` in Power BI Desktop (free from Microsoft, Windows; made with
version 2.160). The data of the last refresh is saved in the file, so the report opens without IRIS and without a
login.

![The report in Power BI Desktop: its two pages, and the four tables read from IRIS in the Data pane](bi/PowerBI-Desktop.png)

**Refresh it from your IRIS.**

1. Install the 64-bit InterSystems IRIS ODBC driver on the same machine. It comes with an InterSystems IRIS
   install; see [ODBC driver packages](https://intersystems-community.github.io/iris-driver-distribution/odbc.html)
   for the other sources. Power BI lists it as `InterSystems IRIS ODBC35`.
2. The report connects to `localhost` on port 1990, the port of the start next to the contest setup (see
   [Installation](#docker-compose-recommended)). If you started Sleigh Board on the default ports, set the parameter
   `IrisPort` to 1972 in Home > Transform data > Edit parameters (`IrisServer` for another host), then Apply changes.
3. Home > Refresh. IRIS asks for a login on every SQL connection, so when Power BI asks for the ODBC credentials,
   choose Database and enter an IRIS user of the `SC` namespace and its password (see [First login](#first-login)).
   Power BI keeps them on your machine, not in the file (File > Options and settings > Data source settings).

Filters on the report pages keep the stock and the supplier deliveries to the warehouse `LOC-WARE-001`, as on the
Sleigh Board page; the views also hold the test warehouse of the [own dataset](#own-dataset). The report theme is
[`bi/SleighBoard-theme.json`](bi/SleighBoard-theme.json) (View > Themes > Browse for themes, for a new report).

## How to run the tests

With the stack running:

```bash
./scripts/test.sh
```

It runs every `%UnitTest` class in `tests/` inside the container and exits non-zero if any test fails.
HTTP tests create a throwaway IRIS user with a random password and delete it afterwards; no credential is stored.
Humidity tests run synthetic series against the test warehouses (`LOC-TEST-001`, `LOC-TEST-002`) and delete the
issues, readings and episodes they create.
With IPM: `zpm "crunchco-sleigh-board test"`.

## Design decisions and data assumptions

See [docs/DATA_DISCOVERY.md](docs/DATA_DISCOVERY.md) for the SCO data model, the dataset profile and the decisions
taken before coding. Main points so far:

- The app runs in SCO's `SC` namespace, next to the SCO data model, cubes, KPIs and issues.
- SCO master data is read only. The only writes are the one-time load of the contest and own datasets (including
  the basket recipes, `BOM.csv`, which SCO's `LoadData` skips), the SCO KPI definitions and humidity issues.
- Every date rule uses the configurable reference date, so results are deterministic.
- Web applications `/crunchco/api/v1` and `/crunchco/api/example` use IRIS password login. They also allow
  unauthenticated access only so the docs open in a browser; API routes answer 401 without a login. They grant the
  namespace database role, so any IRIS user can call them. F2 uses embedded SQL with host variables (parameterized).
- A lot with no expiration date would be treated as expired (the dataset has none).
- The page web application `/csp/sleighboard` accepts password login only, serves no IRIS BI page and grants the
  role `CrunchCo_Dashboard` (use of IRIS BI and `SELECT` on `SC_Data`). The page reads its KPIs as the logged-in user.
- Humidity hosts are added to SCO's own production (one production runs per namespace), idempotently, without
  changing SCO's items; the change is saved in the production class so it survives a restart.
- Humidity issues use `triggerType` `externalEvent`, `impactedObjectType` `Location` and severity 2. SCO does not
  document a severity scale, so the value 2 is an assumption.

## Bonus Table

<table>
<thead>
<tr><th width="25%">Bonus Title</th><th width="62%">Proof</th><th width="13%">Added</th></tr>
</thead>
<tbody>
<tr><td>Build Your Own Dataset</td><td><a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/data/own_dataset/README.md">data/own_dataset</a>: test warehouse with supplier and lot edge cases, loaded by the installer with SCO's loaders, documented against the SCO data model; used by the F1 tests</td><td>+</td></tr>
<tr><td>Business Intelligence Visualization</td><td><a href="#power-bi-report-business-intelligence">Power BI report</a>: <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/bi/SleighBoard.pbix"><code>bi/SleighBoard.pbix</code></a> in Power BI Desktop over ODBC, on the SQL views <code>CrunchCo_BI</code> (<a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/src/CrunchCo/BI"><code>CrunchCo.BI</code></a>) of the IRIS BI cubes, with the Sleigh Board page's numbers; interactive page <em>Supplier follow-up</em>: pick a supplier, see what is at risk and its late deliveries, decide whom to call; numbers checked against the KPIs and F1 in <code>CrunchCo.Test.BI</code>; screenshots: <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/bi/SleighBoard.png">overview</a>, <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/bi/SleighBoard-suppliers.png">supplier follow-up</a>, <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/bi/PowerBI-Desktop.png">Power BI Desktop</a>, <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/bi/PowerBI-ODBC-query.png">ODBC query</a></td><td>+</td></tr>
<tr><td>Embedded Python</td><td><a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/src/CrunchCo/Supplier/Metrics.cls"><code>CrunchCo.Supplier.Metrics.DelayStats</code></a> (<code>Language = python</code>): average, max and P90 delay per supplier, called by the F1 service and checked against reference SQL in <code>CrunchCo.Test.F1</code></td><td>+</td></tr>
<tr><td>Docker Container Usage</td><td><a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/docker-compose.yml">docker-compose.yml</a>, <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/Dockerfile">Dockerfile</a>: one <code>docker compose up -d --build</code> runs SCO with the app and the contest data, plus a <code>weather-mock</code> container that stands in for Open-Meteo as the external humidity source; <code>./scripts/test.sh</code> tests it</td><td>+</td></tr>
<tr><td>IPM Package Deployment</td><td><a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/module.xml">module.xml</a>: classes, datasets and Swagger UI in one package; installed with IPM in the Docker build and tested as a <code>.tgz</code> package in a clean SCO container; published to the <a href="https://pm.community.intersystems.com/packages/crunchco-sleigh-board">community registry</a> (1.2.0): <code>zpm "install crunchco-sleigh-board"</code></td><td>+</td></tr>
<tr><td>Online Demo</td><td><a href="http://163.176.71.47:52774/csp/sleighboard/index.html">http://163.176.71.47:52774/csp/sleighboard/index.html</a>, user <code>demo</code>, password <code>demo</code> (see <a href="#tldr">TL;DR</a>); API docs at <a href="http://163.176.71.47:52774/crunchco/api/v1/docs">http://163.176.71.47:52774/crunchco/api/v1/docs</a></td><td>+</td></tr>
<tr><td>Implement an InterSystems Community Idea</td><td><a href="https://ideas.intersystems.com/ideas/DPI-I-767">DPI-I-767</a> (Community Opportunity): <a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/src/CrunchCo/REST/DocsBase.cls"><code>CrunchCo.REST.DocsBase</code></a> gives any hand-written <code>%CSP.REST</code> class <code>/openapi.json</code> and an offline Swagger UI at <code>/docs</code> by inheritance; used by the F2 and F5 API (<code>/crunchco/api/v1/docs</code>) and a minimal example; tested in <code>CrunchCo.Test.Docs</code>. It lets the warehouse team try the next-lot API that tells Sam which lot to pack, from a browser, with no extra tools. See <a href="#interactive-api-docs-for-any-csprest-class-community-idea">Interactive API docs</a></td><td>+</td></tr>
<tr><td>Find a Bug in Supply Chain Orchestrator</td><td><a href="https://github.com/muriloprzy-code/crunchco-sleigh-board/blob/main/docs/SCO_BUGS.md">docs/SCO_BUGS.md</a>, with steps to reproduce on <code>supplychainorchestrator-community:2026.1-1.7.3</code>: <strong>BUG-1</strong> <code>SalesOrderCube</code> marks orders shipped on the committed day as Late (1,933 Late instead of 1,145 by day), reported as <a href="https://github.com/intersystems-community/sco-bug-reports/issues/56">sco-bug-reports#56</a>; <strong>BUG-2</strong> <code>DataLoader</code> drops <code>TransportMode</code> and <code>LatestCoordinate</code> from shipment files, reported as <a href="https://github.com/intersystems-community/sco-bug-reports/issues/57">sco-bug-reports#57</a>. Reconfirmed on a clean install on 2026-12-08. Also <strong>BUG-3</strong>: <code>LoadData</code> skips <code>BOM.csv</code>, and <code>LoadBOM</code> cannot read the contest file (file name case, header spaces, <code>NO</code>/<code>YES</code> booleans) yet returns OK with 0 rows</td><td>+</td></tr>
<tr><td>Complete the Survey</td><td>Contest survey on building with SCO, completed on 2026-12-17</td><td>+</td></tr>
<tr><td>First Article on Developer Community</td><td><a href="https://community.intersystems.com/post/sleigh-board-what-are-your-mondays-sam%E2%80%99s-are-about-get-better">Sleigh Board: What are your Mondays like? Sam’s are about to get better!</a></td><td>+</td></tr>
<tr><td>Second Article on Developer Community</td><td><a href="https://pt.community.intersystems.com/post/sleigh-board-como-s%C3%A3o-suas-segundas-feiras-do-sam-est%C3%A3o-prestes-ficar-melhores">Sleigh Board: Como são as suas segundas-feiras? As do Sam estão prestes a ficar melhores!</a> (Portuguese)</td><td>+</td></tr>
<tr><td>Video</td><td><a href="https://youtu.be/boLTSM3s48E">Sleigh Board - InterSystems Programming Contest: Holiday Rush Supply Chain</a> on YouTube</td><td>+</td></tr>
</tbody>
</table>

## Authors

| Author | Developer Community profile |
| --- | --- |
| Murilo Przybyloviecz | [Murilo.Przyby](https://community.intersystems.com/user/murilo-przyby) |
| Andre Larsen Barbosa | [Andre.LarsenBarbosa](https://community.intersystems.com/user/andre-larsenbarbosa) |

## License

MIT, see [LICENSE](LICENSE). The contest dataset, downloaded into `data/contest/` at install, is MIT licensed by
InterSystems Corporation.
The own dataset in `data/own_dataset/` is part of this project. Swagger UI (`web/swagger-ui/`) is Apache-2.0,
see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
