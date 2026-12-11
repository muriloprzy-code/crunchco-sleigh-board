/// The Sleigh Board web page (CrunchCo.Board.Home) and its data (CrunchCo.Board.Service, CrunchCo.Board.Data):
/// the page shows the same numbers as the Monday view, the KPIs and the supplier metrics, opens only after the
/// IRIS login, and needs no external resource.
Class CrunchCo.Test.Board Extends %UnitTest.TestCase
{

Property Board As %DynamicObject;

Method OnBeforeAllTests() As %Status
{
	set ..Board = ##class(CrunchCo.Board.Service).Board()
	quit $$$OK
}

Method TestReferenceDateAndWarehouse()
{
	do $$$AssertEquals(..Board.asOf, ##class(CrunchCo.Config).Get("ReferenceDate"), "The page shows the reference date, never the system date")
	do $$$AssertEquals(..Board.warehouse.id, ##class(CrunchCo.Config).Warehouse(), "Configured warehouse")
	do $$$AssertEquals(..Board.warehouse.name, "CrunchCo Distribution Center", "Warehouse name from SCO")
}

/// The headline starts with the first action and carries the numbers of the day.
Method TestHeadline()
{
	set first = ..Board.monday.actions.%Get(0)
	do $$$AssertTrue($find(..Board.headline, first.title) = ($length(first.title) + 1), "Headline starts with the first action: "_first.title)
	do $$$AssertTrue(..Board.headline [ "130 of 181 basket orders due by 18 Dec are ready", "Baskets of the week in the headline")
	do $$$AssertTrue(..Board.headline [ "49.8% of the stock expires within 21 days", "Near-expiry share in the headline")
}

/// The page reads the same numbers as the IRIS BI KPIs and the SCO Business KPIs.
Method TestSameNumbersAsKPIs()
{
	do $$$AssertEquals(..Board.kpis.NearExpiryStockPct.%Get(0).NearExpiryPct, 49.8, "Near expiry 49.8%")
	do $$$AssertEquals(..Board.kpis.SalesOrdersOnTimePct.%Get(0).OnTimePct, 63.2, "Sales orders on time 63.2%")
	do $$$AssertEquals($fnumber(..Board.kpis.OnTimeDelivery.%Get(0).OnTimeRate, "", 1), "82.8", "Suppliers on time 82.8%")
	do $$$AssertEquals(..Board.kpis.FreshByChristmas.%Size(), 4, "Four expiry buckets")
	do $$$AssertEquals(..Board.kpis.RevenueByProduct.%Size(), 8, "Eight gift baskets")
	do $$$AssertEquals(..Board.kpis.PackFirst.%Size(), 5, "Five lots to pack first")
	do $$$AssertEquals(..Board.monday.baskets.orders, 181, "Basket orders this week")
	do $$$AssertEquals(..Board.suppliers.%Size(), 6, "Six suppliers")
}

/// Action reasons drop the ids meant for systems; the ids stay in the action for the reference chips.
Method TestReasonsAreReadable()
{
	set iter = ..Board.monday.actions.%GetIterator()
	while iter.%GetNext(, .action) {
		do $$$AssertTrue(action.reason '[ "SCO issue", "Action "_action.rank_" reason without the SCO issue id")
		do $$$AssertNotTrue($match(action.reason, "(?s).*[0-9a-f]{8}-[0-9a-f]{4}-.*"), "Action "_action.rank_" reason without a lot id")
	}
	set first = ..Board.monday.actions.%Get(0)
	do:first.type="HUMIDITY" $$$AssertTrue(first.issueId '= "", "The humidity action keeps its SCO issue id")
}

/// The humidity chart gets the observed reading and the forecast after it, in time order.
Method TestHumiditySeries()
{
	set series = ..Board.humidity.series, observed = 0, forecast = 0, last = ""
	set iter = series.%GetIterator()
	while iter.%GetNext(, .point) {
		set:point.kind="observed" observed = observed + 1
		if point.kind = "forecast" {
			set forecast = forecast + 1
			do $$$AssertTrue(point.time ]] ..Board.humidity.state.currentTime, "Forecast "_point.time_" is after the observed reading")
		}
		do:last'="" $$$AssertTrue('(last ]] point.time), "Readings in time order")
		set last = point.time
	}
	do $$$AssertTrue(observed > 0, "Observed reading")
	do $$$AssertTrue(forecast > 0, "Forecast readings")
	do $$$AssertTrue(..Board.humidity.sensitive.%Size() > 0, "Humidity-sensitive stock listed")
}

Method TestProductsForTheLotPicker()
{
	do $$$AssertTrue(..Board.products.%Size() > 0, "Products to pick")
	set first = ..Board.products.%Get(0)
	do $$$AssertTrue((first.itemId '= "") && (first.name '= ""), "Each product has an id and a name")
}

/// The page and its data open only after the IRIS login; the data answers JSON with the board and the next lot.
Method TestPageAndDataNeedLogin()
{
	set home = ##class(CrunchCo.Board.Home).Path()
	set data = ##class(CrunchCo.Board.Home).#WEBAPP_"/CrunchCo.Board.Data.cls"
	set anonymous = ##class(CrunchCo.Test.HttpClient).%New()
	for path = home, data_"?view=board" {
		set response = anonymous.Get(path, 0)
		set body = $select($isobject(response): response.Data.Read(500000), 1: "")
		do $$$AssertTrue((body '[ "Sleigh Board</h1>") && (body '[ """headline"""), "Without login no data: "_path)
	}
	set client = ""
	do $$$AssertStatusOK(##class(CrunchCo.Test.HttpClient).Open(.client))
	set response = client.Get(home)
	do $$$AssertEquals($select($isobject(response): response.StatusCode, 1: ""), 200, "Page answers after login")
	do:$isobject(response) $$$AssertTrue(response.Data.Read(500000) [ "<h1>Sleigh Board</h1>", "The page is served")
	set board = client.GetJSON(data_"?view=board", .status)
	do $$$AssertEquals($get(status), 200, "Board data answers")
	do $$$AssertTrue($isobject(board) && (board.headline '= ""), "Board data has the headline")
	set lot = client.GetJSON(data_"?view=next&item=PART003", .status)
	do $$$AssertTrue($isobject(lot) && (lot.itemId = "PART003") && (lot.batchId '= ""), "Next lot of PART003, as the F2 API")
	set api = ##class(CrunchCo.Batch.Service).NextBatch("PART003")
	do:$isobject(lot) $$$AssertEquals(lot.batchId, api.batchId, "Same lot as the F2 service")
	do client.Close()
}

/// The logo (web/brand) is inside the page as a PNG, used in the header (88 px seal over the tabs) and as the tab icon.
Method TestLogo()
{
	set html = ##class(CrunchCo.Board.Home).Html()
	do $$$AssertTrue(html '[ "@@LOGO@@", "Logo put in place")
	do $$$AssertTrue(html [ "<img class=""logo"" src=""data:image/png;base64,", "Logo in the header")
	do $$$AssertTrue(html [ "width=""88"" height=""88""", "Logo shown at 88 px")
	do $$$AssertTrue(html [ "<link rel=""icon"" type=""image/png"" href=""data:image/png;base64,", "Logo as the tab icon")
	set png = $system.Encryption.Base64Decode($translate(##class(CrunchCo.Board.Home).XData("Logo"), $char(10)))
	do $$$AssertEquals($extract(png, 1, 8), $char(137)_"PNG"_$char(13,10,26,10), "A PNG file")
	do $$$AssertEquals($zhex($ascii(png, 17) * 16777216 + ($ascii(png, 18) * 65536) + ($ascii(png, 19) * 256) + $ascii(png, 20)), "C0", "192 pixels wide, sharp at 88 px on high-density screens")
}

/// The red number on the Today tab counts the urgent actions; clicking it opens Today and scrolls to them.
Method TestUrgentCountLeadsToTheActions()
{
	set html = ##class(CrunchCo.Board.Home).Html()
	do $$$AssertTrue(html [ "class=""count"" data-jump", "The urgent count is clickable")
	do $$$AssertTrue(html [ "function showUrgent()", "A click scrolls to the urgent actions")
	do $$$AssertTrue(html [ "'<li class=""action ' + t.cls + '"" id=""act-' + a.rank", "Each action has an anchor")
	do $$$AssertTrue(html [ ".action.flash", "The urgent actions are highlighted after the jump")
}

/// After 15 minutes without use the IRIS session ends, and the data URL answers the login page (HTML) instead of JSON.
/// Every request of the page must notice it and go back to the login, not show "could not be read".
Method TestSignedOutRequestsGoBackToLogin()
{
	set data = ##class(CrunchCo.Board.Home).#WEBAPP_"/CrunchCo.Board.Data.cls"
	set anonymous = ##class(CrunchCo.Test.HttpClient).%New()
	set response = anonymous.Get(data_"?view=next&item=PART014", 0)
	do $$$AssertTrue($isobject(response) && (response.ContentType '[ "json"), "Without a session the next-lot data is not JSON")
	set html = ##class(CrunchCo.Board.Home).Html()
	set fetches = $length(html, "fetch(DATA") - 1
	do $$$AssertTrue(fetches >= 2, "The page reads the board and the next lot")
	do $$$AssertEquals($length(html, "return readJSON(r)") - 1, fetches, "Every request goes through readJSON, which sends a signed-out page back to the login")
	do $$$AssertEquals($length(html, "r.json()") - 1, 1, "Only readJSON parses a response")
	do $$$AssertTrue(html [ "r.status === 503", "A busy IRIS (no free connection, HTTP 503) is told apart from an ended session")
}

/// A KPI that does not exist or cannot be read gives no rows, so the page shows n/a, never a made-up zero.
Method TestUnknownKPIHasNoRows()
{
	do $$$AssertEquals(##class(CrunchCo.Board.Service).KPI("NoSuchKPI").%Size(), 0, "Unknown KPI: no rows")
}

/// No external request: no CDN, font or library; everything is in the page.
Method TestNoExternalResources()
{
	set html = ##class(CrunchCo.Board.Home).Html()
	do $$$AssertTrue($length(html) > 20000, "Page with its style and script")
	do $$$AssertTrue(html '[ "http://", "No http URL")
	do $$$AssertTrue(html '[ "https://", "No https URL")
	do $$$AssertTrue(html '[ "<script src", "No external script")
	do $$$AssertTrue(html '[ "<link rel=""stylesheet""", "No external stylesheet")
	do $$$AssertTrue(html '[ ($char(10)_$char(9)), "Storage indentation removed")
}

}
