/// F2: next lot to pack (FEFO) (SDD section 7, acceptance F2.1 to F2.6).
/// Contest expectations come from reference SQL written here, independently of CrunchCo.Batch.Service;
/// own-dataset expectations come from data/own_dataset/README.md (warehouse LOC-TEST-001, reference 2026-12-11).
Class CrunchCo.Test.F2 Extends %UnitTest.TestCase
{

Parameter CONTEST = "LOC-WARE-001";

Parameter OWN = "LOC-TEST-001";

Parameter API = "/crunchco/api/v1";

Property Saved As %String [ MultiDimensional ];

Property Http As CrunchCo.Test.HttpClient;

Method OnBeforeAllTests() As %Status
{
	set sc = ##class(CrunchCo.Test.HttpClient).Open(.client)
	set ..Http = client
	quit sc
}

Method OnAfterAllTests() As %Status
{
	quit:'$isobject(..Http) $$$OK
	quit ..Http.Close()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
	merge ..Saved = ^CrunchCo.Config
	do ##class(CrunchCo.Config).Reset()
	quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
	kill ^CrunchCo.Config
	merge ^CrunchCo.Config = ..Saved
	quit $$$OK
}

// ---------- F2.1 earliest valid lot ----------

/// Every contest product with stock: the service returns the lot the reference SQL picks.
/// Several products have three or more valid lots, so this covers F2.1.
Method TestEarliestValidLotMatchesReferenceSQL()
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT productId, COUNT(*) FROM SC_Data.ProductInventory WHERE siteLocationId = ? AND quantity > 0 AND DATE(expirationDate) >= ? GROUP BY productId", ..#CONTEST, $zdateh("2026-12-11", 3) + 21)
	set products = 0, withThree = 0
	while rs.%Next() {
		set item = rs.%GetData(1), products = products + 1
		set:rs.%GetData(2)>=3 withThree = withThree + 1
		set expected = ..ReferenceNextBatch(item, ..#CONTEST, "2026-12-11", 21)
		set result = ##class(CrunchCo.Batch.Service).NextBatch(item, "2026-12-11", ..#CONTEST)
		do $$$AssertEquals(result.batchId, expected, item_": next lot is the reference SQL's earliest valid lot")
	}
	do $$$AssertEquals(products, 16, "16 contest products have an eligible lot")
	do $$$AssertTrue(withThree > 0, "At least one product has three or more valid lots")
}

Method TestResponseFields()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-11", ..#OWN)
	do $$$AssertEquals(result.itemId, "PART003")
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-D")
	do $$$AssertEquals(result.expirationDate, "2027-01-01")
	do $$$AssertEquals(result.daysToExpire, 21)
	do $$$AssertEquals(result.quantityOnHand, 60)
	do $$$AssertEquals(result.quantityUom, "Each")
	do $$$AssertEquals(result.location, ..#OWN)
	do $$$AssertEquals(result.asOf, "2026-12-11")
	do $$$AssertEquals(result.%GetTypeOf("lotNumber"), "null", "lotNumber is null when SCO has none")
	do $$$AssertEquals(result.%GetTypeOf("error"), "unassigned", "No error on success")
}

// ---------- F2.2 expired lot ----------

Method TestExpiredLotIsSkipped()
{
	// On 2026-12-02 with a zero-day window, TEST-LOT-003-A (2026-12-01) is expired and B is the next one.
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-02", ..#OWN, 0)
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-B", "Expired lot A is ignored; B is returned")
	// On 2026-12-01 lot A expires that very day: not expired yet.
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-01", ..#OWN, 0)
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-A", "A lot expiring on the reference day is not expired")
}

// ---------- F2.3 expiring within 21 days ----------

Method TestLotExpiringWithinWindowIsSkipped()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-11", ..#OWN)
	do $$$AssertNotEquals(result.batchId, "TEST-LOT-003-B", "Lot B (10 days left) is ignored")
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-D")
}

// ---------- F2.4 exactly 21 days ----------

Method TestExactly21DaysIsEligible()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-11", ..#OWN)
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-D", "Lot D (exactly 21 days) is eligible")
	do $$$AssertEquals(result.daysToExpire, 21)
	// One day later D has 20 days left and drops out: E is next.
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003", "2026-12-12", ..#OWN)
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-E", "With 20 days left D is excluded")
}

Method TestWindowIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("ExpiryWindowDays", 10))
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003")
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-B", "With a 10-day window, lot B (10 days left) is eligible")
}

Method TestReferenceDateIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("ReferenceDate", "2026-12-12"))
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART003")
	do $$$AssertEquals(result.asOf, "2026-12-12", "Default asOf is the configured reference date")
	do $$$AssertEquals(result.batchId, "TEST-LOT-003-E")
}

// ---------- F2.5 nothing eligible ----------

Method TestAllLotsExcluded()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART001", "2026-12-11", ..#OWN)
	do $$$AssertEquals(result.error.code, "NO_ELIGIBLE_BATCH")
	do $$$AssertEquals(result.error.details.lotsChecked, 2)
	do $$$AssertEquals(result.error.details.expired, 1, "TEST-LOT-001-A is expired")
	do $$$AssertEquals(result.error.details.expiringSoon, 1, "TEST-LOT-001-B expires within 21 days")
	do $$$AssertEquals(result.error.details.outOfStock, 0)
	do $$$AssertTrue(result.error.message [ "PART001", "Message names the item")
}

Method TestItemWithoutLotsHasNoEligibleBatch()
{
	// PROD001 is a contest product (a gift basket) with no inventory.
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PROD001", "2026-12-11", ..#CONTEST)
	do $$$AssertEquals(result.error.code, "NO_ELIGIBLE_BATCH")
	do $$$AssertEquals(result.error.details.lotsChecked, 0)
}

// ---------- F2.6 tie on expiration day ----------

Method TestTieBreakIsDeterministic()
{
	// A (80), B (50) and C (50) all expire on 2027-01-20 (at different hours). Z has quantity 0.
	// Rule: same day -> smaller quantity -> lowest lot id: B before C, even though C expires earlier that day.
	for i = 1:1:3 {
		set result = ##class(CrunchCo.Batch.Service).NextBatch("PART004", "2026-12-11", ..#OWN)
		do $$$AssertEquals(result.batchId, "TEST-LOT-004-B", "Tie broken by quantity, then lot id (run "_i_")")
	}
	do $$$AssertEquals(result.quantityOnHand, 50)
	do $$$AssertEquals(..ReferenceNextBatch("PART004", ..#OWN, "2026-12-11", 21), "TEST-LOT-004-B", "Reference SQL agrees")
}

Method TestZeroQuantityLotIsIgnored()
{
	// Z (quantity 0) expires on 2027-01-10, before A, B and C, but has no stock.
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART004", "2026-12-11", ..#OWN)
	do $$$AssertNotEquals(result.batchId, "TEST-LOT-004-Z")
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART004", "2027-01-01", ..#OWN, 21)
	do $$$AssertEquals(result.error.code, "NO_ELIGIBLE_BATCH")
	do $$$AssertEquals(result.error.details.outOfStock, 1, "Z counted as out of stock")
	do $$$AssertEquals(result.error.details.expiringSoon, 3, "A, B and C expire within 21 days of 2027-01-01")
}

// ---------- errors ----------

Method TestUnknownItem()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("NO-SUCH-ITEM", "2026-12-11", ..#CONTEST)
	do $$$AssertEquals(result.error.code, "ITEM_NOT_FOUND")
	set result = ##class(CrunchCo.Batch.Service).NextBatch("part001", "2026-12-11", ..#CONTEST)
	do $$$AssertEquals(result.error.code, "ITEM_NOT_FOUND", "Item ids are exact (case-sensitive)")
}

Method TestInjectionAttemptIsJustAnUnknownItem()
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch("PART001' OR '1'='1", "2026-12-11", ..#CONTEST)
	do $$$AssertEquals(result.error.code, "ITEM_NOT_FOUND", "itemId is a bound parameter, never SQL text")
}

Method TestInvalidAsOf()
{
	for bad = "2026-13-01", "2026-02-30", "12/11/2026", "2026-1-5", "tomorrow" {
		set result = ##class(CrunchCo.Batch.Service).NextBatch("PART001", bad, ..#CONTEST)
		do $$$AssertEquals(result.error.code, "INVALID_AS_OF", "asOf '"_bad_"' is rejected")
	}
}

// ---------- REST ----------

Method TestRestReturnsNextBatch()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	set json = ..Http.GetJSON(..#API_"/items/PART003/next-batch", .status, .sc)
	do $$$AssertStatusOK(sc, "HTTP call succeeds")
	do $$$AssertEquals(status, 200)
	do $$$AssertEquals($select($isobject(json):json.batchId, 1:""), "TEST-LOT-003-D")
	set json = ..Http.GetJSON(..#API_"/items/PART004/next-batch?asOf=2026-12-11", .status)
	do $$$AssertEquals($select($isobject(json):json.batchId, 1:""), "TEST-LOT-004-B")
}

Method TestRestErrors()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	for case = $lb("/items/PART001/next-batch", 404, "NO_ELIGIBLE_BATCH"),
		$lb("/items/NO-SUCH-ITEM/next-batch", 404, "ITEM_NOT_FOUND"),
		$lb("/items/PART003/next-batch?asOf=2026-13-01", 400, "INVALID_AS_OF"),
		$lb("/no/such/route", 404, "ROUTE_NOT_FOUND") {
		set json = ..Http.GetJSON(..#API_$list(case, 1), .status, .sc)
		do $$$AssertEquals(status, $list(case, 2), $list(case, 1)_" returns HTTP "_$list(case, 2))
		set error = $select($isobject(json):json.error, 1:"")
		do $$$AssertEquals($select($isobject(error):error.code, 1:""), $list(case, 3), $list(case, 1)_" error code")
		do $$$AssertTrue($isobject(error) && (error.message '= ""), $list(case, 1)_" error has a message")
	}
}

Method TestRestRequiresAuthentication()
{
	set response = ..Http.Get(..#API_"/items/PART003/next-batch", 0)
	do $$$AssertEquals($select($isobject(response):response.StatusCode, 1:""), 401, "No credentials, no data")
	quit:'$isobject(response)
	do $$$AssertTrue(response.GetHeader("WWW-AUTHENTICATE") [ "Basic", "401 carries a Basic challenge so browsers ask for a login")
	do $$$AssertNotTrue(response.Data.Read(10000) [ "TEST-LOT", "No lot data in the 401 body")
}

// ---------- helpers ----------

/// Independent reference query for the FEFO rule.
ClassMethod ReferenceNextBatch(item As %String, warehouse As %String, asOf As %String, window As %Integer) As %String
{
	set sql = "SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE %EXACT(productId) = ? AND %EXACT(siteLocationId) = ? AND quantity > 0 AND DATE(expirationDate) >= ? ORDER BY DATE(expirationDate), quantity, %EXACT(uid)"
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, item, warehouse, $zdateh(asOf, 3) + window)
	quit:'rs.%Next() ""
	quit rs.%GetData(1)
}

}
