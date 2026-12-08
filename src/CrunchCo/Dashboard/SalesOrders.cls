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
ClassMethod ShipDay(uid As %String) As %String
{
	set last = ""
	&sql(SELECT MAX(s.actualShipDate) INTO :last FROM SC_Data.SalesShipmentLine l JOIN SC_Data.SalesShipment s ON s.uid = l.salesShipmentId
		WHERE l.salesOrderId = :uid AND l.quantityShipped > 0)
	quit:(SQLCODE'=0)||(last="") ""
	quit ##class(CrunchCo.Config).ParseDate($piece(last, " "))
}

/// Cube helper: 1 when the order has the given classification at the reference date, else 0.
ClassMethod Is(uid As %String, classification As %String) As %Integer
{
	quit (..ClassifyOrder(uid) = classification)
}

}
