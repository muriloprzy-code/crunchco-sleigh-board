/// F5: Sam's Monday decisions (SDD section 9b, acceptance F5.1 to F5.8).
/// Contest expectations come from reference SQL written here, independently of CrunchCo.Monday.Service.
/// Planner rules are tested with small hand-made cases. Reference date 2026-12-11, warehouse LOC-WARE-001.
Class CrunchCo.Test.F5 Extends %UnitTest.TestCase
{

Parameter WAREHOUSE = "LOC-WARE-001";

Parameter API = "/crunchco/api/v1";

Property Saved As %String [ MultiDimensional ];

Property View As %DynamicObject;

Method OnBeforeOneTest(testname As %String) As %Status
{
	merge ..Saved = ^CrunchCo.Config
	do ##class(CrunchCo.Config).Reset()
	set ..View = ##class(CrunchCo.Monday.Service).Monday()
	quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
	kill ^CrunchCo.Config
	merge ^CrunchCo.Config = ..Saved
	quit $$$OK
}

// ---------- F5.1 BOM ----------

Method TestBOMLoadedFromContestFile()
{
	set file = ##class(CrunchCo.Installer).DefaultDataDir()_"BOM.csv"
	set stream = ##class(%Stream.FileCharacter).%New()
	do $$$AssertStatusOK(stream.LinkToFile(file))
	set rows = 0, header = 1
	while 'stream.AtEnd {
		set line = $zstrip(stream.ReadLine(), ">", $char(13))
		continue:line=""
		if header { set header = 0 continue }
		set rows = rows + 1, fileQty($piece(line, ",", 2), $piece(line, ",", 3)) = $piece(line, ",", 5)
	}
	do $$$AssertEquals(rows, 39, "BOM.csv has 39 rows")
	do $$$AssertEquals(..Scalar("SELECT COUNT(*) FROM SC_Data.BOM"), rows, "SC_Data.BOM holds every row of BOM.csv")
	set (product, item) = "", same = 1
	for {
		set product = $order(fileQty(product))
		quit:product=""
		for {
			set item = $order(fileQty(product, item), 1, qty)
			quit:item=""
			set:..Scalar("SELECT quantity FROM SC_Data.BOM WHERE productId = ? AND itemId = ?", product, item)'=qty same = 0
		}
	}
	do $$$AssertTrue(same, "Every basket recipe matches the file")
	do $$$AssertEquals(..Scalar("SELECT COUNT(*) FROM SC_Data.BOM WHERE isAlternate = 1"), 0, "No alternates (NO in the file)")
}

Method TestBOMLoadIsIdempotent()
{
	do $$$AssertStatusOK(##class(CrunchCo.Installer).EnsureBOM())
	do $$$AssertEquals(..Scalar("SELECT COUNT(*) FROM SC_Data.BOM"), 39, "Still 39 rows after a second run")
}

// ---------- F5.2 will the baskets ship? ----------

Method TestNeedMatchesReferenceSQL()
{
	do ..ByKey(..View.parts, "itemId", .parts)
	set rs = ##class(%SQL.Statement).%ExecDirect(, ..HorizonSQL("b.itemId, SUM(b.quantity * l.quantity)", "JOIN SC_Data.BOM b ON b.productId = l.productId")_" GROUP BY b.itemId", "2026-12-19")
	set n = 0
	while rs.%Next() {
		set n = n + 1, item = rs.%GetData(1)
		do $$$AssertEquals($select($data(parts(item)): parts(item).need, 1: ""), rs.%GetData(2), item_" need")
	}
	do $$$AssertEquals(n, 16, "Every part of the warehouse is needed this week")
	do $$$AssertEquals(..View.parts.%Size(), n, "One row per needed part")
}

Method TestOnHandAndIncomingMatchReferenceSQL()
{
	do ..ByKey(..View.parts, "itemId", .parts)
	set item = ""
	for {
		set item = $order(parts(item), 1, part)
		quit:item=""
		set onHand = +..Scalar("SELECT SUM(quantity) FROM SC_Data.ProductInventory WHERE siteLocationId = ? AND productId = ? AND quantity > 0 AND expirationDate >= ?", ..#WAREHOUSE, item, "2027-01-01")
		do $$$AssertEquals(part.onHand, onHand, item_" eligible on hand (expires on or after 2027-01-01)")
		set incoming = +..Scalar("SELECT SUM(l.quantityShipped) FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid WHERE s.destinationLocationId = ? AND l.productId = ? AND s.status = 'Shipped' AND s.actualTimeOfArrival IS NULL AND l.quantityShipped > 0 AND s.estimatedTimeOfArrival < ?", ..#WAREHOUSE, item, "2026-12-19")
		do $$$AssertEquals(part.incoming, incoming, item_" in transit with ETA up to 2026-12-18")
		set shortage = part.need - onHand - incoming
		do $$$AssertEquals(part.shortage, $select(shortage < 0: 0, 1: shortage), item_" shortage = max(0, need - on hand - incoming)")
	}
	do $$$AssertEquals(parts("PART001").onHand, 70, "Candy canes: only 70 eligible units on hand")
}

Method TestOrdersAddUp()
{
	set b = ..View.baskets
	set orders = ..Scalar(..HorizonSQL("COUNT(DISTINCT o.uid)"), "2026-12-19")
	set baskets = ..Scalar(..HorizonSQL("SUM(l.quantity)"), "2026-12-19")
	do $$$AssertEquals(b.orders, orders, "Orders in the horizon (reference SQL: "_orders_")")
	do $$$AssertEquals(b.orders, 181, "181 open orders committed up to 2026-12-18, overdue included")
	do $$$AssertEquals(b.ordersReady + b.ordersWaiting + b.ordersAtRisk, b.orders, "Ready + waiting + at risk = orders")
	do $$$AssertEquals(b.baskets, baskets, "Baskets to ship (reference SQL: "_baskets_")")
	do $$$AssertEquals(b.basketsReady + b.basketsWaiting + b.basketsAtRisk, b.baskets, "Baskets add up")
	set expected = $select(b.ordersAtRisk > 0: "CRITICAL", b.ordersWaiting > 0: "WARNING", 1: "OK")
	do $$$AssertEquals(b.status, expected, "Status follows the worst order")
	do $$$AssertEquals(b.health, ##class(CrunchCo.Dashboard.Status).Health(expected), "Health matches the status")
}

Method TestHorizonIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("ShortageHorizonDays", 3))
	set view = ##class(CrunchCo.Monday.Service).Monday()
	do $$$AssertEquals(view.horizonEnd, "2026-12-14", "Horizon end = reference + 3")
	do $$$AssertEquals(view.baskets.orders, ..Scalar(..HorizonSQL("COUNT(DISTINCT o.uid)"), "2026-12-15"), "Orders committed up to 2026-12-14")
}

Method TestAsOf()
{
	set view = ##class(CrunchCo.Monday.Service).Monday("2026-12-14")
	do $$$AssertEquals(view.asOf, "2026-12-14", "asOf echoed")
	do $$$AssertEquals(view.horizonEnd, "2026-12-21", "Horizon follows asOf")
	set view = ##class(CrunchCo.Monday.Service).Monday("2026-02-30")
	do $$$AssertEquals(view.error.code, "INVALID_AS_OF", "Invalid date rejected")
}

/// Stock on hand covers a line: READY, and the stock is used.
Method TestAllocateReadyFromStock()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ref + 60, 5, "LOT", "L1", "", 0)
	set lines(1) = $lb("SO1", 1, "P", 2, ref + 1)
	set bom("P", "A") = 1
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals($list(r("line", 1), 1), "READY", "Built from stock")
	do $$$AssertEquals(r("order", "SO1"), "READY", "Order ready")
	do $$$AssertEquals($list(supply("A", 1), 3), 3, "2 units used, 3 left")
	do $$$AssertEquals(r("left", "A"), 3, "3 usable units left")
}

/// A line that needs stock in transit is WAITING when it arrives by the ship day, AT_RISK when it arrives later.
Method TestAllocateWaitingOrAtRiskByArrival()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ref + 60, 1, "LOT", "L1", "", 0)
	set supply("A", 2) = $lb(ref + 2, ##class(CrunchCo.Monday.Planner).#FRESH, 5, "SHIPMENT", "SH1", "SUP1", 0)
	set bom("P", "A") = 1
	set lines(1) = $lb("SO1", 1, "P", 2, ref + 1)
	set lines(2) = $lb("SO2", 1, "P", 2, ref + 3)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals($list(r("line", 1), 1), "AT_RISK", "Ships on ref+1, the truck comes on ref+2")
	do $$$AssertEquals($list(r("line", 1), 2), "A", "A blocks it")
	do $$$AssertEquals($list(r("line", 2), 1), "WAITING", "Ships on ref+3: stock on hand plus the truck")
	do $$$AssertEquals(r("blocked", "A"), 2, "2 baskets blocked by A")
	do $$$AssertEquals(r("short", "A"), 2, "The blocked line needs 2 A")
}

/// A basket is built whole or not at all; the first short part (by item id) blocks it; nothing is reserved.
Method TestAllocateAllOrNothing()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ref + 60, 3, "LOT", "LA", "", 0)
	set supply("C", 1) = $lb(ref, ref + 60, 1, "LOT", "LC", "", 0)
	set bom("P", "A") = 1, bom("P", "B") = 1, bom("P", "C") = 2
	set bom("Q", "A") = 3
	set lines(1) = $lb("SO1", 1, "P", 1, ref)
	set lines(2) = $lb("SO1", 2, "Q", 1, ref)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals($list(r("line", 1), 1), "AT_RISK", "P misses B and C")
	do $$$AssertEquals($list(r("line", 1), 2), "B", "B (first by id) blocks it")
	do $$$AssertEquals($list(r("line", 2), 1), "READY", "Q still gets all 3 A: P reserved nothing")
	do $$$AssertEquals(r("order", "SO1"), "AT_RISK", "The order takes its worst line")
	do $$$AssertEquals(r("short", "C"), 2, "C short too")
	do $$$AssertEquals($list(supply("C", 1), 3), 1, "C untouched")
}

/// Lines go by committed day (overdue first), then order id; the first one gets the stock.
Method TestAllocateOrderByCommittedDay()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ref + 60, 1, "LOT", "L1", "", 0)
	set bom("P", "A") = 1
	set lines(1) = $lb("SO-B", 1, "P", 1, ref + 2)
	set lines(2) = $lb("SO-C", 1, "P", 1, ref - 3)
	set lines(3) = $lb("SO-A", 1, "P", 1, ref + 2)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals(r("order", "SO-C"), "READY", "Overdue order goes first")
	do $$$AssertEquals(r("order", "SO-A"), "AT_RISK", "Then the rest by committed day and order id")
	do $$$AssertEquals(r("order", "SO-B"), "AT_RISK", "Nothing left")
}

/// A lot serves a line only with window days left on the ship day; supply is used first expired, first out.
Method TestAllocateExpiryOnShipDayAndFEFO()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ref + 40, 5, "LOT", "LATE", "", 0)
	set supply("A", 2) = $lb(ref, ref + 25, 5, "LOT", "SOON", "", 0)
	set bom("P", "A") = 1
	set lines(1) = $lb("SO1", 1, "P", 2, ref + 4)
	set lines(2) = $lb("SO2", 1, "P", 7, ref + 5)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals($list(r("line", 1), 1), "READY", "Ships on ref+4: the ref+25 lot still has 21 days")
	do $$$AssertEquals($list(supply("A", 2), 3), 3, "FEFO: the lot expiring first was used")
	do $$$AssertEquals($list(r("line", 2), 1), "AT_RISK", "Ships on ref+5: only the ref+40 lot (5 units) counts, 7 needed")
	do $$$AssertEquals(r("left", "A"), 8, "Both lots still usable on ref")
}

/// A line that uses a late shipment (ETA before ref) is recorded against the part, for the call list.
Method TestAllocateRecordsLateShipments()
{
	set ref = 1000
	set supply("A", 1) = $lb(ref, ##class(CrunchCo.Monday.Planner).#FRESH, 4, "SHIPMENT", "SH1", "SUP1", 1)
	set bom("P", "A") = 2
	set lines(1) = $lb("SO1", 1, "P", 1, ref)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, 21, .r)
	do $$$AssertEquals($list(r("line", 1), 1), "WAITING", "Needs the late truck")
	do $$$AssertEquals($get(r("lateLines", "A", 1)), 1, "Line 1 (1 basket) waits on late A")
}

// ---------- F5.3 call list ----------

Method TestCallListMatchesReferenceSQL()
{
	do ..ByKey(..View.calls, "supplierId", .calls)
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT s.supplierId, COUNT(DISTINCT s.uid), SUM(l.quantityShipped), MIN(s.estimatedTimeOfArrival) FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid WHERE s.destinationLocationId = ? AND s.status = 'Shipped' AND s.actualTimeOfArrival IS NULL AND l.quantityShipped > 0 AND s.estimatedTimeOfArrival < ? GROUP BY s.supplierId", ..#WAREHOUSE, "2026-12-11")
	set n = 0
	while rs.%Next() {
		set n = n + 1, id = rs.%GetData(1)
		do $$$AssertTrue($data(calls(id)), id_" is on the call list")
		continue:'$data(calls(id))
		do $$$AssertEquals(calls(id).lateShipments, rs.%GetData(2), id_" shipments past ETA")
		do $$$AssertEquals(calls(id).lateShipmentUnits, rs.%GetData(3), id_" units past ETA")
		do $$$AssertEquals(calls(id).daysLate, $zdateh("2026-12-11", 3) - $zdateh($piece(rs.%GetData(4), " "), 3), id_" days late")
		do $$$AssertEquals(calls(id).name, ..Scalar("SELECT name FROM SC_Data.Supplier WHERE uid = ?", id), id_" name")
	}
	set overdue = ..Scalar("SELECT COUNT(*) FROM SC_Data.PurchaseOrder p JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = p.uid WHERE p.shipToLocationId = ? AND p.orderStatus IN ('Open', 'PartialShip') AND p.requestedDeliveryDate < ? AND l.quantity > (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid)", ..#WAREHOUSE, "2026-12-11")
	set lines = 0, iter = ..View.calls.%GetIterator()
	while iter.%GetNext(, .call) { set lines = lines + call.overdueLines }
	do $$$AssertEquals(lines, overdue, "Overdue purchase order lines (reference SQL: "_overdue_")")
	do $$$AssertEquals(..View.calls.%Size(), n + ..Scalar("SELECT COUNT(DISTINCT p.supplierId) FROM SC_Data.PurchaseOrder p JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = p.uid WHERE p.shipToLocationId = ? AND p.orderStatus IN ('Open', 'PartialShip') AND p.requestedDeliveryDate < ? AND l.quantity > (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid) AND p.supplierId NOT IN (SELECT s.supplierId FROM SC_Data.SupplyShipment s WHERE s.destinationLocationId = ? AND s.status = 'Shipped' AND s.actualTimeOfArrival IS NULL AND s.estimatedTimeOfArrival < ?)", ..#WAREHOUSE, "2026-12-11", ..#WAREHOUSE, "2026-12-11"), "One row per supplier to call")
	do $$$AssertEquals(n, 6, "All six contest suppliers have trucks past their ETA")
}

Method TestCallListOrder()
{
	set previous = "", ok = 1, iter = ..View.calls.%GetIterator()
	while iter.%GetNext(, .call) {
		set key = $lb(call.basketsWaiting, call.lateShipmentUnits + call.overdueLineUnits)
		if previous '= "" {
			set:$list(key, 1)>$list(previous, 1) ok = 0
			set:($list(key, 1) = $list(previous, 1))&&($list(key, 2) > $list(previous, 2)) ok = 0
		}
		set previous = key
	}
	do $$$AssertTrue(ok, "Most baskets waiting first, then most late units")
	set waiting = ..View.baskets.basketsWaiting, first = ..View.calls.%Get(0)
	do:waiting>0 $$$AssertTrue(first.basketsWaiting > 0, "The first supplier holds baskets: "_first.name_", "_first.basketsWaiting)
	do:waiting>0 $$$AssertTrue(first.basketsWaiting <= waiting, "Cannot hold more baskets than wait in total")
}

// ---------- F5.4 reorder ----------

Method TestReorderMatchesReferenceSQL()
{
	do ..ByKey(..View.reorder, "itemId", .rows)
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT t.productId, t.quantityLowerThreshold, t.quantityUpperThreshold FROM SC_Data.InventoryThreshold t WHERE t.siteLocationId = ? AND t.productId IN (SELECT productId FROM SC_Data.ProductInventory WHERE siteLocationId = ?)", ..#WAREHOUSE, ..#WAREHOUSE)
	set n = 0, below = 0
	while rs.%Next() {
		set n = n + 1, item = rs.%GetData(1), low = rs.%GetData(2), high = rs.%GetData(3)
		set onHand = +..Scalar("SELECT SUM(quantity) FROM SC_Data.ProductInventory WHERE siteLocationId = ? AND productId = ? AND quantity > 0 AND expirationDate >= ?", ..#WAREHOUSE, item, "2027-01-01")
		if onHand >= low {
			do $$$AssertTrue('$data(rows(item)), item_" is above the minimum and not listed")
			continue
		}
		set below = below + 1
		do $$$AssertTrue($data(rows(item)), item_" is below the minimum ("_onHand_" < "_low_") and listed")
		continue:'$data(rows(item))
		set transit = +..Scalar("SELECT SUM(l.quantityShipped) FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid WHERE s.destinationLocationId = ? AND l.productId = ? AND s.status = 'Shipped' AND s.actualTimeOfArrival IS NULL AND l.quantityShipped > 0", ..#WAREHOUSE, item)
		set onOrder = +..Scalar("SELECT SUM(l.quantity - (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid)) FROM SC_Data.PurchaseOrder p JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = p.uid WHERE p.shipToLocationId = ? AND l.productId = ? AND p.orderStatus IN ('Open', 'PartialShip') AND l.quantity > (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid)", ..#WAREHOUSE, item)
		set row = rows(item), position = onHand + transit + onOrder
		do $$$AssertEquals(row.onHand, onHand, item_" on hand")
		do $$$AssertEquals(row.inTransit, transit, item_" in transit")
		do $$$AssertEquals(row.onOrder, onOrder, item_" on order")
		do $$$AssertEquals(row.position, position, item_" position")
		do $$$AssertEquals(row.status, $select(position < low: "REORDER", 1: "COVERED"), item_" status")
		do $$$AssertEquals(row.suggested, $select(position < low: high - position, 1: 0), item_" suggested quantity")
	}
	do $$$AssertEquals(n, 16, "16 parts have SCO limits in the warehouse")
	do $$$AssertEquals(..View.reorder.%Size(), below, "One row per part below its minimum")
}

// ---------- F5.5 use it or lose it ----------

Method TestUseOrLoseLeftover()
{
	set ref = 1000
	set lots(1) = $lb("L1", ref + 23, 100)
	for d = ref:1:ref + 10 { set daily(d) = 30 }
	do ##class(CrunchCo.Monday.Planner).UseOrLose(.lots, .daily, ref, 21, ref + 30, .lost)
	do $$$AssertEquals($list($get(lost("L1"), $lb()), 1), 10, "3 days x 30 used, 10 left after the last shipping day")
	do $$$AssertEquals($list($get(lost("L1"), $lb()), 2), ref + 2, "Last shipping day = expiry - 21")
}

Method TestUseOrLoseFEFOAcrossLots()
{
	set ref = 1000
	set lots(1) = $lb("LATER", ref + 31, 50)
	set lots(2) = $lb("FIRST", ref + 22, 20)
	for d = ref:1:ref + 20 { set daily(d) = 10 }
	do ##class(CrunchCo.Monday.Planner).UseOrLose(.lots, .daily, ref, 21, ref + 30, .lost)
	do $$$AssertTrue('$data(lost("FIRST")), "Earliest lot used up in 2 days")
	do $$$AssertTrue('$data(lost("LATER")), "Later lot used up before its last shipping day")
}

Method TestUseOrLoseNoForecastAndIneligible()
{
	set ref = 1000
	set lots(1) = $lb("NODEMAND", ref + 25, 40)
	set lots(2) = $lb("BEYONDPLAN", ref + 200, 40)
	set lots(3) = $lb("TOOLATE", ref + 10, 40)
	do ##class(CrunchCo.Monday.Planner).UseOrLose(.lots, .daily, ref, 21, ref + 30, .lost)
	do $$$AssertEquals($list($get(lost("NODEMAND"), $lb()), 1), 40, "No demand: the whole lot is at risk")
	do $$$AssertTrue('$data(lost("BEYONDPLAN")), "Last shipping day after the plan ends: not judged")
	do $$$AssertTrue('$data(lost("TOOLATE")), "Already not eligible on ref (F2): left out")
}

Method TestUseOrLoseRowsAreConsistent()
{
	set previous = "", ok = 1, iter = ..View.useOrLose.%GetIterator(), n = 0
	while iter.%GetNext(, .row) {
		set n = n + 1
		set qty = ..Scalar("SELECT quantity FROM SC_Data.ProductInventory WHERE uid = ? AND siteLocationId = ? AND productId = ?", row.lotId, ..#WAREHOUSE, row.itemId)
		do $$$AssertTrue((row.units >= 1) && (row.units <= qty), row.lotId_": "_row.units_" at risk of "_qty)
		set expiry = $zdateh($piece(..Scalar("SELECT expirationDate FROM SC_Data.ProductInventory WHERE uid = ?", row.lotId), " "), 3)
		do $$$AssertEquals(row.useBy, $zdate(expiry - 21, 3), row.lotId_" use by = expiry - 21 days")
		do $$$AssertTrue(row.useBy ]] "2026-12-10", row.lotId_" use by is not before the reference date")
		set:(previous '= "")&&(previous ]] row.useBy) ok = 0
		set previous = row.useBy
	}
	do $$$AssertTrue(n > 0, "The dataset has lots the forecast will not use ("_n_")")
	do $$$AssertTrue(ok, "Sorted by use-by date")
}

// ---------- F5.6 Monday to-do ----------

Method TestActionsOrderAndNumbers()
{
	set actions = ..View.actions, order = $lb("HUMIDITY", "SHORTAGE", "CALL", "USE_OR_LOSE", "REORDER")
	do $$$AssertTrue((actions.%Size() >= 1) && (actions.%Size() <= 7), "1 to 7 actions: "_actions.%Size())
	set last = 0, ok = 1, numbers = 1, iter = actions.%GetIterator()
	while iter.%GetNext(.i, .action) {
		do $$$AssertEquals(action.rank, i + 1, "Rank "_(i + 1))
		set pos = $listfind(order, action.type)
		set:pos<last ok = 0
		set last = pos
		set:(action.title_action.detail)'?.E1N.E numbers = 0
		set count(action.type) = $get(count(action.type)) + 1
	}
	do $$$AssertTrue(ok, "Humidity, shortages, calls, use or lose, reorder")
	do $$$AssertTrue(numbers, "Every action says why with numbers")
	set caps = ##class(CrunchCo.Monday.Service).#TYPECAPS
	for i = 1:1:$length(caps, ",") {
		set type = $piece($piece(caps, ",", i), ":"), cap = $piece($piece(caps, ",", i), ":", 2)
		do $$$AssertTrue($get(count(type)) <= cap, type_" at most "_cap)
	}
	set humidity = ##class(CrunchCo.Humidity.Monitor).State()
	do $$$AssertEquals(actions.%Get(0).type = "HUMIDITY", humidity.status = "CRITICAL", "Humidity first exactly when it is CRITICAL ("_humidity.status_")")
	do:$data(count("CALL")) $$$AssertEquals(actions.%Get($get(count("HUMIDITY")) + $get(count("SHORTAGE"))).supplierId, ..View.calls.%Get(0).supplierId, "First call = top of the call list")
	do:$data(count("USE_OR_LOSE")) $$$AssertTrue(actions.%Get(actions.%Size() - $get(count("REORDER")) - count("USE_OR_LOSE")).title [ ..View.useOrLose.%Get(0).name, "First use-or-lose action = top of the list")
}

Method TestActionLimitIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("MondayActionLimit", 2))
	set view = ##class(CrunchCo.Monday.Service).Monday()
	do $$$AssertEquals(view.actions.%Size(), 2, "Two actions when the limit is 2")
	do $$$AssertEquals(view.actions.%Get(0).title, ..View.actions.%Get(0).title, "Same first action")
}

Method TestAllClearWhenNothingIsDue()
{
	// Humidity below an alert level of 100% and an empty view: one ALL_CLEAR action.
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 100))
	set view = {"horizonEnd": "2026-12-18", "baskets": {"baskets": 12}, "parts": [], "calls": [], "useOrLose": [], "reorder": []}
	set actions = ##class(CrunchCo.Monday.Service).Actions(view)
	do $$$AssertEquals(actions.%Size(), 1, "One action")
	do $$$AssertEquals(actions.%Get(0).type, "ALL_CLEAR", "All clear")
	do $$$AssertTrue(actions.%Get(0).detail [ "12 baskets", "Says how many baskets are fine")
}

Method TestShortageActionText()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 100))
	set part = {"itemId": "PART001", "name": "Candy Canes (12 ct)", "need": 174, "onHand": 70, "incoming": 30, "shortage": 74, "basketsBlocked": 50, "ordersBlocked": 40, "unitsShort": 74}
	set view = {"horizonEnd": "2026-12-18", "baskets": {"baskets": 12}, "parts": [ (part) ], "calls": [], "useOrLose": [], "reorder": []}
	set action = ##class(CrunchCo.Monday.Service).Actions(view).%Get(0)
	do $$$AssertEquals(action.type, "SHORTAGE", "Shortage action")
	do $$$AssertEquals(action.title, "Find 74 more Candy Canes (12 ct) (PART001)", "Title with units")
	do $$$AssertEquals(action.detail, "50 baskets in 40 orders due by 2026-12-18 cannot be built: 174 needed, 70 on hand, 30 arriving", "Detail with numbers")
}

// ---------- F5.7 API ----------

Method TestRestMonday()
{
	set sc = ##class(CrunchCo.Test.HttpClient).Open(.client)
	do $$$AssertStatusOK(sc)
	quit:$$$ISERR(sc)
	set json = client.GetJSON(..#API_"/monday", .status)
	do $$$AssertEquals(status, 200, "GET /monday")
	do $$$AssertEquals($select($isobject(json): json.asOf, 1: ""), "2026-12-11", "asOf")
	do:$isobject(json) $$$AssertEquals(json.actions.%Size(), ..View.actions.%Size(), "Same actions as the service")
	do:$isobject(json) $$$AssertEquals(json.baskets.orders, ..View.baskets.orders, "Same basket summary")
	set json = client.GetJSON(..#API_"/monday?asOf=2026-12-32", .status)
	do $$$AssertEquals(status, 400, "Bad asOf")
	do $$$AssertEquals($select($isobject(json): json.error.code, 1: ""), "INVALID_AS_OF", "Error code")
	set response = client.Get(..#API_"/monday", 0)
	do $$$AssertEquals($select($isobject(response): response.StatusCode, 1: ""), 401, "Login required")
	set spec = client.GetJSON(..#API_"/openapi.json", .status)
	do $$$AssertTrue($isobject(spec) && $isobject(spec.paths.%Get("/monday")), "/monday is documented in /docs")
	do:$isobject(spec) $$$AssertTrue($isobject(spec.components.schemas.Monday), "Monday schema documented")
	do client.Close()
}

// ---------- F5.8 KPIs of the Sleigh Board ----------

Method TestToDoKPI()
{
	do ..LoadKPI("MondayToDo", .series, .data)
	do $$$AssertEquals(series, ..View.actions.%Size(), "One row per action")
	for i = 1:1:series {
		set action = ..View.actions.%Get(i - 1)
		do $$$AssertEquals(data(i, "Action"), action.title, "Row "_i_" title")
		do $$$AssertEquals(data(i, "Why"), action.detail, "Row "_i_" reason")
	}
}

Method TestBasketsKPI()
{
	do ..LoadKPI("BasketsShip", .series, .data)
	set b = ..View.baskets
	do $$$AssertEquals(series, 1, "One row")
	do $$$AssertEquals(data(1, "Status"), b.status, "Status")
	do $$$AssertEquals(data(1, "Health"), b.health, "Health")
	do $$$AssertEquals(data(1, "Orders"), b.orders, "Orders")
	do $$$AssertEquals(data(1, "Ready"), b.ordersReady, "Ready")
	do $$$AssertEquals(data(1, "Waiting"), b.ordersWaiting, "Waiting")
	do $$$AssertEquals(data(1, "AtRisk"), b.ordersAtRisk, "At risk")
}

Method TestCallListKPI()
{
	do ..LoadKPI("CallList", .series, .data)
	set n = ..View.calls.%Size()
	do $$$AssertEquals(series, $select(n > 5: 5, 1: n), "Top five suppliers")
	for i = 1:1:series {
		set call = ..View.calls.%Get(i - 1)
		do $$$AssertEquals(data(i, "LateShipments"), call.lateShipments, "Row "_i_" late shipments")
		do $$$AssertEquals(data(i, "BasketsWaiting"), call.basketsWaiting, "Row "_i_" baskets waiting")
	}
}

Method TestUseOrLoseKPI()
{
	do ..LoadKPI("UseOrLose", .series, .data)
	set n = ..View.useOrLose.%Size()
	do $$$AssertEquals(series, $select(n > 5: 5, 1: n), "Top five lots")
	for i = 1:1:series {
		set row = ..View.useOrLose.%Get(i - 1)
		do $$$AssertEquals(data(i, "Units"), row.units, "Row "_i_" units")
		do $$$AssertEquals(data(i, "UseBy"), row.useBy, "Row "_i_" use by")
	}
}

// ---------- helpers ----------

/// Reference SQL over the horizon's unshipped basket lines: open orders committed before the given day.
ClassMethod HorizonSQL(select As %String, join As %String = "") As %String
{
	quit "SELECT "_select_" FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid "_join_
		" WHERE o.orderStatus IN ('Open', 'PartialShip') AND o.committedShipDate < ?"_
		" AND l.quantity > (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SalesShipmentLine s WHERE s.salesOrderLineId = l.uid AND s.quantityShipped > 0)"
}

ClassMethod Scalar(sql As %String, args...) As %String
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, args...)
	quit:rs.%SQLCODE<0 "SQLERROR "_rs.%Message
	quit:'rs.%Next() ""
	quit rs.%GetData(1)
}

/// array of objects -> result(key value) = object
ClassMethod ByKey(array As %DynamicArray, key As %String, Output result)
{
	kill result
	set iter = array.%GetIterator()
	while iter.%GetNext(, .row) { set result(row.%Get(key)) = row }
}

Method LoadKPI(name As %String, Output series, Output data)
{
	kill series, data
	set class = ##class(%DeepSee.Utils).%GetKPIClass(name)
	do $$$AssertTrue(class '= "", "KPI "_name_" exists")
	quit:class=""
	set kpi = $classmethod(class, "%New")
	do $$$AssertStatusOK(kpi.%OnLoadKPI(), name_" loads")
	set series = kpi.%seriesCount
	merge data = kpi.%data
}

}
