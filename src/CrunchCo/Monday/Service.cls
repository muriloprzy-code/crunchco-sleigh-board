/// F5 (SDD section 9b): Sam's Monday decisions for the configured warehouse at the reference date.
/// Reads SCO with embedded SQL (read only), applies the rules in CrunchCo.Monday.Planner and returns one object:
/// the to-do list (F5.6), will the baskets ship (F5.2), the call list (F5.3), reorder (F5.4) and use it or lose
/// it (F5.5). Used by the API (GET /monday, F5.7), the Sleigh Board page and its IRIS BI KPIs (F5.8).
/// <example>
/// write ##class(CrunchCo.Monday.Service).Monday().%ToJSON()
/// </example>
Class CrunchCo.Monday.Service
{

/// Everything for the Monday view, or {error: {code, message}} (INVALID_AS_OF, INTERNAL_ERROR).
/// asOf: YYYY-MM-DD, default the configured reference date.
ClassMethod Monday(asOf As %String = "") As %DynamicObject
{
	set:asOf="" asOf = ##class(CrunchCo.Config).Get("ReferenceDate")
	set ref = ##class(CrunchCo.Config).ParseDate(asOf)
	quit:ref="" ##class(CrunchCo.Batch.Service).Error("INVALID_AS_OF", "asOf must be a valid date in YYYY-MM-DD format, got '"_asOf_"'")
	try {
		set result = ..Build(ref)
	} catch ex {
		set result = ##class(CrunchCo.Batch.Service).Error("INTERNAL_ERROR", "Monday view failed: "_ex.DisplayString())
	}
	quit result
}

/// Most actions of each kind in the to-do (F5.6).
Parameter TYPECAPS = "SHORTAGE:2,CALL:2,USE_OR_LOSE:2,REORDER:1";

ClassMethod Build(ref As %Integer) As %DynamicObject [ Private ]
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set window = ##class(CrunchCo.Config).Get("ExpiryWindowDays")
	set horizonDays = ##class(CrunchCo.Config).Get("ShortageHorizonDays")
	set horizonEnd = ref + horizonDays

	do ..ReadStock(warehouse, ref, window, .supply, .onHand, .lots)
	do ..ReadInTransit(warehouse, ref, horizonEnd, .supply, .incoming, .inTransit, .lateShipments)
	do ..ReadLines(ref, horizonEnd, .lines, .need, .bom)
	do ##class(CrunchCo.Monday.Planner).Allocate(.supply, .lines, .bom, ref, window, .alloc, horizonEnd)

	set view = {"asOf": ($zdate(ref, 3)), "horizonEnd": ($zdate(horizonEnd, 3)), "warehouse": (warehouse)}
	do view.%Set("horizonDays", horizonDays, "number")
	set view.baskets = ..Baskets(.lines, .alloc)
	set view.parts = ..Parts(.need, .onHand, .incoming, .alloc)
	set view.calls = ..Calls(warehouse, ref, .lateShipments, .lines, .alloc)
	set view.useOrLose = ..UseOrLose(warehouse, ref, window, .lots, .bom)
	set view.reorder = ..Reorder(warehouse, .onHand, .inTransit)
	set view.actions = ..Actions(view)
	quit view
}

// ---------- reading SCO ----------

/// Lots on hand that are eligible on ref (F2 rule). supply(item, n) as in Planner.Allocate; onHand(item) = units;
/// lots(item, n) = $lb(lotId, expiryDay, quantity).
ClassMethod ReadStock(warehouse As %String, ref As %Integer, window As %Integer, ByRef supply, Output onHand, Output lots) [ Private ]
{
	kill onHand, lots
	&sql(DECLARE stock CURSOR FOR
		SELECT uid, productId, quantity, expirationDate INTO :uid, :item, :qty, :expiration
		FROM SC_Data.ProductInventory
		WHERE %EXACT(siteLocationId) = :warehouse AND quantity > 0)
	&sql(OPEN stock)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH stock)
		quit:SQLCODE
		set day = ..Day(expiration)
		continue:(day = "")||(day < (ref + window))
		set supply(item, $increment(supply(item))) = $lb(ref, day, +qty, "LOT", uid, "", 0)
		set lots(item, $increment(lots(item))) = $lb(uid, day, +qty)
		set onHand(item) = $get(onHand(item)) + qty
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE stock)
	$$$ThrowSQLIfError(code, msg)
	// supply(item) held the counter; entries are supply(item, n)
	set item = ""
	for {
		set item = $order(supply(item))
		quit:item=""
		zkill supply(item)
	}
}

/// Supply shipments to the warehouse still on the road (status Shipped, no arrival time).
/// incoming(item): units with ETA up to horizonEnd; inTransit(item): all units on the road;
/// lateShipments(supplierId, shipmentId) = $lb(etaDay, units, items): shipments whose ETA is before ref.
ClassMethod ReadInTransit(warehouse As %String, ref As %Integer, horizonEnd As %Integer, ByRef supply, Output incoming, Output inTransit, Output lateShipments) [ Private ]
{
	kill incoming, inTransit, lateShipments
	&sql(DECLARE road CURSOR FOR
		SELECT s.uid, s.supplierId, s.estimatedTimeOfArrival, l.productId, l.quantityShipped
		INTO :shipment, :supplier, :eta, :item, :qty
		FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid
		WHERE %EXACT(s.destinationLocationId) = :warehouse AND s.status = 'Shipped' AND s.actualTimeOfArrival IS NULL
		AND l.quantityShipped > 0)
	&sql(OPEN road)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH road)
		quit:SQLCODE
		set day = ..Day(eta)
		set late = (day '= "") && (day < ref)
		set available = $select(day = "": ##class(CrunchCo.Monday.Planner).#FRESH, late: ref, 1: day)
		set n = $order(supply(item, ""), -1) + 1
		set supply(item, n) = $lb(available, ##class(CrunchCo.Monday.Planner).#FRESH, +qty, "SHIPMENT", shipment, supplier, late)
		set inTransit(item) = $get(inTransit(item)) + qty
		set:available<=horizonEnd incoming(item) = $get(incoming(item)) + qty
		if late {
			set old = $get(lateShipments(supplier, shipment), $lb(day, 0, ""))
			set items = $list(old, 3)
			set:'$listfind(items, item) items = items_$lb(item)
			set lateShipments(supplier, shipment) = $lb(day, $list(old, 2) + qty, items)
		}
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE road)
	$$$ThrowSQLIfError(code, msg)
}

/// Basket lines still to ship from open sales orders (Open, PartialShip) committed up to horizonEnd, overdue
/// ones included (decision Q20). lines(n) as in Planner.Allocate; need(item) = units of each part they need;
/// bom(product, item) = quantity (non-alternate BOM rows).
ClassMethod ReadLines(ref As %Integer, horizonEnd As %Integer, Output lines, Output need, Output bom) [ Private ]
{
	kill lines, need, bom
	&sql(DECLARE recipe CURSOR FOR
		SELECT productId, itemId, quantity INTO :product, :item, :qty
		FROM SC_Data.BOM WHERE isAlternate IS NULL OR isAlternate = 0)
	&sql(OPEN recipe)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH recipe)
		quit:SQLCODE
		set bom(product, item) = $get(bom(product, item)) + qty
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE recipe)
	$$$ThrowSQLIfError(code, msg)

	set before = $zdate(horizonEnd + 1, 3)
	&sql(DECLARE due CURSOR FOR
		SELECT o.uid, o.committedShipDate, l.lineNumber, l.productId,
			l.quantity - (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SalesShipmentLine s WHERE s.salesOrderLineId = l.uid AND s.quantityShipped > 0)
		INTO :order, :committed, :lineNumber, :product, :units
		FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid
		WHERE o.orderStatus IN ('Open', 'PartialShip') AND o.committedShipDate < :before)
	&sql(OPEN due)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH due)
		quit:SQLCODE
		continue:units<=0
		set day = ..Day(committed)
		continue:day=""
		set lines($increment(lines)) = $lb(order, +lineNumber, product, +units, day)
		set item = ""
		for {
			set item = $order(bom(product, item), 1, qty)
			quit:item=""
			set need(item) = $get(need(item)) + (units * qty)
		}
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE due)
	$$$ThrowSQLIfError(code, msg)
	zkill lines
}

// ---------- F5.2 will the baskets ship? ----------

ClassMethod Baskets(ByRef lines, ByRef alloc) As %DynamicObject [ Private ]
{
	set (orders("READY"), orders("WAITING"), orders("AT_RISK")) = 0
	set (units("READY"), units("WAITING"), units("AT_RISK")) = 0
	set id = ""
	for {
		set id = $order(alloc("order", id), 1, status)
		quit:id=""
		set orders(status) = orders(status) + 1
	}
	set n = "", total = 0
	for {
		set n = $order(lines(n), 1, line)
		quit:n=""
		set status = $list(alloc("line", n), 1)
		set units(status) = units(status) + $list(line, 4), total = total + $list(line, 4)
	}
	set status = $select(orders("AT_RISK") > 0: "CRITICAL", orders("WAITING") > 0: "WARNING", 1: "OK")
	set result = {"status": (status)}
	do result.%Set("health", ##class(CrunchCo.Dashboard.Status).Health(status), "number")
	do result.%Set("orders", orders("READY") + orders("WAITING") + orders("AT_RISK"), "number")
	do result.%Set("ordersReady", orders("READY"), "number")
	do result.%Set("ordersWaiting", orders("WAITING"), "number")
	do result.%Set("ordersAtRisk", orders("AT_RISK"), "number")
	do result.%Set("baskets", total, "number")
	do result.%Set("basketsReady", units("READY"), "number")
	do result.%Set("basketsWaiting", units("WAITING"), "number")
	do result.%Set("basketsAtRisk", units("AT_RISK"), "number")
	quit result
}

/// One row per part the horizon needs: need, onHand, incoming, shortage = max(0, need - onHand - incoming), and
/// the baskets and orders it blocks. Sorted: most baskets blocked, then biggest shortage, then item id.
ClassMethod Parts(ByRef need, ByRef onHand, ByRef incoming, ByRef alloc) As %DynamicArray [ Private ]
{
	set item = ""
	for {
		set item = $order(need(item), 1, units)
		quit:item=""
		set have = $get(onHand(item)), coming = $get(incoming(item))
		set shortage = units - have - coming
		set:shortage<0 shortage = 0
		set blocked = $get(alloc("blocked", item)), orders = 0, id = ""
		for {
			set id = $order(alloc("blockedOrders", item, id))
			quit:id=""
			set orders = orders + 1
		}
		set unitsShort = $get(alloc("short", item)) - $get(alloc("left", item))
		set:unitsShort<0 unitsShort = 0
		set:'blocked unitsShort = 0
		set row = {"itemId": (item), "name": (##class(CrunchCo.Dashboard.Inventory).ProductName(item))}
		do row.%Set("need", units, "number")
		do row.%Set("onHand", +have, "number")
		do row.%Set("incoming", +coming, "number")
		do row.%Set("shortage", shortage, "number")
		do row.%Set("basketsBlocked", +blocked, "number")
		do row.%Set("ordersBlocked", orders, "number")
		do row.%Set("unitsShort", unitsShort, "number")
		set sorted(-blocked, -shortage, item) = row
	}
	quit ..Flatten(.sorted, 3)
}

// ---------- F5.3 call list ----------

/// Suppliers to call (decision Q25): shipments to the warehouse still on the road after their ETA, and open
/// purchase order lines past the requested delivery date with units not shipped yet. basketsWaiting: baskets that
/// need a late shipment of a part this supplier has late (several suppliers can share the same baskets). Sorted:
/// most baskets waiting, then most late units, then supplier id.
ClassMethod Calls(warehouse As %String, ref As %Integer, ByRef lateShipments, ByRef lines, ByRef alloc) As %DynamicArray [ Private ]
{
	// Late shipments
	set supplier = ""
	for {
		set supplier = $order(lateShipments(supplier))
		quit:supplier=""
		set shipment = ""
		for {
			set shipment = $order(lateShipments(supplier, shipment), 1, s)
			quit:shipment=""
			set calls(supplier, "shipments") = $get(calls(supplier, "shipments")) + 1
			set calls(supplier, "shipmentUnits") = $get(calls(supplier, "shipmentUnits")) + $list(s, 2)
			set days = ref - $list(s, 1)
			set:days>$get(calls(supplier, "days")) calls(supplier, "days") = days
			set items = $list(s, 3), ptr = 0
			while $listnext(items, ptr, item) { set calls(supplier, "items", item) = "" }
		}
	}
	// Overdue purchase order lines (PO requested delivery date before ref; SCO leaves the line date empty)
	set refDate = $zdate(ref, 3)
	&sql(DECLARE overdue CURSOR FOR
		SELECT p.supplierId, p.requestedDeliveryDate, l.productId,
			l.quantity - (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid)
		INTO :supplier, :requested, :item, :missing
		FROM SC_Data.PurchaseOrder p JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = p.uid
		WHERE %EXACT(p.shipToLocationId) = :warehouse AND p.orderStatus IN ('Open', 'PartialShip')
		AND p.requestedDeliveryDate < :refDate)
	&sql(OPEN overdue)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH overdue)
		quit:SQLCODE
		continue:missing<=0
		set calls(supplier, "lines") = $get(calls(supplier, "lines")) + 1
		set calls(supplier, "lineUnits") = $get(calls(supplier, "lineUnits")) + missing
		set days = ref - ..Day(requested)
		set:days>$get(calls(supplier, "days")) calls(supplier, "days") = days
		set calls(supplier, "items", item) = ""
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE overdue)
	$$$ThrowSQLIfError(code, msg)

	set supplier = ""
	for {
		set supplier = $order(calls(supplier))
		quit:supplier=""
		kill waitLines, waitOrders
		set items = "", item = "", waiting = 0, orders = 0, waitNames = ""
		for {
			set item = $order(calls(supplier, "items", item))
			quit:item=""
			set items = items_$lb(item)
			set n = ""
			for {
				set n = $order(alloc("lateLines", item, n), 1, units)
				quit:n=""
				set:'$listfind(waitNames, item) waitNames = waitNames_$lb(item)
				continue:$data(waitLines(n))
				set waitLines(n) = "", waiting = waiting + units
				set id = $list(lines(n), 1)
				set:'$data(waitOrders(id)) waitOrders(id) = "", orders = orders + 1
			}
		}
		set units = $get(calls(supplier, "shipmentUnits")) + $get(calls(supplier, "lineUnits"))
		set row = {"supplierId": (supplier), "name": (..SupplierName(supplier)), "parts": ($listtostring(items, ","))}
		do row.%Set("lateShipments", +$get(calls(supplier, "shipments")), "number")
		do row.%Set("lateShipmentUnits", +$get(calls(supplier, "shipmentUnits")), "number")
		do row.%Set("overdueLines", +$get(calls(supplier, "lines")), "number")
		do row.%Set("overdueLineUnits", +$get(calls(supplier, "lineUnits")), "number")
		do row.%Set("daysLate", +$get(calls(supplier, "days")), "number")
		do row.%Set("basketsWaiting", waiting, "number")
		do row.%Set("ordersWaiting", orders, "number")
		set names = "", ptr = 0
		while $listnext(waitNames, ptr, item) { set names = names_$lb(##class(CrunchCo.Dashboard.Inventory).ProductName(item)) }
		set row.waitingFor = $listtostring(names, ", ")
		set sorted(-waiting, -units, supplier) = row
	}
	quit ..Flatten(.sorted, 3)
}

// ---------- F5.4 reorder ----------

/// Parts on hand below the SCO minimum (InventoryThreshold.quantityLowerThreshold), decision Q24.
/// position = eligible on hand + in transit + open purchase order units not shipped yet. REORDER when the position
/// is below the minimum too (suggested = maximum - position); COVERED when what is on the way lifts it.
/// Sorted: REORDER first, then the lowest share of the minimum on hand.
ClassMethod Reorder(warehouse As %String, ByRef onHand, ByRef inTransit) As %DynamicArray [ Private ]
{
	&sql(DECLARE onorder CURSOR FOR
		SELECT l.productId,
			l.quantity - (SELECT ISNULL(SUM(s.quantityShipped), 0) FROM SC_Data.SupplyShipmentLine s WHERE s.purchaseOrderLineId = l.uid)
		INTO :item, :missing
		FROM SC_Data.PurchaseOrder p JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = p.uid
		WHERE %EXACT(p.shipToLocationId) = :warehouse AND p.orderStatus IN ('Open', 'PartialShip'))
	&sql(OPEN onorder)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH onorder)
		quit:SQLCODE
		set:missing>0 onOrder(item) = $get(onOrder(item)) + missing
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE onorder)
	$$$ThrowSQLIfError(code, msg)

	&sql(DECLARE limits CURSOR FOR
		SELECT t.productId, t.quantityLowerThreshold, t.quantityUpperThreshold INTO :item, :low, :high
		FROM SC_Data.InventoryThreshold t
		WHERE %EXACT(t.siteLocationId) = :warehouse
		AND EXISTS (SELECT 1 FROM SC_Data.ProductInventory i WHERE %EXACT(i.siteLocationId) = :warehouse AND i.productId = t.productId))
	&sql(OPEN limits)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH limits)
		quit:SQLCODE
		set have = +$get(onHand(item))
		continue:(low = "")||(have >= low)
		set position = have + $get(inTransit(item)) + $get(onOrder(item))
		set status = $select(position < low: "REORDER", 1: "COVERED")
		set suggested = $select(status = "REORDER": high - position, 1: 0)
		set:suggested<0 suggested = 0
		set row = {"itemId": (item), "name": (##class(CrunchCo.Dashboard.Inventory).ProductName(item)), "status": (status)}
		do row.%Set("onHand", have, "number")
		do row.%Set("inTransit", +$get(inTransit(item)), "number")
		do row.%Set("onOrder", +$get(onOrder(item)), "number")
		do row.%Set("position", position, "number")
		do row.%Set("min", +low, "number")
		do row.%Set("max", +high, "number")
		do row.%Set("suggested", suggested, "number")
		set sorted(status '= "REORDER", $normalize(have / low, 4), item) = row
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE limits)
	$$$ThrowSQLIfError(code, msg)
	quit ..Flatten(.sorted, 3)
}

// ---------- F5.5 use it or lose it ----------

/// Lots the demand plan will not use before their last shipping day (decision Q23). Sorted: earliest last
/// shipping day, then most units, then lot id.
ClassMethod UseOrLose(warehouse As %String, ref As %Integer, window As %Integer, ByRef lots, ByRef bom) As %DynamicArray [ Private ]
{
	do ..DailyDemand(warehouse, .bom, .daily, .planEnd)
	set item = ""
	for {
		set item = $order(lots(item))
		quit:item=""
		continue:'$data(planEnd(item))
		kill itemLots, itemDaily, lost
		merge itemLots = lots(item), itemDaily = daily(item)
		do ##class(CrunchCo.Monday.Planner).UseOrLose(.itemLots, .itemDaily, ref, window, planEnd(item), .lost)
		set lot = ""
		for {
			set lot = $order(lost(lot), 1, l)
			quit:lot=""
			set units = $normalize($list(l, 1), 0)
			continue:units<1
			set row = {"itemId": (item), "name": (##class(CrunchCo.Dashboard.Inventory).ProductName(item)), "lotId": (lot), "useBy": ($zdate($list(l, 2), 3))}
			do row.%Set("units", units, "number")
			set sorted($list(l, 2), -$list(l, 1), lot) = row
		}
	}
	quit ..Flatten(.sorted, 3)
}

/// daily(item, day) = units of the item the demand plan of the warehouse needs that day (plan quantity /
/// timeFrameDays per basket, times the BOM); planEnd(item) = last day any plan for a basket using it covers.
ClassMethod DailyDemand(warehouse As %String, ByRef bom, Output daily, Output planEnd) [ Private ]
{
	kill daily, planEnd
	&sql(DECLARE plan CURSOR FOR
		SELECT productId, startDate, timeFrameDays, quantity INTO :product, :start, :days, :qty
		FROM SC_Data.DemandPlan WHERE %EXACT(locationId) = :warehouse)
	&sql(OPEN plan)
	$$$ThrowSQLIfError(SQLCODE, %msg)
	for {
		&sql(FETCH plan)
		quit:SQLCODE
		set first = ..Day(start)
		continue:(first = "")||(days <= 0)
		set perDay = qty / days, last = first + days - 1
		set item = ""
		for {
			set item = $order(bom(product, item), 1, perBasket)
			quit:item=""
			for day = first:1:last { set daily(item, day) = $get(daily(item, day)) + (perDay * perBasket) }
			set:last>$get(planEnd(item)) planEnd(item) = last
		}
	}
	set code = SQLCODE, msg = $get(%msg)
	&sql(CLOSE plan)
	$$$ThrowSQLIfError(code, msg)
}

// ---------- F5.6 Monday to-do ----------

/// Up to MondayActionLimit actions, in this order: humidity critical, parts that block baskets, suppliers to call,
/// lots to use before they are lost, parts to reorder. Each kind has a cap (TYPECAPS) so one kind cannot fill
/// the list; the full lists are in the view. Every action says why, with numbers. When nothing is due, a single
/// ALL_CLEAR action.
ClassMethod Actions(view As %DynamicObject) As %DynamicArray
{
	set limit = ##class(CrunchCo.Config).Get("MondayActionLimit")
	set actions = [], due = view.horizonEnd

	set caps = ..#TYPECAPS
	for i = 1:1:$length(caps, ",") { set cap($piece($piece(caps, ",", i), ":", 1)) = $piece($piece(caps, ",", i), ":", 2) }
	set humidity = ##class(CrunchCo.Humidity.Monitor).State()
	if humidity.status = "CRITICAL" {
		do actions.%Push(..Action("HUMIDITY", "Protect the cookies from humidity",
			"Warehouse humidity is "_humidity.current_"% (alert at "_humidity.threshold_"%)"_$select(humidity.issueId '= "": "; SCO issue "_humidity.issueId_" lists the sensitive stock", 1: ""),
			{"issueId": (humidity.issueId)}))
	}
	set iter = view.parts.%GetIterator()
	while iter.%GetNext(, .part) {
		continue:part.basketsBlocked=0
		quit:$increment(count("SHORTAGE"))>cap("SHORTAGE")
		set why = part.basketsBlocked_" basket"_$select(part.basketsBlocked = 1: "", 1: "s")_" in "_part.ordersBlocked_" order"_$select(part.ordersBlocked = 1: "", 1: "s")_" due by "_due_" cannot be built"
		if part.unitsShort > 0 {
			do actions.%Push(..Action("SHORTAGE", "Find "_part.unitsShort_" more "_part.name_" ("_part.itemId_")", why_": "_part.need_" needed, "_part.onHand_" on hand, "_part.incoming_" arriving", {"itemId": (part.itemId)}))
		} else {
			do actions.%Push(..Action("SHORTAGE", "Speed up "_part.name_" ("_part.itemId_")", why_": the "_part.incoming_" units on the way arrive after the ship day", {"itemId": (part.itemId)}))
		}
	}
	set iter = view.calls.%GetIterator()
	while iter.%GetNext(, .call) {
		quit:$increment(count("CALL"))>cap("CALL")
		set what = ""
		set:call.lateShipments>0 what = call.lateShipments_" shipment"_$select(call.lateShipments = 1: "", 1: "s")_" past ETA ("_call.lateShipmentUnits_" units)"
		set:call.overdueLines>0 what = what_$select(what = "": "", 1: " and ")_call.overdueLines_" order line"_$select(call.overdueLines = 1: "", 1: "s")_" past the requested date ("_call.overdueLineUnits_" units)"
		set what = what_", up to "_call.daysLate_" day"_$select(call.daysLate = 1: "", 1: "s")_" late"
		set:call.basketsWaiting>0 what = what_"; "_call.basketsWaiting_" basket"_$select(call.basketsWaiting = 1: "", 1: "s")_" in "_call.ordersWaiting_" order"_$select(call.ordersWaiting = 1: "", 1: "s")_" wait on its "_call.waitingFor
		do actions.%Push(..Action("CALL", "Call "_call.name, what, {"supplierId": (call.supplierId)}))
	}
	set iter = view.useOrLose.%GetIterator()
	while iter.%GetNext(, .lot) {
		quit:$increment(count("USE_OR_LOSE"))>cap("USE_OR_LOSE")
		do actions.%Push(..Action("USE_OR_LOSE", "Use "_lot.units_" "_lot.name_" by "_lot.useBy,
			"The demand plan will not use it before its last shipping day; lot "_lot.lotId, {"itemId": (lot.itemId), "lotId": (lot.lotId)}))
	}
	set iter = view.reorder.%GetIterator()
	while iter.%GetNext(, .part) {
		continue:part.status'="REORDER"
		quit:$increment(count("REORDER"))>cap("REORDER")
		do actions.%Push(..Action("REORDER", "Reorder "_part.suggested_" "_part.name_" ("_part.itemId_")",
			"On hand "_part.onHand_" + in transit "_part.inTransit_" + on order "_part.onOrder_" = "_part.position_", below the minimum "_part.min, {"itemId": (part.itemId)}))
	}
	if actions.%Size() = 0 {
		do actions.%Push(..Action("ALL_CLEAR", "Nothing urgent today",
			"All "_view.baskets.baskets_" baskets due by "_due_" can be built from stock on hand", {}))
	}
	set top = []
	for i = 0:1:actions.%Size() - 1 {
		quit:i>=limit
		set action = actions.%Get(i)
		do action.%Set("rank", i + 1, "number")
		do top.%Push(action)
	}
	quit top
}

ClassMethod Action(type As %String, title As %String, detail As %String, refs As %DynamicObject) As %DynamicObject [ Private ]
{
	set action = {"type": (type), "title": (title), "detail": (detail)}
	set iter = refs.%GetIterator()
	while iter.%GetNext(.key, .value) { do:value'="" action.%Set(key, value) }
	quit action
}

// ---------- helpers ----------

/// sorted(k1, k2, k3) = object -> array in subscript order.
ClassMethod Flatten(ByRef sorted, depth As %Integer = 3) As %DynamicArray [ Private ]
{
	set result = [], (a, b, c) = ""
	for {
		set a = $order(sorted(a))
		quit:a=""
		for {
			set b = $order(sorted(a, b))
			quit:b=""
			for {
				set c = $order(sorted(a, b, c), 1, row)
				quit:c=""
				do result.%Push(row)
			}
		}
	}
	quit result
}

ClassMethod SupplierName(supplier As %String) As %String
{
	set name = ""
	&sql(SELECT name INTO :name FROM SC_Data.Supplier WHERE %EXACT(uid) = :supplier)
	quit $select((SQLCODE = 0) && (name '= ""): name, 1: supplier)
}

/// $HOROLOG day of an SCO timestamp; "" when empty or invalid.
ClassMethod Day(timestamp As %String) As %String [ Private ]
{
	quit:timestamp="" ""
	quit ##class(CrunchCo.Config).ParseDate($piece(timestamp, " "))
}

}
