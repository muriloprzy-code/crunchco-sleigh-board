/// The Sleigh Board cards (CrunchCo.Dashboard.Card, drawn in the dashboard by CrunchCo.Dashboard.CardPortlet):
/// every card shows what its KPI computes, writes its status out, and needs no external resource.
Class CrunchCo.Test.Cards Extends %UnitTest.TestCase
{

/// The twelve KPIs drawn as cards, in dashboard order.
Parameter CARDS = "MondayToDo,WarehouseHumidity,BasketsShip,NearExpiryStockPct,SalesOrdersOnTimePct,OnTimeDelivery,CallList,UseOrLose,PackFirst,WorstSuppliers,FreshByChristmas,RevenueByProduct";

Property Viewer As %String(MAXLEN = "");

Method OnBeforeAllTests() As %Status
{
	set client = ""
	set sc = ##class(CrunchCo.Test.HttpClient).Open(.client)
	quit:$$$ISERR(sc) sc
	set response = client.Get(##class(CrunchCo.Dashboard.SleighBoard).ViewerPath(), 1, .sc)
	set:$isobject(response)&&(response.StatusCode = 200) ..Viewer = response.Data.Read(5000000)
	do client.Close()
	quit $$$OK
}

Method Card(kpi As %String) As %String
{
	quit ##class(CrunchCo.Dashboard.Card).Html(kpi)
}

Method TestEveryCardDraws()
{
	for i = 1:1:$length(..#CARDS, ",") {
		set kpi = $piece(..#CARDS, ",", i), html = ..Card(kpi)
		do $$$AssertTrue(html [ "class=""sb-card", kpi_" draws a card")
		do $$$AssertTrue(html '[ "NO DATA", kpi_" has data")
	}
}

Method TestToDoMatchesMondayView()
{
	set html = ..Card("MondayToDo")
	set view = ##class(CrunchCo.Monday.Service).Monday()
	set iter = view.actions.%GetIterator(), n = 0
	while iter.%GetNext(, .action) {
		set n = n + 1
		do $$$AssertTrue(html [ ("<strong>"_$zconvert(action.title, "O", "HTML")_"</strong>"), "Action "_action.rank_" on the card: "_action.title)
	}
	do $$$AssertTrue(n > 0, "The Monday view has actions")
	set first = view.actions.%Get(0)
	do $$$AssertTrue($find(html, "<span class=""rank"">1</span>") < $find(html, $zconvert(first.title, "O", "HTML")), "Ranked first action comes first")
	do $$$AssertTrue($find(html, "<div class=""lead") < $find(html, $zconvert(first.title, "O", "HTML")), "The first action is the headline")
	do $$$AssertTrue($find(html, "Do first") > 0, "The headline says what to do first")
	do $$$AssertTrue(html [ ("Reference date <span class=""num"">"_$zdate(##class(CrunchCo.Config).ReferenceDate(), 3)_"<"), "The to-do names the reference date")
}

Method TestTilesMatchKPIs()
{
	// The tiles show what the KPIs compute, loaded the way a dashboard widget loads them.
	set h = ..KPI("WarehouseHumidity", $lb("CurrentHumidity", "ForecastMax"))
	do $$$AssertTrue(..Card("WarehouseHumidity") [ (">"_$list(h, 1)_"%<"), "Humidity now: "_$list(h, 1)_"%")
	do $$$AssertTrue(..Card("WarehouseHumidity") [ ("48 h peak "_$list(h, 2)_"%"), "Humidity peak: "_$list(h, 2)_"%")
	set e = ..KPI("NearExpiryStockPct", $lb("NearExpiryPct"))
	do $$$AssertTrue(..Card("NearExpiryStockPct") [ (">"_$fnumber($list(e, 1), ",", 1)_"%<"), "Near expiry: "_$list(e, 1)_"%")
	set s = ..KPI("SalesOrdersOnTimePct", $lb("OnTimePct"))
	do $$$AssertTrue(..Card("SalesOrdersOnTimePct") [ (">"_$fnumber($list(s, 1), ",", 1)_"%<"), "Sales orders on time: "_$list(s, 1)_"%")
	set d = ..KPI("OnTimeDelivery", $lb("OnTimeRate"))
	do $$$AssertTrue(..Card("OnTimeDelivery") [ (">"_$fnumber($list(d, 1), ",", 1)_"%<"), "Suppliers on time: "_$list(d, 1)_"%")
	set b = ..KPI("BasketsShip", $lb("Orders"))
	do $$$AssertTrue(..Card("BasketsShip") [ (">"_$fnumber($list(b, 1), ",")_"<"), "Basket orders this week: "_$list(b, 1))
	// Contest data at 2026-12-11 (README demo): the numbers Sam sees.
	set all = ""
	for i = 1:1:$length(..#CARDS, ",") { set all = all_..Card($piece(..#CARDS, ",", i)) }
	for value = ">74%<", "48 h peak 83%", ">49.8%<", ">63.2%<", ">82.8%<", ">181<" {
		do $$$AssertTrue(all [ value, "Contest data on the cards: "_value)
	}
}

Method TestStatusIsWrittenOut()
{
	// F4.7: colors are never the only signal; every tile and supplier row writes its status.
	for kpi = "WarehouseHumidity", "BasketsShip", "NearExpiryStockPct", "SalesOrdersOnTimePct", "OnTimeDelivery" {
		set status = $listget(..KPI(kpi, $lb("Status")), 1)
		do $$$AssertTrue(..Card(kpi) [ ("<span class=""badge"">"_status_"</span>"), kpi_" status written: "_status)
	}
	do $$$AssertTrue(..Card("WorstSuppliers") [ "<span class=""pill crit"">CRITICAL</span>", "Supplier rows write their status")
}

Method TestListsShowTheirRows()
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	set call = view.calls.%Get(0)
	do:$isobject(call) $$$AssertTrue(..Card("CallList") [ $zconvert(call.name, "O", "HTML"), "Most urgent supplier to call: "_call.name)
	set lot = view.useOrLose.%Get(0)
	do:$isobject(lot) $$$AssertTrue(..Card("UseOrLose") [ $zconvert(lot.name, "O", "HTML"), "First use it or lose it product: "_lot.name)
	do $$$AssertEquals($length(..Card("WorstSuppliers"), "<tr><td class=""name""") - 1, 5, "Naughty or Nice lists five suppliers")
	set pack = ..KPI("PackFirst", $lb("Lot"))
	do $$$AssertTrue(..Card("PackFirst") [ $list(pack, 1), "Pack first shows the next lot")
}

/// Fresh by Christmas is one stacked bar of the expiry buckets, red (expired) to green (fresh), with a legend of
/// units and shares; Revenue is one labelled bar per basket, widths relative to the largest.
Method TestChartsShowEveryBar()
{
	set fresh = ..Card("FreshByChristmas"), revenue = ..Card("RevenueByProduct")
	do $$$AssertEquals($length(fresh, "<span class=""seg b") - 1, 4, "Four expiry segments in one bar")
	do $$$AssertEquals($length(fresh, "<li><span class=""dot") - 1, 4, "Four legend rows")
	do $$$AssertEquals($length(revenue, "<li><span class=""label""") - 1, 8, "Eight gift baskets")
	for bucket = "Expired", "Under 21 days", "21 to 45 days", "Over 45 days" {
		do $$$AssertTrue(fresh [ (">"_bucket_"</span>"), "Bucket "_bucket_" labelled")
	}
	do $$$AssertTrue(fresh [ ">61,189<", "Under 21 days: 61,189 units")
	do $$$AssertTrue(fresh [ ">49.8%<", "Under 21 days: 49.8% of the stock, as the near-expiry tile")
	do $$$AssertTrue(fresh [ ">122,783 units in stock<", "Total stock")
	do $$$AssertTrue((fresh [ "seg b1") && (fresh [ "seg b4"), "Buckets colored from expired to fresh")
	do $$$AssertTrue(revenue [ "width:100.0%", "The largest basket fills the bar")
	do $$$AssertTrue(revenue [ ">$79,641<", "Revenue of the first basket in dollars")
}

/// Each list row is one line, so five rows fit a card on a laptop screen.
Method TestListRowsAreOneLine()
{
	for kpi = "CallList", "UseOrLose", "PackFirst", "WorstSuppliers" {
		do $$$AssertTrue(..Card(kpi) '[ "<small>", kpi_" rows have no second line")
	}
}

/// Ids meant for systems (SCO issue ids, lot ids) are not shown as text; they stay in the tooltips.
Method TestNoIdsShown()
{
	set text = ""
	for kpi = "MondayToDo", "UseOrLose", "PackFirst" {
		set html = ..Card(kpi), shown = ""
		// Keep only the text between tags, outside attributes.
		for i = 2:1:$length(html, ">") { set shown = shown_$piece($piece(html, ">", i), "<", 1) }
		do $$$AssertNotTrue($match(shown, "(?s).*[0-9a-f]{8}-[0-9a-f]{4}-.*"), kpi_" shows no lot id")
		do $$$AssertTrue(shown '[ "SCO issue", kpi_" shows no SCO issue id")
	}
	set todo = ..Card("MondayToDo")
	do $$$AssertTrue((todo [ "title=""Warehouse humidity") && (todo [ "SCO issue"), "The full reason is in the to-do tooltip")
	do $$$AssertTrue(..Card("PackFirst") [ ", lot ", "Pack first keeps the lot in the row tooltip")
}

/// The two on-time rates show a meter: the rate as a bar, the target as a mark.
Method TestRatesShowTarget()
{
	for kpi = "OnTimeDelivery", "SalesOrdersOnTimePct" {
		set html = ..Card(kpi), target = $listget(..KPI(kpi, $lb("Target")), 1)
		do $$$AssertTrue(html [ "<div class=""meter""", kpi_" has a meter")
		do $$$AssertTrue(html [ ("class=""mark"" style=""left:"_$justify(target, 0, 1)_"%"""), kpi_" target mark at "_target_"%")
	}
}

Method TestUnavailableKPIShowsNoData()
{
	set html = ..Card("NoSuchKPI")
	do $$$AssertTrue(html [ "NO DATA", "A KPI that cannot be read shows NO DATA, never a made-up zero")
	do $$$AssertTrue(html '[ "<script", "No script in a card")
}

Method TestNoExternalResources()
{
	set all = ##class(CrunchCo.Dashboard.CardPortlet).Style()
	for i = 1:1:$length(..#CARDS, ",") { set all = all_..Card($piece(..#CARDS, ",", i)) }
	do $$$AssertTrue($length(all) > 1000, "Cards and style drawn")
	do $$$AssertTrue(all '[ "http://", "No absolute http URL")
	do $$$AssertTrue(all '[ "https://", "No absolute https URL")
	do $$$AssertTrue(all '[ "<script", "No script")
	do $$$AssertTrue(all '[ "<link", "No external style sheet or font")
}

/// The dashboard viewer draws the cards inside the IRIS BI widgets, behind the IRIS login.
Method TestDashboardShowsTheCards()
{
	do $$$AssertTrue(..Viewer [ "Sleigh Board", "Dashboard opens for a logged in user")
	do $$$AssertTrue(..Viewer [ "class=""sb-card sb-todo""", "The to-do card is drawn in the dashboard")
	do $$$AssertTrue(..Viewer [ ">74%<", "The humidity tile is drawn in the dashboard")
	set client = ##class(CrunchCo.Test.HttpClient).%New()
	set response = client.Get(##class(CrunchCo.Dashboard.SleighBoard).ViewerPath(), 0)
	set body = $select($isobject(response): response.Data.Read(5000000), 1: "")
	do $$$AssertTrue(body '[ "sb-todo", "Without login the dashboard shows no data")
}

/// The browser needs the script IRIS generates for the card portlet (Zen writes it to the namespace's default
/// web application folder); without it the dashboard stops with "Zen class not found".
Method TestCardScriptServed()
{
	set client = ""
	do $$$AssertStatusOK(##class(CrunchCo.Test.HttpClient).Open(.client))
	set response = client.Get(##class(CrunchCo.Dashboard.SleighBoard).#WEBAPP_"/CrunchCo_Dashboard.js")
	do $$$AssertEquals($select($isobject(response): response.StatusCode, 1: ""), 200, "CrunchCo_Dashboard.js is served by the dashboard application")
	do:$isobject(response) $$$AssertTrue(response.Data.Read(500000) [ "CrunchCo_Dashboard_CardPortlet", "It defines the card portlet")
	do client.Close()
}

/// One KPI row through %GetKPIValueArray, as the dashboard widgets load it.
Method KPI(name As %String, props As %List) As %List
{
	set class = ##class(%DeepSee.Utils).%GetKPIClass(name)
	quit:class="" ""
	do $$$AssertStatusOK($classmethod(class, "%GetKPIValueArray", name, .values, props), name_" computes")
	quit $get(values(1))
}

}
