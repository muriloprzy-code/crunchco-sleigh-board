/// F4.3: is a sales order on time at the reference date? (decisions Q2, Q3, Q16, Q17)
/// - Complete orders (Closed, FullShip): on time when the last shipment day is on or before the committed ship day,
///   late when after. A complete order with a committed day after the reference date is not due yet (left out).
/// - Incomplete orders (Open, PartialShip): late once the committed day is before the reference date, even if a
///   part left on time; pending (shown apart) while the committed day is today or later.
/// - Shipment lines with quantity 0 do not count as a shipment. Days, not timestamps, are compared.
/// Due total = OnTime + Late.
Class CrunchCo.Dashboard.SalesOrders
{

/// OnTime, Late, Pending, NotDue, NoCommittedDate or NoShipDate.
ClassMethod Classify(status As %String, committedDay As %String, shipDay As %String, refDay As %Integer) As %String
{
	quit:committedDay="" "NoCommittedDate"
	if (status = "Closed") || (status = "FullShip") {
		quit:committedDay>refDay "NotDue"
		quit:shipDay="" "NoShipDate"
		quit $select(shipDay <= committedDay: "OnTime", 1: "Late")
	}
	quit $select(committedDay < refDay: "Late", 1: "Pending")
}

/// Classification of one SC_Data.SalesOrder (uid) at refDay (default: the configured reference date).
ClassMethod ClassifyOrder(uid As %String, refDay As %Integer = {##class(CrunchCo.Config).ReferenceDate()}) As %String
{
	set (status, committed) = ""
	&sql(SELECT orderStatus, committedShipDate INTO :status, :committed FROM SC_Data.SalesOrder WHERE uid = :uid)
	quit:SQLCODE'=0 "NoCommittedDate"
	quit ..Classify(status, ##class(CrunchCo.Config).ParseDate($piece(committed, " ")), ..ShipDay(uid), refDay)
}

/// Last shipment day ($HOROLOG) over the order's shipment lines that shipped something; "" if none.
/// Last day the order shipped a positive quantity, or "" when it never shipped. During a cube build the days come
/// from the cache filled by <method>LoadShipDays</method>; otherwise from one SQL query.
ClassMethod ShipDay(uid As %String) As %String
{
	quit:$data(^||CrunchCo.SalesShipDays) $get(^||CrunchCo.SalesShipDays(uid))
	set last = ""
	&sql(SELECT MAX(s.actualShipDate) INTO :last FROM %NOPARALLEL SC_Data.SalesShipmentLine l JOIN SC_Data.SalesShipment s ON s.uid = l.salesShipmentId
		WHERE l.salesOrderId = :uid AND l.quantityShipped > 0)
	quit:(SQLCODE'=0)||(last="") ""
	quit ##class(CrunchCo.Config).ParseDate($piece(last, " "))
}

/// Reads the last ship day of every order with one grouped query, into a process-private cache that
/// <method>ShipDay</method> uses. Called when the sales order cube starts building: a query per order made the
/// build take minutes, and the cube refuses queries while it builds.
ClassMethod LoadShipDays() As %Status
{
	kill ^||CrunchCo.SalesShipDays
	set ^||CrunchCo.SalesShipDays = 1
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT %EXACT(l.salesOrderId), MAX(s.actualShipDate) FROM SC_Data.SalesShipmentLine l JOIN SC_Data.SalesShipment s ON s.uid = l.salesShipmentId WHERE l.quantityShipped > 0 GROUP BY %EXACT(l.salesOrderId)")
	if rs.%SQLCODE < 0 { kill ^||CrunchCo.SalesShipDays  quit $$$ERROR($$$SQLError, rs.%SQLCODE, rs.%Message) }
	while rs.%Next() {
		set uid = rs.%GetData(1), last = rs.%GetData(2)
		continue:(uid = "")||(last = "")
		set ^||CrunchCo.SalesShipDays(uid) = ##class(CrunchCo.Config).ParseDate($piece(last, " "))
	}
	quit $$$OK
}

ClassMethod DropShipDays()
{
	kill ^||CrunchCo.SalesShipDays
}

/// Cube helper: 1 when the order has the given classification at the reference date, else 0.
ClassMethod Is(uid As %String, classification As %String) As %Integer
{
	quit (..ClassifyOrder(uid) = classification)
}

}
