# Sleigh Board

*Holiday supply chain command center for InterSystems Supply Chain Orchestrator.*

## TL;DR

Sleigh Board is an InterSystems IRIS app for Sam, the warehouse manager at CrunchCo Distribution.
On one screen it answers Monday-morning questions: which supplier to chase, which lot to pack first, and where
humidity threatens the stock. It runs on the SCO Community Edition image with the contest dataset preloaded:

```bash
docker compose up -d --build
```

> Status: work in progress. Done: skeleton, Docker, IPM, installer, own dataset, the supplier on-time KPI (F1),
> the next-lot API (F2), interactive API docs for any `%CSP.REST` class (Community Idea DPI-I-767) and
> humidity alerts raised as SCO issues (F3).

## Sam's problem and the solution

| Problem | Feature | Status |
| --- | --- | --- |
| Suppliers deliver late | Supplier on-time delivery KPI | Done (see below) |
| Stock expires before it is packed | Next-expiring lot API (FEFO) | Done (see below) |
| Humidity softens cookies and candy canes | Humidity alerts raised as SCO issues | Done (see below) |
| No single view of the warehouse | Sleigh Board dashboard | Planned |

## Prerequisites

- Docker Desktop (or Docker Engine with Compose v2).
- Internet access during the image build only (base image and the pinned IPM release). The running app needs no
  internet: humidity runs from a bundled fixture unless you switch to live mode.
- Free ports 52773 (web) and 1972 (superserver), or other ports set with `SB_WEB_PORT` / `SB_SUPERSERVER_PORT`.

## Installation

### Docker Compose (recommended)

```bash
git clone <this repository>
cd crunchco-sleigh-board
docker compose up -d --build
```

The build installs IPM, loads the module with IPM, loads the contest dataset and the own dataset into the `SC` namespace,
builds the cubes and registers the SCO Business KPI.
When it finishes, the Management Portal is at
http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen?$NAMESPACE=SC.
Log in with the default credentials of the SCO Community Edition image.
The API and its interactive docs are at http://localhost:52773/crunchco/api/v1/docs.

If the contest setup stack already uses ports 52773 and 1972, start Sleigh Board on other ports:

```bash
SB_WEB_PORT=52790 SB_SUPERSERVER_PORT=1990 docker compose up -d --build
```

### IPM (into an existing SCO instance)

In the `SC` namespace of an SCO instance with IPM installed:

```objectscript
zpm "load /path/to/crunchco-sleigh-board"
```

The installer runs on activation. It keeps any configuration you changed, loads the bundled contest
dataset only if the SCO tables are empty, and loads the own dataset only once.

Check that it worked:

```objectscript
write ##class(CrunchCo.Installer).IsDatasetLoaded()      // 1
write ##class(CrunchCo.Installer).IsOwnDatasetLoaded()   // 1
write ##class(CrunchCo.Config).Get("ReferenceDate")   // 2026-12-11
```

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
| `HumiditySourceMode` | `offline` | `offline` (bundled readings) or `live` (Open-Meteo) |
| `HumidityPollSeconds` | `3600` | Humidity polling interval (applies without a restart) |
| `DefaultLatitude` / `DefaultLongitude` | `40.26407` / `-76.79541` | Coordinates used when the SCO location has none (the contest warehouse, Harrisburg, PA) |
| `SensitiveProducts` | `PART001,PART003,PART004,PART005,PART006` | Humidity-sensitive products listed in alerts: the cookies and the candy canes |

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
| `CrunchCo Open-Meteo` | `CrunchCo.Humidity.WeatherOperation` | Business operation: bundled fixture (offline) or Open-Meteo `relative_humidity_2m`, current and next 48 h (live) |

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
- If Open-Meteo fails, the poll is logged as a warning, the last reading is kept and the data is marked *STALE*; the
  production keeps running.
- KPI `WarehouseHumidity`: current value, forecast peak, threshold, status (OK, WARNING, CRITICAL), alert open, reading
  time, data FRESH or STALE, SCO issue id.

**Offline mode (default).** `data/humidity_fixture.csv` holds hourly readings around the reference date: 74% observed
on 2026-12-11 at 08:00 and a forecast peak of 83% at 16:00. The installer runs the first poll, so right after
`docker compose up` there is an open issue: *"Humidity 74% at LOC-WARE-001 (threshold 70%), forecast peak 83%;
5 sensitive products in stock"*. See it in SCO's Issue Management, or:

```objectscript
write ##class(CrunchCo.Humidity.Monitor).State().%ToJSON()
```

**Live mode.** With internet access, switch to Open-Meteo (HTTPS, TLS configuration `CrunchCo Open-Meteo`); the next
poll uses real data for the warehouse coordinates:

```objectscript
do ##class(CrunchCo.Config).Set("HumiditySourceMode", "live")
```

The dataset is from 2026 and the reference date is fixed, so offline mode is the main demo path; live mode shows
today's real humidity.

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

## Own dataset

[data/own_dataset](data/own_dataset/README.md) adds a test warehouse (`LOC-TEST-001`) with five suppliers and ten lots
that cover the edge cases the contest data lacks: an always-late supplier, a punctual one, a single delivery, a supplier
with no deliveries, a partial delivery, shipments at risk, an inconsistent shipment, expired lots, lots expiring in
10 and exactly 21 days, a zero-quantity lot and ties on expiration day and quantity. It uses the contest CSV layout and
is loaded by SCO's own loaders. Sam's views filter on `WarehouseLocationId`, so it never mixes with the contest data.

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
- SCO master data is read only. The only writes are the one-time load of the contest and own datasets, the SCO KPI
  definition, and, later, humidity issues.
- Every date rule uses the configurable reference date, so results are deterministic.
- Web applications `/crunchco/api/v1` and `/crunchco/api/example` use IRIS password login. They also allow
  unauthenticated access only so the docs open in a browser; API routes answer 401 without a login. They grant the
  namespace database role, so any IRIS user can call them. F2 uses embedded SQL with host variables (parameterized).
- A lot with no expiration date would be treated as expired (the dataset has none).
- Humidity hosts are added to SCO's own production (one production runs per namespace), idempotently, without
  changing SCO's items; the change is saved in the production class so it survives a restart.
- Humidity issues use `triggerType` `externalEvent`, `impactedObjectType` `Location` and severity 2. SCO does not
  document a severity scale, so the value 2 is an assumption.

## Bonus Table

| Bonus title | Proof | Added |
| --- | --- | --- |
| Create your own dataset | [data/own_dataset](data/own_dataset/README.md): test warehouse with supplier and lot edge cases, loaded by the installer with SCO's loaders, documented against the SCO data model; used by the F1 tests | + |
| Business Intelligence visualization |  |  |
| Embedded Python | [`CrunchCo.Supplier.Metrics.DelayStats`](src/CrunchCo/Supplier/Metrics.cls) (`Language = python`): average, max and P90 delay per supplier, called by the F1 service and checked against reference SQL in `CrunchCo.Test.F1` | + |
| Docker container usage | [docker-compose.yml](docker-compose.yml), [Dockerfile](Dockerfile): one `docker compose up -d --build` runs SCO with the app and the contest data; `./scripts/test.sh` tests it | + |
| IPM package deployment | [module.xml](module.xml); installed with IPM in the Docker build (publishing to the registry comes in Stage 6) |  |
| Online demo |  |  |
| Implement an InterSystems Community Idea | [DPI-I-767](https://ideas.intersystems.com/ideas/DPI-I-767) (Community Opportunity): [`CrunchCo.REST.DocsBase`](src/CrunchCo/REST/DocsBase.cls) gives any hand-written `%CSP.REST` class `/openapi.json` and an offline Swagger UI at `/docs` by inheritance; used by the F2 API (`/crunchco/api/v1/docs`) and a minimal example; tested in `CrunchCo.Test.Docs`. See [Interactive API docs](#interactive-api-docs-for-any-csprest-class-community-idea) | + |
| Find a bug in Supply Chain Orchestrator |  |  |
| Complete the survey |  |  |
| First article on Developer Community |  |  |
| Second article on Developer Community |  |  |
| Video |  |  |

## Author

Murilo Przybyloviecz. Developer Community profile: *to be added*.

## License

MIT, see [LICENSE](LICENSE). The contest dataset in `data/contest/` is MIT licensed by InterSystems Corporation.
The own dataset in `data/own_dataset/` is part of this project. Swagger UI (`web/swagger-ui/`) is Apache-2.0,
see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
