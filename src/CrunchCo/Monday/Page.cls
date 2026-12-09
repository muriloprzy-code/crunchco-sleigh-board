/// Sam's Monday page: the Monday decisions (F5) and the warehouse status (F4) on one modern, readable page, with a
/// light and a dark theme. IRIS builds the page on the server: the to-do, the baskets, the call list and use it or
/// lose it come from CrunchCo.Monday.Service (the same view as GET /monday), every other number from the same IRIS BI
/// KPIs as the Sleigh Board dashboard, so the page and the dashboard always agree. Served by the dashboard web
/// application (/csp/sleighboard), behind the same IRIS login; the short link index.html opens it.
/// Plain HTML and CSS; the only script switches the theme. No external file, font or library.
Class CrunchCo.Monday.Page Extends %CSP.Page
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "text/html";

/// Path of the page in the dashboard web application.
ClassMethod Path() As %String
{
	quit ##class(CrunchCo.Dashboard.SleighBoard).#WEBAPP_"/CrunchCo.Monday.Page.cls"
}

ClassMethod OnPage() As %Status
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	write "<!DOCTYPE html>", !, "<html lang=""en""><head><meta charset=""utf-8"">"
	write "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">"
	write "<title>Sleigh Board | Sam's Monday</title>"
	write "<script>(function(){var t=localStorage.getItem('sb-theme');if(!t){t=matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light';}document.documentElement.setAttribute('data-theme',t);})();</script>"
	write "<style>", ..Style(), "</style></head><body>", !
	do ..Header(view)
	write "<main>"
	if view.%IsDefined("error") {
		write "<section class=""card error""><h2>The Monday view is not available</h2><p>", ..H(view.error.code), ": ", ..H(view.error.message), "</p></section>"
	} else {
		do ..ToDo(view)
		do ..Tiles(view)
		write "<div class=""grid two"">"
		do ..CallList(view)
		do ..UseOrLose(view)
		write "</div><div class=""grid two"">"
		do ..Suppliers()
		do ..PackFirst()
		write "</div><div class=""grid two"">"
		do ..FreshChart()
		do ..RevenueChart()
		write "</div>"
	}
	write "</main>"
	do ..Footer()
	write "<script>document.getElementById('theme').addEventListener('click',function(){var r=document.documentElement;var t=r.getAttribute('data-theme')==='dark'?'light':'dark';r.setAttribute('data-theme',t);localStorage.setItem('sb-theme',t);});</script>"
	write "</body></html>", !
	quit $$$OK
}

ClassMethod Header(view As %DynamicObject) [ Private ]
{
	set ref = ##class(CrunchCo.Config).Get("ReferenceDate")
	set day = $zdateh(ref, 3, , , , , , , "")
	set when = $select(day = "": ref, 1: $zdate(day, 11)_" "_$zdate(day, 2))
	write "<header><div class=""brand""><span class=""logo"" aria-hidden=""true"">&#10052;</span><div>"
	write "<h1>Sleigh Board</h1><p class=""sub"">Sam's Monday at CrunchCo Distribution &middot; data as of ", ..H(when)
	write " &middot; warehouse ", ..H(##class(CrunchCo.Config).Warehouse()), "</p></div></div>"
	write "<nav><a class=""button"" href=""", ..H(##class(CrunchCo.Dashboard.SleighBoard).ViewerPath()), """>IRIS BI dashboard</a>"
	write "<a class=""button"" href=""/crunchco/api/v1/docs"">API docs</a>"
	write "<button id=""theme"" class=""button"" type=""button"" aria-label=""Switch light or dark theme"">"
	write "<span class=""to-dark"">&#9790; Dark</span><span class=""to-light"">&#9728; Light</span></button></nav></header>", !
}

ClassMethod ToDo(view As %DynamicObject) [ Private ]
{
	write "<section class=""card todo""><h2>Do first today</h2><ol class=""actions"">"
	set iter = view.actions.%GetIterator()
	while iter.%GetNext(, .action) {
		write "<li class=""action ", $zconvert(action.type, "L"), """><span class=""rank"">", action.rank, "</span><div>"
		write "<strong>", ..H(action.title), "</strong><p>", ..H(action.detail), "</p></div>"
		write "<span class=""tag"">", ..H($replace(action.type, "_", " ")), "</span></li>"
	}
	write "</ol></section>", !
}

ClassMethod Tiles(view As %DynamicObject) [ Private ]
{
	write "<section class=""tiles"">"
	set h = ..Row("WarehouseHumidity", $lb("CurrentHumidity", "ForecastMax", "Threshold", "Status", "DataStatus"))
	do ..Tile("Warehouse humidity", $listget(h, 1)_"%", "48 h peak "_$listget(h, 2)_"%, alert at "_$listget(h, 3)_"% ("_$zconvert($listget(h, 5), "L")_" data)", $listget(h, 4))
	set b = view.baskets
	do ..Tile("Baskets due this week", $fnumber(b.orders, ","), "orders: "_$fnumber(b.ordersReady, ",")_" ready, "_$fnumber(b.ordersWaiting, ",")_" waiting on trucks, "_$fnumber(b.ordersAtRisk, ",")_" at risk", b.status)
	set e = ..Row("NearExpiryStockPct", $lb("NearExpiryPct", "NearExpiryQuantity", "TotalQuantity", "Status"))
	do ..Tile("Stock near expiry", $fnumber($listget(e, 1), ",", 1)_"%", $fnumber($listget(e, 2), ",")_" of "_$fnumber($listget(e, 3), ",")_" units expire within 21 days", $listget(e, 4))
	set s = ..Row("SalesOrdersOnTimePct", $lb("OnTimePct", "LateSalesOrders", "TotalDue", "Target", "Status"))
	do ..Tile("Sales orders on time", $fnumber($listget(s, 1), ",", 1)_"%", $fnumber($listget(s, 2), ",")_" late of "_$fnumber($listget(s, 3), ",")_" due; target "_$listget(s, 4)_"%", $listget(s, 5))
	set d = ..Row("OnTimeDelivery", $lb("OnTimeRate", "OnTimeDeliveries", "TotalDeliveries", "Target", "Status"))
	do ..Tile("Suppliers on time", $fnumber($listget(d, 1), ",", 1)_"%", $fnumber($listget(d, 2), ",")_" of "_$fnumber($listget(d, 3), ",")_" deliveries; target "_$listget(d, 4)_"%", $listget(d, 5))
	write "</section>", !
}

/// One status tile. A KPI that cannot be computed shows NO DATA, never a made-up zero.
ClassMethod Tile(title As %String, value As %String, detail As %String, status As %String) [ Private ]
{
	set:status="" value = "n/a", detail = "Not available right now", status = "NO DATA"
	write "<article class=""tile ", ..StatusClass(status), """><h3>", ..H(title), "</h3>"
	write "<p class=""value"">", ..H(value), "</p><p class=""detail"">", ..H(detail), "</p>"
	write "<span class=""badge"">", ..H(status), "</span></article>"
}

ClassMethod CallList(view As %DynamicObject) [ Private ]
{
	write "<section class=""card""><h2>Call these suppliers</h2><p class=""hint"">Trucks past their ETA, most urgent first</p>"
	write "<table><thead><tr><th>Supplier</th><th class=""n"">Late trucks</th><th class=""n"">Late units</th><th class=""n"">Days late</th><th class=""n"">Baskets waiting</th></tr></thead><tbody>"
	set iter = view.calls.%GetIterator(), n = 0
	while iter.%GetNext(, .call) {
		quit:n>=5
		set n = n + 1
		write "<tr><td>", ..H(call.name), "<small>", ..H(call.waitingFor), "</small></td><td class=""n"">", call.lateShipments, "</td>"
		write "<td class=""n"">", $fnumber(call.lateShipmentUnits, ","), "</td><td class=""n"">", call.daysLate, "</td><td class=""n"">", $fnumber(call.basketsWaiting, ","), "</td></tr>"
	}
	write:n=0 "<tr><td colspan=""5"">No truck is late.</td></tr>"
	write "</tbody></table></section>", !
}

ClassMethod UseOrLose(view As %DynamicObject) [ Private ]
{
	write "<section class=""card""><h2>Use it or lose it</h2><p class=""hint"">Stock the demand plan will not use before its last shipping day</p>"
	write "<table><thead><tr><th>Product</th><th class=""n"">Units at risk</th><th>Use by</th></tr></thead><tbody>"
	set iter = view.useOrLose.%GetIterator(), n = 0
	while iter.%GetNext(, .lot) {
		quit:n>=5
		set n = n + 1
		write "<tr><td>", ..H(lot.name), "<small>lot ", ..H(lot.lotId), "</small></td><td class=""n"">", $fnumber(lot.units, ","), "</td><td>", ..H(lot.useBy), "</td></tr>"
	}
	write:n=0 "<tr><td colspan=""3"">Nothing at risk.</td></tr>"
	write "</tbody></table></section>", !
}

ClassMethod Suppliers() [ Private ]
{
	write "<section class=""card""><h2>Naughty or nice</h2><p class=""hint"">The five suppliers with the worst on-time rate</p>"
	write "<table><thead><tr><th>Supplier</th><th class=""n"">On time</th><th class=""n"">Avg delay</th><th>Status</th></tr></thead><tbody>"
	do ..Series("WorstSuppliers", .rows)
	for i = 1:1:$get(rows) {
		write "<tr><td>", ..H(rows(i)), "</td><td class=""n"">", $fnumber(rows(i, "OnTimeRate"), ",", 1), "%</td>"
		write "<td class=""n"">", $fnumber(rows(i, "AvgDelayDays"), ",", 1), " d</td><td><span class=""pill ", ..StatusClass(rows(i, "Status")), """>", ..H(rows(i, "Status")), "</span></td></tr>"
	}
	write "</tbody></table></section>", !
}

ClassMethod PackFirst() [ Private ]
{
	write "<section class=""card""><h2>Pack first</h2><p class=""hint"">The lot to ship next for the products closest to expiry</p>"
	write "<table><thead><tr><th>Product</th><th>Expires</th><th class=""n"">Days left</th><th class=""n"">Units</th></tr></thead><tbody>"
	do ..Series("PackFirst", .rows)
	for i = 1:1:$get(rows) {
		write "<tr><td>", ..H(rows(i)), "<small>lot ", ..H(rows(i, "Lot")), "</small></td><td>", ..H(rows(i, "Expires")), "</td>"
		write "<td class=""n"">", rows(i, "DaysLeft"), "</td><td class=""n"">", $fnumber(rows(i, "Quantity"), ","), "</td></tr>"
	}
	write "</tbody></table></section>", !
}

ClassMethod FreshChart() [ Private ]
{
	write "<section class=""card""><h2>Fresh by Christmas</h2><p class=""hint"">Units in stock by days left before expiry</p>"
	do ..Series("FreshByChristmas", .rows)
	do ..Bars(.rows, "Quantity", "", "bucket")
	write "</section>", !
}

ClassMethod RevenueChart() [ Private ]
{
	write "<section class=""card""><h2>Revenue by gift basket</h2><p class=""hint"">Sales order value per product (USD)</p>"
	do ..Series("RevenueByProduct", .rows)
	do ..Bars(.rows, "Revenue", "$", "")
	write "</section>", !
}

/// Horizontal bars, widths relative to the largest value.
ClassMethod Bars(ByRef rows, prop As %String, prefix As %String, kind As %String) [ Private ]
{
	set max = 0
	for i = 1:1:$get(rows) { set:(rows(i, prop) > max) max = rows(i, prop) }
	write "<ul class=""bars"">"
	for i = 1:1:$get(rows) {
		set pct = $select(max > 0: $justify(rows(i, prop) / max * 100, 0, 1), 1: 0)
		set class = $select(kind = "bucket": "b"_i, 1: "")
		write "<li><span class=""label"">", ..H(rows(i)), "</span><span class=""track""><span class=""fill ", class, """ style=""width:", pct, "%""></span></span>"
		write "<span class=""amount"">", prefix, $fnumber(rows(i, prop), ",", 0), "</span></li>"
	}
	write "</ul>"
}

ClassMethod Footer() [ Private ]
{
	write "<footer>Data: InterSystems Supply Chain Orchestrator, namespace ", $namespace, ". The same numbers as the "
	write "<a href=""", ..H(##class(CrunchCo.Dashboard.SleighBoard).ViewerPath()), """>Sleigh Board dashboard</a> (IRIS BI) "
	write "and <a href=""/crunchco/api/v1/docs"">GET /monday</a>.</footer>", !
}

/// First row of a KPI, for the given properties.
ClassMethod Row(name As %String, props As %List) As %List
{
	do ..Series(name, .rows)
	set row = ""
	for i = 1:1:$listlength(props) { set row = row_$lb($get(rows(1, $list(props, i)))) }
	quit row
}

/// All rows of a KPI, the way a dashboard loads it: rows = count, rows(n) = series name, rows(n, property) = value.
ClassMethod Series(name As %String, Output rows) [ Private ]
{
	kill rows
	set rows = 0
	set class = ##class(%DeepSee.Utils).%GetKPIClass(name)
	quit:class=""
	set kpi = $classmethod(class, "%New")
	quit:$$$ISERR(kpi.%OnLoadKPI())
	set rows = kpi.%seriesCount
	for i = 1:1:rows {
		set rows(i) = $get(kpi.%seriesNames(i))
		set prop = ""
		for {
			set prop = $order(kpi.%data(i, prop), 1, value)
			quit:prop=""
			set rows(i, prop) = value
		}
	}
}

ClassMethod StatusClass(status As %String) As %String [ Private ]
{
	quit $case(status, "OK": "ok", "WARNING": "warn", "CRITICAL": "crit", : "none")
}

/// HTML escape.
ClassMethod H(text As %String) As %String [ CodeMode = expression, Private ]
{
$zconvert(text, "O", "HTML")
}

/// The style sheet (XData Style).
ClassMethod Style() As %String [ Private ]
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId($classname()_"||Style")
	quit:'$isobject(xdata) ""
	set css = ""
	while 'xdata.Data.AtEnd { set css = css_$zstrip(xdata.Data.ReadLine(), "<>W") }
	quit css
}

XData Style [ MimeType = text/css ]
{
:root{--bg:#F6F4EE;--card:#FFFFFF;--ink:#1D2B24;--muted:#5D6B63;--line:#E4E0D5;--brand:#14452F;--gold:#C9A227;
--ok:#2E7D4F;--ok-bg:#E3F1E8;--warn:#9A6700;--warn-bg:#FFF4D6;--crit:#B3261E;--crit-bg:#FCE4E2;--none:#6B7280;--none-bg:#EEF0F2;
--bar:#14452F;--shadow:0 1px 2px rgba(0,0,0,.06),0 4px 16px rgba(0,0,0,.05);color-scheme:light}
[data-theme=dark]{--bg:#0F1712;--card:#18231D;--ink:#E8EFEA;--muted:#9DB0A4;--line:#2A3A31;--brand:#7FD1A0;--gold:#E2C15A;
--ok:#7FD1A0;--ok-bg:#1D3A2A;--warn:#F2C14E;--warn-bg:#3A3118;--crit:#FF8A80;--crit-bg:#41201E;--none:#A0A7B0;--none-bg:#262D33;
--bar:#7FD1A0;--shadow:none;color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:15px/1.45 system-ui,-apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif}
header{display:flex;flex-wrap:wrap;gap:16px;align-items:center;justify-content:space-between;padding:18px 28px;background:var(--card);border-bottom:3px solid var(--gold)}
.brand{display:flex;gap:14px;align-items:center}.logo{font-size:34px;color:var(--brand)}
h1{margin:0;font-size:24px;color:var(--brand);letter-spacing:.2px}.sub{margin:2px 0 0;color:var(--muted);font-size:14px}
nav{display:flex;gap:8px;flex-wrap:wrap}
.button{display:inline-block;padding:8px 14px;border-radius:999px;border:1px solid var(--line);background:var(--bg);color:var(--ink);font:inherit;font-size:14px;text-decoration:none;cursor:pointer}
.button:hover{border-color:var(--brand);color:var(--brand)}
[data-theme=dark] .to-dark,[data-theme=light] .to-light{display:none}
main{max-width:1320px;margin:0 auto;padding:24px 28px;display:flex;flex-direction:column;gap:20px}
.card{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:20px 22px;box-shadow:var(--shadow)}
h2{margin:0 0 4px;font-size:18px}.hint{margin:0 0 12px;color:var(--muted);font-size:13px}
.actions{list-style:none;margin:12px 0 0;padding:0;display:grid;gap:10px}
.action{display:grid;grid-template-columns:40px 1fr auto;gap:14px;align-items:center;padding:12px 14px;border-radius:12px;background:var(--bg);border-left:5px solid var(--gold)}
.action.humidity,.action.shortage{border-left-color:var(--crit)}.action.call{border-left-color:var(--warn)}.action.use_or_lose,.action.reorder{border-left-color:var(--brand)}
.action p{margin:2px 0 0;color:var(--muted);font-size:14px}
.rank{width:34px;height:34px;border-radius:50%;display:grid;place-items:center;background:var(--brand);color:var(--card);font-weight:700}
.tag{font-size:12px;text-transform:uppercase;letter-spacing:.6px;color:var(--muted);white-space:nowrap}
.tiles{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:16px}
.tile{position:relative;background:var(--card);border:1px solid var(--line);border-top:5px solid var(--none);border-radius:16px;padding:16px 18px;box-shadow:var(--shadow)}
.tile h3{margin:0;font-size:14px;color:var(--muted);font-weight:600}.tile .value{margin:6px 0 2px;font-size:34px;font-weight:700}
.tile .detail{margin:0;font-size:13px;color:var(--muted)}
.badge,.pill{display:inline-block;margin-top:10px;padding:2px 10px;border-radius:999px;font-size:12px;font-weight:700;letter-spacing:.5px}
.pill{margin:0}
.ok{border-top-color:var(--ok)}.ok .badge,.pill.ok{background:var(--ok-bg);color:var(--ok)}
.warn{border-top-color:var(--warn)}.warn .badge,.pill.warn{background:var(--warn-bg);color:var(--warn)}
.crit{border-top-color:var(--crit)}.crit .badge,.pill.crit{background:var(--crit-bg);color:var(--crit)}
.none .badge,.pill.none{background:var(--none-bg);color:var(--none)}
.grid.two{display:grid;grid-template-columns:repeat(auto-fit,minmax(420px,1fr));gap:20px}
table{width:100%;border-collapse:collapse;font-size:14px}
th{text-align:left;font-size:12px;text-transform:uppercase;letter-spacing:.5px;color:var(--muted);font-weight:600;padding:8px 6px;border-bottom:1px solid var(--line)}
td{padding:10px 6px;border-bottom:1px solid var(--line);vertical-align:top}tr:last-child td{border-bottom:0}
td small{display:block;color:var(--muted);font-size:12px}.n{text-align:right;font-variant-numeric:tabular-nums}
.bars{list-style:none;margin:8px 0 0;padding:0;display:grid;gap:10px}
.bars li{display:grid;grid-template-columns:minmax(120px,190px) 1fr 90px;gap:10px;align-items:center;font-size:14px}
.track{height:14px;background:var(--bg);border-radius:999px;overflow:hidden}.fill{display:block;height:100%;background:var(--bar);border-radius:999px}
.fill.b1{background:var(--crit)}.fill.b2{background:var(--warn)}.fill.b3{background:var(--gold)}.fill.b4{background:var(--ok)}
.amount{text-align:right;font-variant-numeric:tabular-nums}
footer{max-width:1320px;margin:0 auto;padding:8px 28px 32px;color:var(--muted);font-size:13px}footer a{color:var(--brand)}
.error{border-color:var(--crit)}
@media (max-width:640px){header{padding:14px 16px}main{padding:16px}.grid.two{grid-template-columns:1fr}.action{grid-template-columns:34px 1fr}.tag{display:none}.bars li{grid-template-columns:110px 1fr 70px}}
}

}
