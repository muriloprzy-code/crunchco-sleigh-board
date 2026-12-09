/// The Sleigh Board cards: one readable HTML card per dashboard KPI, drawn inside the IRIS BI dashboard by
/// CrunchCo.Dashboard.CardPortlet. A card reads its KPI the way a dashboard widget does (%OnLoadKPI), so the card,
/// the KPI and the SCO Business KPIs always agree. Status tiles show the value large with the status written out
/// (F4.7: color is never the only signal); lists show their first rows. Plain HTML, no script.
Class CrunchCo.Dashboard.Card
{

/// The card of a KPI. A KPI that cannot be read shows NO DATA, never a made-up zero.
ClassMethod Html(kpi As %String) As %String
{
	try {
		do ..Series(kpi, .rows)
		set html = $case(kpi,
			"MondayToDo": ..ToDo(.rows),
			"WarehouseHumidity": ..Humidity(.rows),
			"BasketsShip": ..Tile(.rows, "Orders", "#,#", "", ..Num(.rows, "Ready")_" ready, "_..Num(.rows, "Waiting")_" waiting on trucks, "_..Num(.rows, "AtRisk")_" at risk"),
			"NearExpiryStockPct": ..Tile(.rows, "NearExpiryPct", "#.0", "%", ..Num(.rows, "NearExpiryQuantity")_" of "_..Num(.rows, "TotalQuantity")_" units expire in 21 days"),
			"SalesOrdersOnTimePct": ..Tile(.rows, "OnTimePct", "#.0", "%", ..Num(.rows, "LateSalesOrders")_" late of "_..Num(.rows, "TotalDue")_" due; target "_$get(rows(1, "Target"))_"%", $get(rows(1, "Target"))),
			"OnTimeDelivery": ..Tile(.rows, "OnTimeRate", "#.0", "%", ..Num(.rows, "OnTimeDeliveries")_" of "_..Num(.rows, "TotalDeliveries")_" on time; target "_$get(rows(1, "Target"))_"%", $get(rows(1, "Target"))),
			"CallList": ..CallList(.rows),
			"UseOrLose": ..UseOrLose(.rows),
			"PackFirst": ..PackFirst(.rows),
			"WorstSuppliers": ..Suppliers(.rows),
			"FreshByChristmas": ..Stack(.rows, "Quantity"),
			"RevenueByProduct": ..Bars(.rows, "Revenue", "$"),
			: "")
	} catch {
		set html = ""
	}
	quit:html'="" html
	quit "<div class=""sb-card sb-tile none""><p class=""value"">n/a</p><p class=""detail"">Not available right now</p><span class=""badge"">NO DATA</span></div>"
}

/// The first action is the headline (what to do first, and why); the others follow as a ranked list.
ClassMethod ToDo(ByRef rows) As %String [ Private ]
{
	quit:'$get(rows) ""
	set type = $zconvert($get(rows(1, "Type")), "L"), why = $get(rows(1, "Why"))
	set html = "<div class=""sb-card sb-todo""><p class=""brand""><b>Sleigh Board</b><span>Reference date <span class=""num"">"_$zdate(##class(CrunchCo.Config).ReferenceDate(), 3)_"</span></span></p>"
	set html = html_"<div class=""lead "_..H(type)_"""><p class=""kicker""><span class=""rank"">"_..H(rows(1))_"</span>Do first"
		_"<span class=""tag"">"_..H($replace(type, "_", " "))_"</span></p>"
		_"<strong>"_..H($get(rows(1, "Action")))_"</strong><p class=""why"" title="""_..H(why)_""">"_..H(..Readable(why))_"</p></div>"
	set html = html_"<ol class=""actions"">"
	for i = 2:1:rows {
		set type = $zconvert($get(rows(i, "Type")), "L")
		set html = html_"<li class=""action "_..H(type)_"""><span class=""rank"">"_..H(rows(i))_"</span><div>"
			_"<strong>"_..H($get(rows(i, "Action")))_"</strong><p title="""_..H($get(rows(i, "Why")))_""">"_..H(..Readable($get(rows(i, "Why"))))_"</p></div>"
			_"<span class=""tag"">"_..H($replace(type, "_", " "))_"</span></li>"
	}
	quit html_"</ol></div>"
}

/// The reason of a to-do item without the ids meant for systems (SCO issue ids, lot ids): those stay in the tooltip.
ClassMethod Readable(why As %String) As %String
{
	set out = ""
	for i = 1:1:$length(why, "; ") {
		set part = $piece(why, "; ", i)
		continue:(part [ "SCO issue ")||($extract(part, 1, 4) = "lot ")
		set out = out_$select(out = "": "", 1: "; ")_part
	}
	quit out
}

ClassMethod Humidity(ByRef rows) As %String [ Private ]
{
	quit:'$get(rows) ""
	set detail = "48 h peak "_$get(rows(1, "ForecastMax"))_"%, alert at "_$get(rows(1, "Threshold"))_"%, "_$zconvert($get(rows(1, "DataStatus")), "L")_" data"
	set issue = $get(rows(1, "IssueId"))
	quit ..TileHtml($get(rows(1, "CurrentHumidity"))_"%", detail, $get(rows(1, "Status")), $select(issue = "": "", 1: "SCO issue "_issue))
}

/// A status tile: value of the first row, formatted, with a detail line.
/// A rate with a target also gets a meter: the rate as a bar and the target as a mark.
ClassMethod Tile(ByRef rows, prop As %String, format As %String, suffix As %String, detail As %String, target As %String = "") As %String [ Private ]
{
	quit:'$get(rows) ""
	set raw = $get(rows(1, prop))
	quit:raw="" ""
	set value = $case(format, "#.0": $fnumber(raw, ",", 1), : $fnumber(raw, ","))_suffix
	set meter = ""
	set:target'="" meter = "<div class=""meter"" title=""target "_..H(target)_"%""><span class=""fill"" style=""width:"_..Pct(raw)_"%""></span><span class=""mark"" style=""left:"_..Pct(target)_"%""></span></div>"
	quit ..TileHtml(value, detail, $get(rows(1, "Status")), "", meter)
}

/// A percentage kept between 0 and 100, for a CSS width.
ClassMethod Pct(value) As %String [ Private ]
{
	set value = +value
	quit $justify($select(value < 0: 0, value > 100: 100, 1: value), 0, 1)
}

ClassMethod TileHtml(value As %String, detail As %String, status As %String, note As %String, meter As %String = "") As %String [ Private ]
{
	quit:status="" ""
	quit "<div class=""sb-card sb-tile "_..StatusClass(status)_"""><div class=""row""><p class=""value"">"_..H(value)_"</p>"
		_"<span class=""badge"">"_..H(status)_"</span></div>"_meter
		_"<p class=""detail"" title="""_..H(detail_$select(note = "": "", 1: "; "_note))_""">"_..H(detail)_"</p></div>"
}

ClassMethod CallList(ByRef rows) As %String [ Private ]
{
	set html = "<div class=""sb-card sb-list""><table><thead><tr><th>Supplier</th><th class=""n"" title=""Trucks past their ETA"">Trucks</th><th class=""n"" title=""Late units"">Units</th><th class=""n"" title=""Days late"">Days</th><th class=""n"" title=""Baskets waiting"">Baskets</th></tr></thead><tbody>"
	for i = 1:1:$get(rows) {
		set waiting = $get(rows(i, "WaitingFor"))
		set html = html_"<tr><td class=""name"" title="""_..H(rows(i)_$select((waiting = "")||(waiting = "-"): "", 1: ", baskets wait for "_waiting))_""">"_..H(rows(i))_"</td>"
			_"<td class=""n"">"_..H(rows(i, "LateShipments"))_"</td><td class=""n"">"_$fnumber(rows(i, "LateUnits"), ",")_"</td>"
			_"<td class=""n"">"_..H(rows(i, "DaysLate"))_"</td><td class=""n"">"_$fnumber(rows(i, "BasketsWaiting"), ",")_"</td></tr>"
	}
	set:'$get(rows) html = html_"<tr><td colspan=""5"">No truck is late.</td></tr>"
	quit html_"</tbody></table></div>"
}

ClassMethod UseOrLose(ByRef rows) As %String [ Private ]
{
	set html = "<div class=""sb-card sb-list""><table><thead><tr><th>Product</th><th class=""n"">Units at risk</th><th>Use by</th></tr></thead><tbody>"
	for i = 1:1:$get(rows) {
		set html = html_"<tr><td class=""name"" title="""_..H(rows(i)_", lot "_$get(rows(i, "Lot")))_""">"_..H(rows(i))_"</td>"
			_"<td class=""n"">"_$fnumber(rows(i, "Units"), ",")_"</td><td class=""d"">"_..H($get(rows(i, "UseBy")))_"</td></tr>"
	}
	set:'$get(rows) html = html_"<tr><td colspan=""3"">Nothing at risk.</td></tr>"
	quit html_"</tbody></table></div>"
}

/// The next lot to pack, by product and expiry date; the lot id is in the row tooltip.
ClassMethod PackFirst(ByRef rows) As %String [ Private ]
{
	quit:'$get(rows) ""
	set html = "<div class=""sb-card sb-list""><table><thead><tr><th>Product</th><th>Expires</th><th class=""n"">Days</th><th class=""n"">Units</th></tr></thead><tbody>"
	for i = 1:1:rows {
		set lot = $get(rows(i, "Lot"))
		set html = html_"<tr title="""_..H(rows(i)_", lot "_lot)_"""><td class=""name"">"_..H(rows(i))_"</td>"
			_"<td class=""d"">"_..H($get(rows(i, "Expires")))_"</td><td class=""n"">"_..H($get(rows(i, "DaysLeft")))_"</td><td class=""n"">"_$fnumber($get(rows(i, "Quantity")), ",")_"</td></tr>"
	}
	quit html_"</tbody></table></div>"
}

ClassMethod Suppliers(ByRef rows) As %String [ Private ]
{
	quit:'$get(rows) ""
	set html = "<div class=""sb-card sb-list""><table><thead><tr><th>Supplier</th><th class=""n"">On time</th><th class=""n"">Avg delay</th><th>Status</th></tr></thead><tbody>"
	for i = 1:1:rows {
		set html = html_"<tr><td class=""name"" title="""_..H(rows(i))_""">"_..H(rows(i))_"</td><td class=""n"">"_$fnumber($get(rows(i, "OnTimeRate")), ",", 1)_"%</td>"
			_"<td class=""n"">"_$fnumber($get(rows(i, "AvgDelayDays")), ",", 1)_" d</td>"
			_"<td><span class=""pill "_..StatusClass($get(rows(i, "Status")))_""">"_..H($get(rows(i, "Status")))_"</span></td></tr>"
	}
	quit html_"</tbody></table></div>"
}

/// One stacked bar of the expiry buckets (expired red to fresh green), with a legend of units and shares.
ClassMethod Stack(ByRef rows, prop As %String) As %String [ Private ]
{
	quit:'$get(rows) ""
	set total = 0
	for i = 1:1:rows { set total = total + $get(rows(i, prop)) }
	quit:total'>0 ""
	set bar = "", legend = ""
	for i = 1:1:rows {
		set value = +$get(rows(i, prop)), pct = $justify(value / total * 100, 0, 1)
		set bar = bar_"<span class=""seg b"_i_""" style=""width:"_pct_"%"" title="""_..H(rows(i))_": "_$fnumber(value, ",")_" units"""_"></span>"
		set legend = legend_"<li><span class=""dot b"_i_"""></span><span class=""label"">"_..H(rows(i))_"</span>"
			_"<span class=""amount"">"_$fnumber(value, ",")_"</span><span class=""pct"">"_pct_"%</span></li>"
	}
	quit "<div class=""sb-card sb-stack""><div class=""stackbar"">"_bar_"</div><ul class=""legend"">"_legend_"</ul>"
		_"<p class=""total"">"_$fnumber(total, ",")_" units in stock</p></div>"
}

/// Horizontal bars, one per row, widths relative to the largest value.
ClassMethod Bars(ByRef rows, prop As %String, prefix As %String) As %String [ Private ]
{
	quit:'$get(rows) ""
	set max = 0
	for i = 1:1:rows { set:($get(rows(i, prop)) > max) max = rows(i, prop) }
	set html = "<div class=""sb-card sb-bars""><ul>"
	for i = 1:1:rows {
		set value = +$get(rows(i, prop))
		set pct = $select(max > 0: $justify(value / max * 100, 0, 1), 1: 0)
		set html = html_"<li><span class=""label"" title="""_..H(rows(i))_""">"_..H(rows(i))_"</span>"
			_"<span class=""track""><span class=""fill"" style=""width:"_pct_"%""></span></span>"
			_"<span class=""amount"">"_prefix_$fnumber(value, ",", 0)_"</span></li>"
	}
	quit html_"</ul></div>"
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

/// Number of the first row with thousands separators.
ClassMethod Num(ByRef rows, prop As %String) As %String [ Private ]
{
	quit $fnumber(+$get(rows(1, prop)), ",")
}

ClassMethod StatusClass(status As %String) As %String
{
	quit $case(status, "OK": "ok", "WARNING": "warn", "CRITICAL": "crit", : "none")
}

/// HTML escape.
ClassMethod H(text As %String) As %String [ CodeMode = expression, Private ]
{
$zconvert(text, "O", "HTML")
}

}
