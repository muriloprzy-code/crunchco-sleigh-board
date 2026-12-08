/// F2: which lot of an item to pack next (FEFO: first expired, first out). SDD section 7.
/// A lot is one SC_Data.ProductInventory row in the warehouse; its id is the row uid (decision Q7).
/// The rule, with "today" = the configured reference date (never the system clock):
///   1. only lots with quantity > 0;
///   2. drop expired lots (expiration day before today);
///   3. drop lots expiring within the window (expiration day before today + ExpiryWindowDays; a lot with
///      exactly that many days left is eligible, decision Q8);
///   4. earliest expiration day first; ties: smaller quantity, then lowest lot id.
/// Dates are compared by day, so the time of day of the expiration never breaks a tie.
/// Embedded SQL with host variables is used (parameterized; no SQL privilege check needed by the API user).
Class CrunchCo.Batch.Service
{

/// Returns the next lot as {itemId, batchId, lotNumber, expirationDate, daysToExpire, quantityOnHand,
/// quantityUom, location, asOf}, or {error: {code, message[, details]}} with code ITEM_NOT_FOUND,
/// NO_ELIGIBLE_BATCH or INVALID_AS_OF. Empty arguments take the configured values.
ClassMethod NextBatch(itemId As %String, asOf As %String = "", warehouse As %String = "", windowDays As %String = "") As %DynamicObject
{
	set:asOf="" asOf = ##class(CrunchCo.Config).Get("ReferenceDate")
	set:warehouse="" warehouse = ##class(CrunchCo.Config).Warehouse()
	set:windowDays="" windowDays = ##class(CrunchCo.Config).Get("ExpiryWindowDays")
	set today = ##class(CrunchCo.Config).ParseDate(asOf)
	quit:today="" ..Error("INVALID_AS_OF", "asOf must be a valid date in YYYY-MM-DD format, got '"_asOf_"'")
	quit:'..ItemExists(itemId) ..Error("ITEM_NOT_FOUND", "Item '"_itemId_"' does not exist")

	set firstGoodDay = today + windowDays
	set (checked, expired, soon, noStock) = 0
	set best = ""   // $lb(day, quantity, uid, lotNumber, uom, expiration)
	&sql(DECLARE lots CURSOR FOR
		SELECT uid, lotNumber, quantity, quantityUom, expirationDate
		INTO :uid, :lot, :qty, :uom, :expiration
		FROM SC_Data.ProductInventory
		WHERE %EXACT(productId) = :itemId AND %EXACT(siteLocationId) = :warehouse)
	&sql(OPEN lots)
	quit:SQLCODE<0 ..SQLError(SQLCODE, %msg)
	for {
		&sql(FETCH lots)
		quit:SQLCODE
		set checked = checked + 1
		set day = ..Day(expiration)
		if +qty <= 0 { set noStock = noStock + 1 continue }
		if (day = "") || (day < today) { set expired = expired + 1 continue }
		if day < firstGoodDay { set soon = soon + 1 continue }
		set candidate = $lb(day, +qty, uid, lot, uom, expiration)
		set:(best = "")||..Before(candidate, best) best = candidate
	}
	set fetchCode = SQLCODE, fetchMsg = $get(%msg)
	&sql(CLOSE lots)
	quit:fetchCode<0 ..SQLError(fetchCode, fetchMsg)

	if best = "" {
		set result = ..Error("NO_ELIGIBLE_BATCH", "No lot of '"_itemId_"' in "_warehouse_" can be packed on "_asOf_": "_checked_" checked, "_expired_" expired, "_soon_" expire within "_windowDays_" days, "_noStock_" out of stock")
		set result.error.details = {
			"itemId": (itemId), "location": (warehouse), "asOf": (asOf), "windowDays": (+windowDays),
			"lotsChecked": (checked), "expired": (expired), "expiringSoon": (soon), "outOfStock": (noStock)
		}
		quit result
	}
	set result = {
		"itemId": (itemId),
		"batchId": ($list(best, 3)),
		"lotNumber": null,
		"expirationDate": ($zdate($list(best, 1), 3)),
		"daysToExpire": ($list(best, 1) - today),
		"quantityOnHand": ($list(best, 2)),
		"quantityUom": ($list(best, 5)),
		"location": (warehouse),
		"asOf": (asOf)
	}
	do:$list(best, 4)'="" result.%Set("lotNumber", $list(best, 4))
	quit result
}

/// True when candidate a goes before b: earlier day, then smaller quantity, then lowest lot id (exact).
ClassMethod Before(a As %List, b As %List) As %Boolean [ Private ]
{
	quit:$list(a, 1)'=$list(b, 1) $list(a, 1) < $list(b, 1)
	quit:$list(a, 2)'=$list(b, 2) $list(a, 2) < $list(b, 2)
	quit $list(b, 3) ]] $list(a, 3)
}

ClassMethod ItemExists(itemId As %String) As %Boolean
{
	quit:itemId="" 0
	&sql(SELECT COUNT(*) INTO :n FROM SC_Data.Product WHERE %EXACT(uid) = :itemId)
	quit (SQLCODE = 0) && (n > 0)
}

/// $HOROLOG day of an SCO timestamp ("YYYY-MM-DD hh:mm:ss"); "" when empty or invalid.
ClassMethod Day(timestamp As %String) As %String [ Private ]
{
	quit:timestamp="" ""
	quit ##class(CrunchCo.Config).ParseDate($piece(timestamp, " "))
}

ClassMethod Error(code As %String, message As %String) As %DynamicObject
{
	quit {"error": {"code": (code), "message": (message)}}
}

ClassMethod SQLError(code As %Integer, message As %String) As %DynamicObject [ Private ]
{
	quit ..Error("INTERNAL_ERROR", "Inventory query failed (SQLCODE "_code_"): "_message)
}

}
