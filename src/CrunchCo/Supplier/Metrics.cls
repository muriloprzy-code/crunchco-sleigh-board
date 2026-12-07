Include %occInclude

/// F1 service: supplier on-time delivery for one warehouse.
/// <p>Rules (SDD section 6, decisions Q1/Q2 in docs/DATA_DISCOVERY.md):</p>
/// <ul>
/// <li>A delivery is one supply shipment to the warehouse. Promised date = requestedTimeOfArrival (= PO requested delivery date).</li>
/// <li>Dates are compared by day. On time: arrival day &lt;= promised day.</li>
/// <li>Counted only when it arrived on or before the reference date. A partial delivery counts like any other.</li>
/// <li>Arrival before its PO was placed is inconsistent: excluded and logged (ARRIVAL_BEFORE_ORDER).</li>
/// <li>At risk: promised day already passed (before the reference date) and nothing arrived, either a shipment not
///     yet arrived or an open PO with no shipment.</li>
/// <li>Average and P90 delay use late deliveries only; computed in Embedded Python (DelayStats).</li>
/// <li>A supplier without counted deliveries has "no data": empty rate, status NO DATA, never 0%.</li>
/// </ul>
/// Every method takes an optional warehouse and reference date; empty means the configured value.
Class CrunchCo.Supplier.Metrics
{

/// Per-supplier statistics for the warehouse. One object per supplier with a PO or shipment for it:
/// supplierId, supplierName, totalDeliveries, onTimeDeliveries, lateDeliveries, onTimeRate ("" when no data),
/// avgDelayDays, maxDelayDays, p90DelayDays, atRisk, hasData, status.
ClassMethod SupplierStats(warehouseId As %String = "", asOf As %Integer = "") As %DynamicArray
{
	do ..Defaults(.warehouseId, .asOf)
	do ..CollectFacts(warehouseId, asOf, .facts)
	// Suppliers that have any PO or shipment for this warehouse.
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT supplierId FROM SC_Data.PurchaseOrder WHERE shipToLocationId = ? UNION SELECT supplierId FROM SC_Data.SupplyShipment WHERE destinationLocationId = ?", warehouseId, warehouseId)
	while rs.%Next() { set:rs.%GetData(1)'="" suppliers(rs.%GetData(1)) = "" }
	// Open POs past their promised date with no shipment at all.
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT p.supplierId, COUNT(*) FROM SC_Data.PurchaseOrder p WHERE p.shipToLocationId = ? AND p.orderStatus <> 'Closed' AND CAST(p.requestedDeliveryDate AS DATE) < ? AND NOT EXISTS (SELECT 1 FROM SC_Data.SupplyShipmentLine l WHERE l.purchaseOrderId = p.uid) GROUP BY p.supplierId", warehouseId, asOf)
	while rs.%Next() { set openAtRisk(rs.%GetData(1)) = rs.%GetData(2) }

	set out = []
	set id = ""
	for {
		set id = $order(suppliers(id))
		quit:id=""
		set (total, ontime, late, atRisk) = 0, delays = []
		set uid = ""
		for {
			set uid = $order(facts(id, uid), 1, fact)
			quit:uid=""
			set status = $list(fact, 1)
			if status = "OnTime" { set total = total + 1, ontime = ontime + 1 }
			elseif status = "Late" { set total = total + 1, late = late + 1 do delays.%Push($list(fact, 2)) }
			elseif status = "AtRisk" { set atRisk = atRisk + 1 }
		}
		set atRisk = atRisk + $get(openAtRisk(id))
		set stats = {}.%FromJSON(..DelayStats(delays.%ToJSON()))
		set rate = $select(total:100 * ontime / total, 1:"")
		set row = {
			"supplierId": (id), "supplierName": (..SupplierName(id)),
			"totalDeliveries": (total), "onTimeDeliveries": (ontime), "lateDeliveries": (late),
			"avgDelayDays": (stats.avg), "maxDelayDays": (stats.max), "p90DelayDays": (stats.p90),
			"atRisk": (atRisk), "status": (..StatusFor(rate))
		}
		if rate = "" { do row.%Set("onTimeRate", "") } else { do row.%Set("onTimeRate", rate, "number") }
		do row.%Set("hasData", ''total, "boolean")
		do out.%Push(row)
	}
	quit out
}

/// Totals for the warehouse: totalDeliveries, onTimeDeliveries, lateDeliveries, onTimeRate, atRisk, status.
ClassMethod Overall(warehouseId As %String = "", asOf As %Integer = "") As %DynamicObject
{
	set (total, ontime, late, atRisk) = 0
	set iter = ..SupplierStats(warehouseId, asOf).%GetIterator()
	while iter.%GetNext(, .row) {
		set total = total + row.totalDeliveries, ontime = ontime + row.onTimeDeliveries
		set late = late + row.lateDeliveries, atRisk = atRisk + row.atRisk
	}
	set rate = $select(total:100 * ontime / total, 1:"")
	quit {"totalDeliveries": (total), "onTimeDeliveries": (ontime), "lateDeliveries": (late), "onTimeRate": (rate), "atRisk": (atRisk), "status": (..StatusFor(rate))}
}

/// The n worst suppliers with data: on-time rate ascending, then average delay descending, then supplier id.
ClassMethod WorstSuppliers(n As %Integer = 5, warehouseId As %String = "", asOf As %Integer = "") As %DynamicArray
{
	set iter = ..SupplierStats(warehouseId, asOf).%GetIterator()
	while iter.%GetNext(, .row) {
		continue:'row.hasData
		// Fixed-width keys so string order equals numeric order.
		set k1 = $translate($justify($fnumber(row.onTimeRate, "", 6), 14), " ", "0")
		set k2 = $translate($justify($fnumber(100000 - row.avgDelayDays, "", 6), 14), " ", "0")
		set sorted(k1, k2, row.supplierId) = row
	}
	set out = [], (a, b, c) = ""
	for {
		set a = $order(sorted(a)) quit:a=""
		for {
			set b = $order(sorted(a, b)) quit:b=""
			for {
				set c = $order(sorted(a, b, c), 1, row) quit:c=""
				do:out.%Size()<n out.%Push(row)
			}
		}
	}
	quit out
}

/// Status text for an on-time rate: OK (at or above target), WARNING (at or above the floor), CRITICAL, or NO DATA.
ClassMethod StatusFor(rate As %String) As %String
{
	quit:rate="" "NO DATA"
	quit:rate>=##class(CrunchCo.Config).Get("OnTimeTarget") "OK"
	quit:rate>=##class(CrunchCo.Config).Get("OnTimeWarningFloor") "WARNING"
	quit "CRITICAL"
}

/// Shipments left out of the calculation because their data is inconsistent: [{shipmentId, supplierId, reason}].
ClassMethod ExcludedDeliveries(warehouseId As %String = "") As %DynamicArray
{
	do ..Defaults(.warehouseId, .asOf)
	do ..CollectFacts(warehouseId, asOf, .facts)
	set out = [], id = ""
	for {
		set id = $order(facts(id)) quit:id=""
		set uid = ""
		for {
			set uid = $order(facts(id, uid), 1, fact) quit:uid=""
			do:$list(fact, 1)="Excluded" out.%Push({"shipmentId": (uid), "supplierId": (id), "reason": ($list(fact, 3))})
		}
	}
	quit out
}

/// Record every excluded shipment, in every warehouse, in ^CrunchCo.Log("ExcludedDelivery", shipmentId) = reason.
ClassMethod LogExclusions() As %Integer
{
	kill ^CrunchCo.Log("ExcludedDelivery")
	set count = 0
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT destinationLocationId FROM SC_Data.SupplyShipment WHERE destinationLocationId IS NOT NULL")
	while rs.%Next() {
		set iter = ..ExcludedDeliveries(rs.%GetData(1)).%GetIterator()
		while iter.%GetNext(, .row) {
			set ^CrunchCo.Log("ExcludedDelivery", row.shipmentId) = row.reason
			set count = count + 1
		}
	}
	quit count
}

/// Average, maximum and 90th percentile (nearest rank) of a JSON array of delay days.
/// Embedded Python: the one Python method of the app (SDD section 13).
ClassMethod DelayStats(delaysJson As %String) As %String [ Language = python ]
{
	import json

	delays = sorted(float(d) for d in json.loads(delaysJson))
	n = len(delays)
	if n == 0:
		return json.dumps({"count": 0, "avg": 0, "max": 0, "p90": 0})

	def whole(x):
		return int(x) if float(x).is_integer() else x

	rank = (9 * n + 9) // 10  # ceil(0.9 * n) in integer arithmetic
	return json.dumps({
		"count": n,
		"avg": whole(sum(delays) / n),
		"max": whole(delays[-1]),
		"p90": whole(delays[rank - 1]),
	})
}

// ---------- shared with the SupplierDeliveries cube ----------

/// Status of one shipment: $lb(status, delayDays, reason). Status is OnTime, Late, AtRisk, InTransit or Excluded.
ClassMethod Classify(arrivalDay As %Integer, promisedDay As %Integer, placedDay As %Integer, asOf As %Integer) As %List
{
	if (arrivalDay '= "") && (placedDay '= "") && (arrivalDay < placedDay) quit $listbuild("Excluded", "", "ARRIVAL_BEFORE_ORDER")
	if (arrivalDay = "") || (arrivalDay > asOf) quit $listbuild($select((promisedDay '= "") && (promisedDay < asOf):"AtRisk", 1:"InTransit"), "", "")
	set delay = arrivalDay - promisedDay
	quit $listbuild($select(delay > 0:"Late", 1:"OnTime"), delay, "")
}

/// Cube helper: status of a shipment at the configured reference date.
ClassMethod FactStatus(uid As %String, arrival As %String, promised As %String) As %String
{
	quit $list(..FactInfo(uid, arrival, promised), 1)
}

/// Cube helper: "Delivered" for counted deliveries (on time or late), "NotCounted" otherwise.
ClassMethod FactCounted(uid As %String, arrival As %String, promised As %String) As %String
{
	set status = ..FactStatus(uid, arrival, promised)
	quit $select((status = "OnTime") || (status = "Late"):"Delivered", 1:"NotCounted")
}

/// Cube helper: 1 when the shipment has the given status, else 0.
ClassMethod FactIs(uid As %String, arrival As %String, promised As %String, status As %String) As %Integer
{
	quit (..FactStatus(uid, arrival, promised) = status)
}

/// Cube helper: 1 for a counted delivery, else 0.
ClassMethod FactIsCounted(uid As %String, arrival As %String, promised As %String) As %Integer
{
	quit (..FactCounted(uid, arrival, promised) = "Delivered")
}

/// Cube helper: delay in days for a late delivery, "" otherwise (so averages use late deliveries only).
ClassMethod FactLateDays(uid As %String, arrival As %String, promised As %String) As %String
{
	set info = ..FactInfo(uid, arrival, promised)
	quit $select($list(info, 1) = "Late":$list(info, 2), 1:"")
}

/// Cube helper: product names in a shipment, as a list.
ClassMethod ShipmentProducts(uid As %String) As %List
{
	set list = ""
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT p.name FROM SC_Data.SupplyShipmentLine l JOIN SC_Data.Product p ON p.uid = l.productId WHERE l.supplyShipmentId = ?", uid)
	while rs.%Next() { set list = list _ $listbuild(rs.%GetData(1)) }
	quit list
}

ClassMethod SupplierName(supplierId As %String) As %String
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT name FROM SC_Data.Supplier WHERE uid = ?", supplierId)
	quit $select(rs.%Next():rs.%GetData(1), 1:supplierId)
}

// ---------- internals ----------

ClassMethod FactInfo(uid As %String, arrival As %String, promised As %String) As %List [ Private ]
{
	quit ..Classify(..Day(arrival), ..Day(promised), ..PlacedDay(uid), ##class(CrunchCo.Config).ReferenceDate())
}

/// facts(supplierId, shipmentUid) = Classify(...) for every shipment to the warehouse.
ClassMethod CollectFacts(warehouseId As %String, asOf As %Integer, Output facts) [ Private ]
{
	kill facts
	set sql = "SELECT s.uid, s.supplierId, CAST(s.actualTimeOfArrival AS DATE), CAST(s.requestedTimeOfArrival AS DATE), "_
		"(SELECT MIN(CAST(p.orderPlacedDate AS DATE)) FROM SC_Data.SupplyShipmentLine l JOIN SC_Data.PurchaseOrder p ON p.uid = l.purchaseOrderId WHERE l.supplyShipmentId = s.uid) "_
		"FROM SC_Data.SupplyShipment s WHERE s.destinationLocationId = ?"
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, warehouseId)
	while rs.%Next() {
		set facts(rs.%GetData(2), rs.%GetData(1)) = ..Classify(rs.%GetData(3), rs.%GetData(4), rs.%GetData(5), asOf)
	}
}

ClassMethod PlacedDay(uid As %String) As %String [ Private ]
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MIN(CAST(p.orderPlacedDate AS DATE)) FROM SC_Data.SupplyShipmentLine l JOIN SC_Data.PurchaseOrder p ON p.uid = l.purchaseOrderId WHERE l.supplyShipmentId = ?", uid)
	quit $select(rs.%Next():rs.%GetData(1), 1:"")
}

/// $HOROLOG day of an ODBC timestamp ("" when empty).
ClassMethod Day(ts As %String) As %String [ Private ]
{
	quit:ts="" ""
	quit $zdateh($piece(ts, " ", 1), 3, , , , , , , "")
}

ClassMethod Defaults(ByRef warehouseId As %String, ByRef asOf As %Integer) [ Private ]
{
	set:$get(warehouseId)="" warehouseId = ##class(CrunchCo.Config).Warehouse()
	set:$get(asOf)="" asOf = ##class(CrunchCo.Config).ReferenceDate()
}

}
