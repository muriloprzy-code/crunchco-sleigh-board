# Sleigh Board

*Holiday supply chain command center for InterSystems Supply Chain Orchestrator.*

## TL;DR

Sleigh Board is an InterSystems IRIS app for Sam, the warehouse manager at CrunchCo Distribution.
On one screen it answers Monday-morning questions: which supplier to chase, which lot to pack first, and where
humidity threatens the stock. It runs on the SCO Community Edition image with the contest dataset preloaded:

```bash
docker compose up -d --build
```

> Status: work in progress. Done: skeleton, Docker, IPM, installer, own dataset and the supplier on-time KPI (F1).

## Sam's problem and the solution

| Problem | Feature | Status |
| --- | --- | --- |
| Suppliers deliver late | Supplier on-time delivery KPI | Done (see below) |
| Stock expires before it is packed | Next-expiring lot API (FEFO) | Planned |
| Humidity softens cookies and candy canes | Humidity alerts raised as SCO issues | Planned |
| No single view of the warehouse | Sleigh Board dashboard | Planned |

## Prerequisites

- Docker Desktop (or Docker Engine with Compose v2).
- Internet access during the image build only (base image and the pinned IPM release). The running app needs no internet.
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
| `HumidityThreshold` | `70` | Relative humidity (%) that raises an alert |
| `OnTimeTarget` | `90` | Supplier on-time target (%): at or above is OK |
| `OnTimeWarningFloor` | `80` | Supplier on-time rate (%) at or above which the status is WARNING; below it, CRITICAL |
| `WarehouseLocationId` | `LOC-WARE-001` | The warehouse shown. The own test dataset lives in `LOC-TEST-001` |
| `HumiditySourceMode` | `offline` | `offline` (bundled readings) or `live` (Open-Meteo) |
| `HumidityPollSeconds` | `3600` | Humidity polling interval |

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
With IPM: `zpm "crunchco-sleigh-board test"`.

## Design decisions and data assumptions

See [docs/DATA_DISCOVERY.md](docs/DATA_DISCOVERY.md) for the SCO data model, the dataset profile and the decisions
taken before coding. Main points so far:

- The app runs in SCO's `SC` namespace, next to the SCO data model, cubes, KPIs and issues.
- SCO master data is read only. The only writes are the one-time load of the contest and own datasets, the SCO KPI
  definition, and, later, humidity issues.
- Every date rule uses the configurable reference date, so results are deterministic.

## Bonus Table

| Bonus title | Proof | Added |
| --- | --- | --- |
| Create your own dataset | [data/own_dataset](data/own_dataset/README.md): test warehouse with supplier and lot edge cases, loaded by the installer with SCO's loaders, documented against the SCO data model; used by the F1 tests | + |
| Business Intelligence visualization |  |  |
| Embedded Python | [`CrunchCo.Supplier.Metrics.DelayStats`](src/CrunchCo/Supplier/Metrics.cls) (`Language = python`): average, max and P90 delay per supplier, called by the F1 service and checked against reference SQL in `CrunchCo.Test.F1` | + |
| Docker container usage | [docker-compose.yml](docker-compose.yml), [Dockerfile](Dockerfile): one `docker compose up -d --build` runs SCO with the app and the contest data; `./scripts/test.sh` tests it | + |
| IPM package deployment | [module.xml](module.xml); installed with IPM in the Docker build (publishing to the registry comes in Stage 6) |  |
| Online demo |  |  |
| Implement an InterSystems Community Idea |  |  |
| Find a bug in Supply Chain Orchestrator |  |  |
| Complete the survey |  |  |
| First article on Developer Community |  |  |
| Second article on Developer Community |  |  |
| Video |  |  |

## Author

Murilo Przybyloviecz. Developer Community profile: *to be added*.

## License

MIT, see [LICENSE](LICENSE). The contest dataset in `data/contest/` is MIT licensed by InterSystems Corporation.
The own dataset in `data/own_dataset/` is part of this project.
