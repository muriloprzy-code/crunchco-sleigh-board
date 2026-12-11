# SCO bugs found (candidates)

Environment: `supplychainorchestrator-community:2026.1-1.7.3` (IRIS 2026.1 Build 234U), namespace `SC`,
contest dataset loaded with `SC.Core.Util.DataLoader.LoadData`. Found during Stage 0 on 2026-12-07.
Status: BUG-1 and BUG-2 are claimed in the README Bonus Table. All three were reproduced again on a clean
install (`docker compose up -d --build`) on 2026-12-08 with the same results.

## Reproduce BUG-1 and BUG-2 from a terminal

A fresh SCO Community Edition container and the official contest dataset are enough; nothing of Sleigh Board is
needed. Checked again on 2026-12-10 on a new container.

```bash
git clone https://github.com/isc-chlangle/sc-developer-contest-setup.git
docker run -d --name sco-bug containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3
docker exec sco-bug iris qlist     # repeat until it says "running" (about a minute)
docker cp sc-developer-contest-setup/dataset sco-bug:/tmp/dataset
docker exec -it sco-bug iris session IRIS -U SC
```

In the IRIS terminal that opens, load the data with SCO's own loader:

```objectscript
do ##class(SC.Core.Util.DataLoader).LoadData("/tmp/dataset/")
```

**BUG-1.** The order below was shipped on its committed day, nine hours after midnight, and SCO counts it as late:

```objectscript
do ##class(%SQL.Statement).%ExecDirect(,"SELECT o.committedShipDate, s.actualShipDate FROM SC_Data.SalesOrder o, SC_Data.SalesShipmentLine l, SC_Data.SalesShipment s WHERE l.salesOrderId = o.uid AND s.uid = l.salesShipmentId AND o.uid = '007084a5-e611-4390-84a6-bc30a333521a'").%Display()
write ##class(SC.Core.Util.CubeUtil).getSOLateShipHours("007084a5-e611-4390-84a6-bc30a333521a")
do ##class(%DeepSee.Utils).%BuildCube("SalesOrderCube")
do ##class(%DeepSee.ResultSet).%ExecuteDirect("SELECT [Measures].[%COUNT] ON 0, [latestShipVsCommitted].[H1].[status].Members ON 1 FROM [SalesOrderCube]").%Print()
```

Result: committed `2026-12-07 00:00:00`, shipped `2026-12-07 09:00:00`; `getSOLateShipHours` returns `9`, above the
8-hour limit of the cube, so the order is `Late`. The cube shows OnTime 1,287, Late 1,933, Unknown 400; compared by
day, 1,145 are late.

**BUG-2.** `salesShipments.csv` has 139 rows with `TransportMode` and 270 with `LatestCoordinate`
(`supplyShipments.csv`: 55 and 110); after the load both columns are empty:

```objectscript
do ##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(transportMode), COUNT(latestCoordinate), COUNT(*) FROM SC_Data.SalesShipment").%Display()
do ##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(transportMode), COUNT(latestCoordinate), COUNT(*) FROM SC_Data.SupplyShipment").%Display()
```

Result: `0 0 4204` and `0 0 1777`. Clean up with `halt` and `docker rm -f sco-bug`.

## BUG-1: `SalesOrderCube` marks orders shipped on the committed day as Late

**Reported:** [intersystems-community/sco-bug-reports#56](https://github.com/intersystems-community/sco-bug-reports/issues/56)

**Where:** `SC.Core.Analytics.Cube.SalesOrderCube`, dimension `latestShipVsCommitted`,
`sourceExpression = ##class(SC.Core.Util.CubeUtil).getSOLateShipHours(%source.uid)`, `rangeExpression = (,8]:OnTime;(8,):Late;`.

**Problem:** `committedShipDate` is a date commitment, stored as midnight (`2026-12-07 00:00:00`) by SCO's own
loader. A shipment that leaves on that same day at 09:00 is 9 hours "late" and falls into `Late`.

**Steps to reproduce**

1. Load the contest dataset: `do ##class(SC.Core.Util.DataLoader).LoadData("<dir>/")`.
2. `write ##class(SC.Core.Util.CubeUtil).getSOLateShipHours("007084a5-e611-4390-84a6-bc30a333521a")`
   (committedShipDate `2026-12-07 00:00:00`, shipped `2026-12-07 09:00:00`) -> `9`.
3. MDX: `SELECT [Measures].[%COUNT] ON 0, [latestShipVsCommitted].[H1].[status].Members ON 1 FROM [SalesOrderCube]`
   -> OnTime 1,287, Late 1,933, Unknown 400.

**Expected:** comparing by day gives 2,075 on time and 1,145 late among the 3,220 shipped orders; 788 orders
shipped on the committed day are misclassified.

## BUG-2: `DataLoader` drops `TransportMode` and `LatestCoordinate` from shipment files

**Reported:** [intersystems-community/sco-bug-reports#57](https://github.com/intersystems-community/sco-bug-reports/issues/57)

**Where:** `SC.Core.Util.DataLoader.LoadSalesShipment` / `LoadSupplyShipment`.

**Steps to reproduce**

1. Load the contest dataset as above. `salesShipments.csv` has 139 rows with `TransportMode` (e.g. `Truck`) and 270 with `LatestCoordinate`.
2. `SELECT COUNT(transportMode), COUNT(latestCoordinate) FROM SC_Data.SalesShipment` -> `0, 0`.
3. `SalesShipmentCube` `[transportMode].[H1].[mode]` shows only `Unknown` (4,204).

**Expected:** the columns exist in `SC_Data.SalesShipment` / `SupplyShipment` and should be loaded.

## BUG-3: `BOM.csv` cannot be loaded with SCO's own loader, and the failure is silent

`LoadData(dir)` loads 16 files but never `BOM.csv`, although `LoadBOM(dir)` exists. `SC_Data.BOM` stays empty
(39 rows in the file). Calling `SC.Core.Util.DataLoader.LoadBOM(dir)` on the contest folder does not help either:

1. it reads `bom.csv` (lower case), while the contest file is `BOM.csv` (Linux file names are case sensitive);
2. with the file renamed, `LOAD DATA` stops: `Invalid VALUE column, 'parentitemid' is not defined in header`
   (the header says `Parent Item Id`, `Unit of Measure`, `Is Alternate`, with spaces);
3. with the spaces removed, every row fails: `Field 'SC_Data.BOM.isAlternate' (value 'NO') failed validation`
   (the column is boolean; the file says `NO`/`YES`).

In all three cases `LoadBOM` prints `0 Rows Affected`, `BOM Loaded.` and returns `$$$OK`, so a caller cannot tell
that nothing was loaded. Reproduce (SC namespace, contest data in `/data/`):

```
set sc = ##class(SC.Core.Util.DataLoader).LoadBOM("/data/")
write sc, " ", ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.BOM").%Next()
```

Workaround in Sleigh Board (`CrunchCo.Installer.LoadBOM`, F5.1): a temporary copy named `bom.csv` with the header
spaces removed and `NO`/`YES` as `0`/`1`, loaded with `LoadBOM`, then the row count is checked (39).

## Notes (behavior, probably by design, not bugs)

- `ProductInventoryCube.expirationStatus` and `SupplyShipmentCube` `*VsCommitted`/`*VsRequested` for undelivered
  shipments are computed against the **system clock** at build time (`CubeUtil.getDaysBefore`,
  `getHoursLateWithDefaultActual`). With a fixed-date dataset the results change depending on when the cube is built
  (e.g. Expired = 6 lots on 2026-12-07, 8 at the dataset date 2026-12-11).
- The Workbench "Load sample data" loader expects headers equal to `SC_Data` column names, while the contest
  dataset uses the `SC.Core.Util.DataLoader` headers; loading the contest set through the Workbench would silently
  ignore columns such as the orders' `Status` and `PlacedDate` and the shipments' `DeliveryDate`. (Workbench, not SCO.)
