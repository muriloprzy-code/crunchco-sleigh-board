/// Sam's Monday page (CrunchCo.Monday.Page): served behind the IRIS login, the same numbers as the Monday view and
/// the dashboard KPIs, light and dark themes, no external resource.
Class CrunchCo.Test.MondayPage Extends %UnitTest.TestCase
{

Property Html As %String(MAXLEN = "");

Method OnBeforeAllTests() As %Status
{
	set client = ""
	set sc = ##class(CrunchCo.Test.HttpClient).Open(.client)
	quit:$$$ISERR(sc) sc
	set response = client.Get(##class(CrunchCo.Monday.Page).Path(), 1, .sc)
	set:$isobject(response)&&(response.StatusCode = 200) ..Html = response.Data.Read(3000000)
	do client.Close()
	quit $$$OK
}

Method TestPageOpensAfterLogin()
{
	do $$$AssertTrue(..Html [ "<title>Sleigh Board | Sam's Monday</title>", "Page opens for a logged in user")
	do $$$AssertTrue(..Html [ "Do first today", "Page shows the to-do")
}

Method TestPageNeedsLogin()
{
	set client = ##class(CrunchCo.Test.HttpClient).%New()
	set response = client.Get(##class(CrunchCo.Monday.Page).Path(), 0)
	set body = $select($isobject(response): response.Data.Read(3000000), 1: "")
	do $$$AssertTrue(body '[ "Do first today", "Without login the page shows no data")
}

Method TestToDoMatchesMondayView()
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	set iter = view.actions.%GetIterator(), n = 0
	while iter.%GetNext(, .action) {
		set n = n + 1
		do $$$AssertTrue(..Html [ ("<strong>"_$zconvert(action.title, "O", "HTML")_"</strong>"), "Action "_action.rank_" on the page: "_action.title)
	}
	do $$$AssertTrue(n > 0, "The Monday view has actions")
	set first = view.actions.%Get(0)
	do $$$AssertTrue($find(..Html, "<span class=""rank"">1</span>") < $find(..Html, $zconvert(first.title, "O", "HTML")), "Ranked first action comes first")
}

Method TestTilesMatchKPIs()
{
	// The tiles show what the dashboard KPIs compute (loaded the way the dashboard loads them).
	set h = ..KPI("WarehouseHumidity", $lb("CurrentHumidity", "ForecastMax"))
	do $$$AssertTrue(..Html [ (">"_$list(h, 1)_"%<"), "Humidity now: "_$list(h, 1)_"%")
	do $$$AssertTrue(..Html [ ("48 h peak "_$list(h, 2)_"%"), "Humidity peak: "_$list(h, 2)_"%")
	set e = ..KPI("NearExpiryStockPct", $lb("NearExpiryPct"))
	do $$$AssertTrue(..Html [ (">"_$fnumber($list(e, 1), ",", 1)_"%<"), "Near expiry: "_$list(e, 1)_"%")
	set s = ..KPI("SalesOrdersOnTimePct", $lb("OnTimePct"))
	do $$$AssertTrue(..Html [ (">"_$fnumber($list(s, 1), ",", 1)_"%<"), "Sales orders on time: "_$list(s, 1)_"%")
	set d = ..KPI("OnTimeDelivery", $lb("OnTimeRate"))
	do $$$AssertTrue(..Html [ (">"_$fnumber($list(d, 1), ",", 1)_"%<"), "Suppliers on time: "_$list(d, 1)_"%")
	set b = ##class(CrunchCo.Monday.Service).Monday().baskets
	do $$$AssertTrue(..Html [ (">"_$fnumber(b.orders, ",")_"<"), "Basket orders this week: "_b.orders)
	// Contest data at 2026-12-11 (README demo): the numbers Sam sees.
	for value = ">74%<", "48 h peak 83%", ">49.8%<", ">63.2%<", ">82.8%<", ">181<" {
		do $$$AssertTrue(..Html [ value, "Contest data on the page: "_value)
	}
	do $$$AssertTrue(..Html '[ "NO DATA", "Every tile has data")
}

/// One KPI row through %GetKPIValueArray, as the dashboard widgets load it.
Method KPI(name As %String, props As %List) As %List
{
	set class = ##class(%DeepSee.Utils).%GetKPIClass(name)
	quit:class="" ""
	do $$$AssertStatusOK($classmethod(class, "%GetKPIValueArray", name, .values, props), name_" computes")
	quit $get(values(1))
}

Method TestStatusIsWrittenOut()
{
	// Colors are never the only signal: every tile and supplier row writes its status.
	set h = ##class(CrunchCo.Monday.Page).Row("WarehouseHumidity", $lb("Status"))
	do $$$AssertTrue(..Html [ ("<span class=""badge"">"_$list(h, 1)_"</span>"), "Humidity status written: "_$list(h, 1))
}

Method TestListsAndChartsShown()
{
	for heading = "Call these suppliers", "Use it or lose it", "Naughty or nice", "Pack first", "Fresh by Christmas", "Revenue by gift basket" {
		do $$$AssertTrue(..Html [ ("<h2>"_heading_"</h2>"), "Section "_heading)
	}
	set view = ##class(CrunchCo.Monday.Service).Monday()
	set call = view.calls.%Get(0)
	do:$isobject(call) $$$AssertTrue(..Html [ $zconvert(call.name, "O", "HTML"), "Most urgent supplier to call: "_call.name)
	do $$$AssertEquals($length(..Html, "<li><span class=""label"">") - 1, 4 + 8, "Four expiry buckets and eight gift baskets as bars")
}

Method TestThemesAndLinks()
{
	do $$$AssertTrue(..Html [ "[data-theme=dark]", "Dark theme style")
	do $$$AssertTrue(..Html [ "id=""theme""", "Theme switch button")
	do $$$AssertTrue(..Html [ "prefers-color-scheme", "Follows the system theme the first time")
	do $$$AssertTrue(..Html [ ("href="""_$zconvert(##class(CrunchCo.Dashboard.SleighBoard).ViewerPath(), "O", "HTML")_""""), "Links to the IRIS BI dashboard")
	do $$$AssertTrue(..Html [ "href=""/crunchco/api/v1/docs""", "Links to the API docs")
}

Method TestNoExternalResources()
{
	do $$$AssertTrue(..Html '[ "http://", "No absolute http URL")
	do $$$AssertTrue(..Html '[ "https://", "No absolute https URL")
	do $$$AssertTrue(..Html '[ "<script src", "No external script")
	do $$$AssertTrue(..Html '[ "<link", "No external style sheet or font")
}

}
