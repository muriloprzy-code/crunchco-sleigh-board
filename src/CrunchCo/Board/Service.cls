/// The Sleigh Board web page (CrunchCo.Board.Home) reads all its numbers from here, in one JSON document.
/// Nothing is computed twice: the Monday view (F5), the supplier metrics (F1), the humidity state (F3) and the
/// dashboard KPIs (F4) are the same code the API, the IRIS BI dashboard and the SCO Business KPIs use. Read only.
Class CrunchCo.Board.Service
{

/// KPIs shown on the page, read the way a dashboard widget reads them.
Parameter KPIS = "NearExpiryStockPct,SalesOrdersOnTimePct,OnTimeDelivery,PackFirst,FreshByChristmas,RevenueByProduct";

/// The whole page: reference date, warehouse, headline, Monday view, KPIs, suppliers and humidity.
ClassMethod Board() As %DynamicObject
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set monday = ##class(CrunchCo.Monday.Service).Monday()
	set board = {
		"asOf": (##class(CrunchCo.Config).Get("ReferenceDate")),
		"warehouse": (..Warehouse(warehouse)),
		"monday": (monday),
		"kpis": {},
		"suppliers": (##class(CrunchCo.Supplier.Metrics).SupplierStats()),
		"humidity": (..Humidity(warehouse)),
		"products": (..Products(monday)),
		"dashboard": (##class(CrunchCo.Dashboard.SleighBoard).ViewerPath())
	}
	for i = 1:1:$length(..#KPIS, ",") {
		set name = $piece(..#KPIS, ",", i)
		do board.kpis.%Set(name, ..KPI(name))
	}
	// Each action keeps its reason in full; "reason" drops the ids meant for systems, shown as chips instead.
	set iter = monday.actions.%GetIterator()
	while iter.%GetNext(, .action) {
		set action.reason = ##class(CrunchCo.Dashboard.Card).Readable(action.detail)
	}
	set board.headline = ..Headline(board)
	quit board
}

/// One sentence for Sam: the first action, then what the rest of the day looks like.
ClassMethod Headline(board As %DynamicObject) As %String
{
	set monday = board.monday, parts = ""
	set first = monday.actions.%Get(0)
	set:$isobject(first) parts = first.title
	set calls = monday.calls.%Size()
	set:calls parts = parts_$select(parts = "": "", 1: "; ")_"call "_calls_" supplier"_$select(calls = 1: "", 1: "s")_" about late trucks"
	set b = monday.baskets
	if $isobject(b) && b.orders {
		set parts = parts_"; "_b.ordersReady_" of "_b.orders_" basket orders due by "_..DayLabel(monday.horizonEnd)_" are ready"
	}
	set e = board.kpis.%Get("NearExpiryStockPct").%Get(0)
	set:$isobject(e) parts = parts_"; "_$fnumber(e.NearExpiryPct, ",", 1)_"% of the stock expires within 21 days"
	quit:parts="" "Nothing urgent today."
	quit $zconvert($extract(parts), "U")_$extract(parts, 2, *)_"."
}

/// All rows of a KPI as [{name, property: value, ...}].
ClassMethod KPI(name As %String) As %DynamicArray
{
	set out = []
	do ##class(CrunchCo.Dashboard.Card).Series(name, .rows)
	for i = 1:1:$get(rows) {
		set row = {"name": (rows(i))}
		set prop = ""
		for {
			set prop = $order(rows(i, prop), 1, value)
			quit:prop=""
			if $isvalidnum(value) { do row.%Set(prop, +value, "number") } else { do row.%Set(prop, value) }
		}
		do out.%Push(row)
	}
	quit out
}

/// The warehouse as SCO names it.
ClassMethod Warehouse(uid As %String) As %DynamicObject
{
	set (name, city, state) = ""
	&sql(SELECT %EXACT(name), %EXACT(city), %EXACT(stateProvince) INTO :name, :city, :state FROM SC_Data.Location WHERE %EXACT(uid) = :uid)
	quit {"id": (uid), "name": (name), "city": (city), "state": (state)}
}

/// Humidity state (F3) with the readings around the current one: observed before it, forecast after it.
ClassMethod Humidity(location As %String) As %DynamicObject
{
	set state = ##class(CrunchCo.Humidity.Monitor).State(location)
	set series = []
	&sql(DECLARE readings CURSOR FOR
		SELECT ReadingTime, RelativeHumidity, Kind INTO :time, :rh, :kind
		FROM CrunchCo_Humidity.HumidityReading WHERE LocationId = :location ORDER BY ReadingTime, Kind)
	&sql(OPEN readings)
	if SQLCODE = 0 {
		for {
			&sql(FETCH readings)
			quit:SQLCODE
			// A forecast for an hour already observed adds nothing to the chart.
			continue:(kind = "forecast")&&(state.currentTime '= "")&&'(time ]] state.currentTime)
			set point = {"time": (time), "kind": (kind)}
			do point.%Set("rh", +rh, "number")
			do series.%Push(point)
		}
		&sql(CLOSE readings)
	}
	quit {"state": (state), "series": (series), "sensitive": (##class(CrunchCo.Humidity.Monitor).SensitiveInStock(location))}
}

/// Products for the lot picker, from the Monday view: the parts the baskets need, by name.
ClassMethod Products(monday As %DynamicObject) As %DynamicArray
{
	set iter = monday.parts.%GetIterator()
	while iter.%GetNext(, .part) { set sorted(part.name) = part.itemId }
	set out = [], name = ""
	for {
		set name = $order(sorted(name), 1, id)
		quit:name=""
		do out.%Push({"itemId": (id), "name": (name)})
	}
	quit out
}

/// "18 Dec" from YYYY-MM-DD.
ClassMethod DayLabel(day As %String) As %String
{
	set h = ##class(CrunchCo.Config).ParseDate(day)
	quit:h="" day
	quit +$zdate(h, 2)_" "_$piece($zdate(h, 2), " ", 2)
}

}
