# Own dataset

A small, hand-made dataset of deliveries and lots that covers the edge cases the contest data does not.
It uses the same CSV layout as the contest dataset and is loaded by `CrunchCo.Installer` with SCO's own
per-file loaders (`SC.Core.Util.DataLoader.LoadLocation`, `LoadSupplier`, `LoadProductInventory`,
`LoadPurchaseOrder`, `LoadPurchaseOrderLine`, `LoadSupplyShipment`, `LoadSupplyShipmentLine`), once.

**Everything is in its own warehouse, `LOC-TEST-001`.** Sleigh Board shows the warehouse set in
`CrunchCo.Config` (`WarehouseLocationId`, default `LOC-WARE-001`), so Sam never sees these test records.
To look at them, switch the setting:

```objectscript
do ##class(CrunchCo.Config).Set("WarehouseLocationId", "LOC-TEST-001")
```

All ids start with `LOC-TEST`, `SUP-T`, `PO-T`, `SS-T` or `TEST-LOT`. Products are the contest parts (`PART001`-`PART007`).
Reference date: 2026-12-11.

## SCO objects and fields filled

| File | SCO table (`SC_Data`) | Fields |
| --- | --- | --- |
| `locations.csv` | `Location` | `uid`, `name`, `type`, `status`, address, `coordinates` |
| `suppliers.csv` | `Supplier` | `uid`, `name`, `type`, `status`, `primaryLocationId` |
| `purchaseOrders.csv` | `PurchaseOrder` | `uid`, `supplierId`, `orderStatus`, `orderPlacedDate`, `shipToLocationId`, `orderValue`, `requestedShipDate`, `requestedDeliveryDate` |
| `purchaseOrderLines.csv` | `PurchaseOrderLine` | `uid`, `purchaseOrderId`, `lineNumber`, `productId`, `quantity`, `value` |
| `supplyShipments.csv` | `SupplyShipment` | `uid`, `supplierId`, `status`, `carrierId`, `originLocationId`, `destinationLocationId`, `actualShipDate`, `estimatedTimeOfArrival`, `actualTimeOfArrival` (CSV `DeliveryDate`), `requestedTimeOfArrival`, `committedTimeOfArrival` |
| `supplyShipmentLines.csv` | `SupplyShipmentLine` | `uid`, `supplyShipmentId`, `purchaseOrderId`, `purchaseOrderLineId`, `productId`, `quantityShipped` |
| `productInventory.csv` | `ProductInventory` | `uid` (the lot id), `siteLocationId`, `productId`, `quantity`, `expirationDate` |

## Scenarios

### Supplier deliveries (F1)

Promised date = `requestedTimeOfArrival`; dates are compared by day.

| Supplier | Scenario | Expected |
| --- | --- | --- |
| `SUP-T001` Test Always Late Treats | 4 deliveries, all late by 1, 2, 3 and 10 days (the last one arrives on the reference date) | 0% on time, average delay 4 days, max 10, P90 10 |
| `SUP-T002` Test Punctual Pantry | 3 deliveries: one on the promised day, two early | 100% on time, no delay |
| `SUP-T003` Test Single Delivery Co. | Only one delivery, 1 day late | 0% on time, average delay 1 |
| `SUP-T004` Test No Deliveries Inc. | One open PO, due after the reference date, nothing delivered | "No data", not 0%; not in the worst-suppliers list |
| `SUP-T005` Test Edge Case Supply | `SS-T005-1`: partial delivery (60 of 100 units), on time. `SS-T005-4`: 5 days late. `SS-T005-2`: shipped, not arrived, promised date passed. `PO-T005-6`: open PO, promised date passed, no shipment. `SS-T005-5`: in transit, promised after the reference date. `SS-T005-3`: arrives before its PO was placed (inconsistent) | 1 of 2 on time (50%), average delay 5; 2 deliveries at risk; `SS-T005-3` excluded and logged |

Worst suppliers in `LOC-TEST-001`: `SUP-T001`, `SUP-T003`, `SUP-T005`, `SUP-T002` (rate ascending, then average delay descending).

### Lots (F2, F4)

| Product | Lot | Quantity | Expires | Scenario |
| --- | --- | --- | --- | --- |
| `PART001` | `TEST-LOT-001-A` | 10 | 2026-11-30 | expired |
| `PART001` | `TEST-LOT-001-B` | 10 | 2026-12-20 | within 21 days: every `PART001` lot is excluded |
| `PART003` | `TEST-LOT-003-A` | 40 | 2026-12-01 | expired |
| `PART003` | `TEST-LOT-003-B` | 25 | 2026-12-21 | expires in 10 days |
| `PART003` | `TEST-LOT-003-D` | 60 | 2027-01-01 | expires in exactly 21 days (eligible, the next lot to pack) |
| `PART003` | `TEST-LOT-003-E` | 30 | 2027-01-15 | later lot |
| `PART004` | `TEST-LOT-004-Z` | 0 | 2027-01-10 | no stock: ignored |
| `PART004` | `TEST-LOT-004-A` | 80 | 2027-01-20 10:00 | same expiration day as B and C |
| `PART004` | `TEST-LOT-004-B` | 50 | 2027-01-20 15:00 | tie on day and on quantity with C: lowest lot id wins, so B is next |
| `PART004` | `TEST-LOT-004-C` | 50 | 2027-01-20 08:00 | |

### Warehouse coordinates (F3)

`LOC-TEST-001` has coordinates; `LOC-TEST-002` has none, to test the configured default.
