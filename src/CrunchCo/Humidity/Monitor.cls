/// F3 core: stores humidity readings, decides on alert episodes and raises them as SCO issues.
/// The production (PollService -> AlertProcess -> WeatherOperation) is a thin layer over this class.
///
/// Rules (SDD section 8; decisions Q13 to Q15):
/// - current = the latest observed reading of the location; forecast = forecast readings in the 48 hours
///   after it. No clock is involved: offline and test data give the same answer every time.
/// - An episode opens when the current OR the forecast maximum is at or above HumidityThreshold, and raises
///   one SCO issue. While it is open nothing new is raised. It closes, and the issue is closed, when both
///   are below HumidityThreshold - HYSTERESIS.
/// - A failed poll keeps the last readings and marks the data stale (F3.4).
/// - Status: CRITICAL (current at or above the threshold), WARNING (episode open or forecast at or above it),
///   OK otherwise.
Class CrunchCo.Humidity.Monitor
{

Parameter HYSTERESIS = 5;

Parameter FORECASTHOURS = 48;

/// Poll status per location: ^CrunchCo.Humidity("poll", location) = $lb(ok, polls, lastError, lastSource, lastAction)
Parameter STATUSGLOBAL = "^CrunchCo.Humidity";

/// Offline poll from the fixture (the live poll goes through the production's HTTP operation).
ClassMethod Poll(location As %String = {##class(CrunchCo.Config).Warehouse()}) As %DynamicObject
{
	if ##class(CrunchCo.Config).Get("HumiditySourceMode") '= "offline" {
		quit ..Process(location, $$$ERROR($$$GeneralError, "HUMIDITY_LIVE_NEEDS_PRODUCTION: "_##class(CrunchCo.Config).Get("HumiditySourceMode")_" mode polls through the production"), "", $case(##class(CrunchCo.Config).Get("HumiditySourceMode"), "mock": "mock", : "open-meteo"))
	}
	set sc = ..FixtureReadings(.readings)
	quit ..Process(location, sc, readings, "fixture")
}

/// Handle the result of one poll: store readings and evaluate, or record the failure. Never throws.
/// Returns State() plus lastAction (opened / closed / none / failed).
/// Polls of one location are serialized (the installer's first poll can meet the production's), so two
/// polls never store the same reading twice or open two issues for one episode.
ClassMethod Process(location As %String, sc As %Status, readings As %DynamicArray, source As %String) As %DynamicObject
{
	set action = "failed", locked = 0
	try {
		lock +^CrunchCo.Humidity("lock", location):30
		set locked = $test
		if 'locked { $$$ThrowStatus($$$ERROR($$$GeneralError, "HUMIDITY_BUSY: another poll of "_location_" is still running")) }
		if $$$ISOK(sc) && '$isobject(readings) { set sc = $$$ERROR($$$GeneralError, "HUMIDITY_SOURCE_ERROR: no readings") }
		if $$$ISOK(sc) {
			set iter = readings.%GetIterator()
			while iter.%GetNext(, .r) {
				set sc = ##class(CrunchCo.Humidity.Reading).Upsert(location, r.time, r.kind, r.rh, source)
				quit:$$$ISERR(sc)
			}
		}
		if $$$ISOK(sc) {
			set action = ..Evaluate(location)
			do ..SetStatus(location, 1, "", source, action)
		} else {
			do ..SetStatus(location, 0, $system.Status.GetErrorText(sc), source, action)
		}
	} catch ex {
		set action = "failed"
		do ..SetStatus(location, 0, ex.DisplayString(), source, action)
	}
	lock:locked -^CrunchCo.Humidity("lock", location)
	// The SCO Business KPI HumidityAlertsOpen reads the alerts cube.
	do:(action = "opened")||(action = "closed") ##class(CrunchCo.Humidity.AlertsCube).Refresh()
	set state = ..State(location)
	do state.%Set("lastAction", action)
	quit state
}

/// Apply the episode rules to the stored readings. Returns opened, closed or none.
ClassMethod Evaluate(location As %String) As %String
{
	set now = ..Current(location)
	quit:now="" "none"
	set current = $list(now, 2), currentTime = $list(now, 1)
	set forecast = ..ForecastMax(location, currentTime)
	set forecastMax = $listget(forecast, 2)
	set threshold = ##class(CrunchCo.Config).Get("HumidityThreshold")
	set high = $select(forecastMax > current: forecastMax, 1: current)
	set episode = ##class(CrunchCo.Humidity.Episode).OpenFor(location)
	if $isobject(episode) {
		set:high>episode.PeakValue episode.PeakValue = high
		if (current < (threshold - ..#HYSTERESIS)) && ((forecastMax = "") || (forecastMax < (threshold - ..#HYSTERESIS))) {
			set episode.ClosedAt = currentTime
			$$$ThrowOnError(..CloseIssue(episode, current, forecastMax, threshold))
			$$$ThrowOnError(episode.%Save())
			quit "closed"
		}
		$$$ThrowOnError(episode.%Save())
		quit "none"
	}
	quit:high<threshold "none"
	set episode = ##class(CrunchCo.Humidity.Episode).%New()
	set episode.LocationId = location
	set episode.OpenedAt = currentTime
	set episode.OpenValue = high
	set episode.PeakValue = high
	set episode.IssueId = "CRUNCHCO-HUMIDITY-"_location_"-"_$translate(currentTime, "-: ")
	$$$ThrowOnError(..OpenIssue(episode, current, currentTime, forecast, threshold))
	$$$ThrowOnError(episode.%Save())
	quit "opened"
}

/// Current picture for a location (used by the KPI and the Sleigh Board page).
ClassMethod State(location As %String = {##class(CrunchCo.Config).Warehouse()}) As %DynamicObject
{
	set threshold = ##class(CrunchCo.Config).Get("HumidityThreshold")
	set poll = $get(^CrunchCo.Humidity("poll", location))
	set state = {"location": (location), "threshold": (+threshold), "current": null, "currentTime": null, "forecastMax": null, "forecastMaxTime": null, "issueId": null}
	do state.%Set("alertOpen", 0, "number")
	do state.%Set("stale", ($listget(poll, 1, 1) = 0), "number")
	do state.%Set("polls", +$listget(poll, 2), "number")
	do state.%Set("lastError", $listget(poll, 3))
	do state.%Set("source", $listget(poll, 4))
	set now = ..Current(location)
	if now '= "" {
		do state.%Set("current", $list(now, 2), "number")
		do state.%Set("currentTime", $list(now, 1))
		set forecast = ..ForecastMax(location, $list(now, 1))
		if forecast '= "" {
			do state.%Set("forecastMax", $list(forecast, 2), "number")
			do state.%Set("forecastMaxTime", $list(forecast, 1))
		}
	}
	set episode = ##class(CrunchCo.Humidity.Episode).OpenFor(location)
	if $isobject(episode) {
		set state.alertOpen = 1
		set state.issueId = episode.IssueId
	}
	set status = "OK"
	if (state.current '= "") && (state.current >= threshold) {
		set status = "CRITICAL"
	} elseif state.alertOpen || ((state.forecastMax '= "") && (state.forecastMax >= threshold)) {
		set status = "WARNING"
	}
	set:now="" status = "NO DATA"
	set state.status = status
	quit state
}

/// $lb(time, rh) of the latest observed reading, or "".
ClassMethod Current(location As %String) As %List
{
	&sql(SELECT TOP 1 ReadingTime, RelativeHumidity INTO :time, :rh FROM CrunchCo_Humidity.HumidityReading
		WHERE LocationId = :location AND Kind = 'observed' ORDER BY ReadingTime DESC)
	quit:SQLCODE'=0 ""
	quit $lb(time, +rh)
}

/// $lb(time, rh) of the highest forecast in the FORECASTHOURS after currentTime (earliest on ties), or "".
ClassMethod ForecastMax(location As %String, currentTime As %String) As %List
{
	set until = ##class(CrunchCo.Humidity.OpenMeteo).AddHours(currentTime, ..#FORECASTHOURS)
	&sql(SELECT TOP 1 ReadingTime, RelativeHumidity INTO :time, :rh FROM CrunchCo_Humidity.HumidityReading
		WHERE LocationId = :location AND Kind = 'forecast' AND ReadingTime > :currentTime AND ReadingTime <= :until
		ORDER BY RelativeHumidity DESC, ReadingTime)
	quit:SQLCODE'=0 ""
	quit $lb(time, +rh)
}

/// Coordinates for Open-Meteo: from SC_Data.Location.coordinates ("lat, lon"), else the configured
/// defaults (F3.1). Returns {latitude, longitude, source: "sco" | "config"}.
ClassMethod Coordinates(location As %String) As %DynamicObject
{
	set text = ""
	&sql(SELECT coordinates INTO :text FROM SC_Data.Location WHERE uid = :location)
	if SQLCODE = 0 {
		set lat = $zstrip($piece(text, ","), "<>W"), lon = $zstrip($piece(text, ",", 2), "<>W")
		if $isvalidnum(lat) && $isvalidnum(lon) && (lat >= -90) && (lat <= 90) && (lon >= -180) && (lon <= 180) && (lat '= "") && (lon '= "") {
			quit {"latitude": (+lat), "longitude": (+lon), "source": "sco"}
		}
	}
	quit {"latitude": (+##class(CrunchCo.Config).Get("DefaultLatitude")), "longitude": (+##class(CrunchCo.Config).Get("DefaultLongitude")), "source": "config"}
}

/// Sensitive products (setting SensitiveProducts) with stock in the location: [{id, name, quantity}], by id.
ClassMethod SensitiveInStock(location As %String) As %DynamicArray
{
	set list = ##class(CrunchCo.Config).Get("SensitiveProducts"), products = []
	for i = 1:1:$length(list, ",") {
		set id = $piece(list, ",", i)
		continue:id=""
		set sorted(id) = ""
	}
	set id = ""
	for {
		set id = $order(sorted(id))
		quit:id=""
		set (qty, name) = ""
		&sql(SELECT SUM(i.quantity), MAX(%EXACT(p.name)) INTO :qty, :name
			FROM SC_Data.ProductInventory i JOIN SC_Data.Product p ON p.uid = i.productId
			WHERE %EXACT(i.productId) = :id AND %EXACT(i.siteLocationId) = :location AND i.quantity > 0)
		continue:(SQLCODE'=0)||(+qty<=0)
		do products.%Push({"id": (id), "name": (name), "quantity": (+qty)})
	}
	quit products
}

ClassMethod OpenIssue(episode As CrunchCo.Humidity.Episode, current As %Numeric, currentTime As %String, forecast As %List, threshold As %Numeric) As %Status [ Private ]
{
	set location = episode.LocationId
	set products = ..SensitiveInStock(location)
	set forecastMax = $listget(forecast, 2)
	set text = "Humidity "_current_"% at "_location_" (threshold "_threshold_"%)"
	set:forecastMax'="" text = text_", forecast peak "_forecastMax_"%"
	set text = text_"; "_products.%Size()_" sensitive products in stock"
	set data = {
		"location": (location), "readingTime": (currentTime), "current": (current),
		"forecastMax": ($select(forecastMax'="": forecastMax, 1: "")), "forecastMaxTime": ($listget(forecast, 1)),
		"threshold": (+threshold), "products": (products)
	}
	// issueData holds 512 characters: drop product names, then products, until it fits
	set json = data.%ToJSON()
	if $length(json) > 512 {
		set slim = []
		set iter = products.%GetIterator()
		while iter.%GetNext(, .p) { do slim.%Push({"id": (p.id), "quantity": (p.quantity)}) }
		do data.%Set("products", slim)
		set json = data.%ToJSON()
		while ($length(json) > 512) && (data.products.%Size() > 0) {
			do data.products.%Remove(data.products.%Size() - 1)
			do data.%Set("truncated", 1, "boolean")
			set json = data.%ToJSON()
		}
	}
	set body = {
		"uid": (episode.IssueId),
		"description": ($extract(text, 1, 128)),
		"issueCategory": "Humidity",
		"triggerType": "externalEvent",
		"triggerObjectId": ("HumidityReading:"_currentTime),
		"impactedObjectType": "Location",
		"impactedObjectId": (location),
		"severity": 2,
		"status": "open",
		"source": "Sleigh Board",
		"issueData": (json)
	}
	new %response
	set %response = ##class(%CSP.Response).%New()
	set result = ##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(body)
	quit:'##class(SC.Data.Issue).%ExistsId(..IssueRowId(episode.IssueId)) $$$ERROR($$$GeneralError, "HUMIDITY_ISSUE_NOT_CREATED: "_$select($isobject(result): result.%ToJSON(), 1: result))
	quit $$$OK
}

ClassMethod CloseIssue(episode As CrunchCo.Humidity.Episode, current As %Numeric, forecastMax As %Numeric, threshold As %Numeric) As %Status [ Private ]
{
	set note = "Humidity back to normal: "_current_"%"_$select(forecastMax'="": ", forecast peak "_forecastMax_"%", 1: "")_", below "_(threshold - ..#HYSTERESIS)_"% at "_episode.ClosedAt
	set body = {"status": "closed", "resolutionType": "noLongerValid", "resolutionNote": (note), "closeTime": ($translate(episode.ClosedAt, " ", "T")_"Z")}
	new %response
	set %response = ##class(%CSP.Response).%New()
	set result = ##class(SC.Core.API.Data.IssueApiImpl).UpdateIssue(episode.IssueId, body)
	set rowId = ..IssueRowId(episode.IssueId)
	quit:rowId="" $$$OK   // issue deleted by a user: nothing to close
	set issue = ##class(SC.Data.Issue).%OpenId(rowId)
	quit:issue.status'="closed" $$$ERROR($$$GeneralError, "HUMIDITY_ISSUE_NOT_CLOSED: "_$select($isobject(result): result.%ToJSON(), 1: result))
	quit $$$OK
}

ClassMethod IssueRowId(uid As %String) As %String [ Private ]
{
	set id = ""
	&sql(SELECT ID INTO :id FROM SC_Data.Issue WHERE uid = :uid)
	quit $select(SQLCODE = 0: id, 1: "")
}

ClassMethod SetStatus(location As %String, ok As %Boolean, error As %String, source As %String, action As %String) [ Private ]
{
	set old = $get(^CrunchCo.Humidity("poll", location))
	set ^CrunchCo.Humidity("poll", location) = $lb(ok, $listget(old, 2) + ok, $select(ok: "", 1: error), source, action, $zdatetime($ztimestamp, 3))
}

/// Fixture readings stored by LoadFixture: [{time, kind, rh}].
ClassMethod FixtureReadings(Output readings As %DynamicArray) As %Status
{
	set readings = []
	quit:'$data(^CrunchCo.Humidity("fixture")) $$$ERROR($$$GeneralError, "HUMIDITY_FIXTURE_MISSING: offline fixture not loaded")
	set n = ""
	for {
		set n = $order(^CrunchCo.Humidity("fixture", n), 1, row)
		quit:n=""
		do readings.%Push({"time": ($list(row, 1)), "kind": ($list(row, 2)), "rh": ($list(row, 3))})
	}
	quit $$$OK
}

/// Load data/humidity_fixture.csv (time,kind,relative_humidity) into the database for offline mode.
ClassMethod LoadFixture(file As %String) As %Status
{
	quit:'##class(%File).Exists(file) $$$ERROR($$$GeneralError, "INSTALL_HUMIDITY_FIXTURE_MISSING: '"_file_"' not found")
	set stream = ##class(%Stream.FileCharacter).%New()
	set sc = stream.LinkToFile(file)
	quit:$$$ISERR(sc) sc
	kill rows
	set line = stream.ReadLine(), n = 0, bad = ""
	while 'stream.AtEnd {
		set line = $zstrip(stream.ReadLine(), "<>W", $char(13))
		continue:line=""
		set time = $piece(line, ","), kind = $piece(line, ",", 2), rh = $piece(line, ",", 3)
		if (##class(CrunchCo.Humidity.OpenMeteo).Time(time) = "") || '$listfind($lb("observed", "forecast"), kind) || '$isvalidnum(rh) {
			set bad = line
			quit
		}
		set n = n + 1, rows(n) = $lb(time, kind, +rh)
	}
	quit:bad'="" $$$ERROR($$$GeneralError, "INSTALL_HUMIDITY_FIXTURE_INVALID: bad line '"_bad_"'")
	quit:n=0 $$$ERROR($$$GeneralError, "INSTALL_HUMIDITY_FIXTURE_INVALID: no readings")
	kill ^CrunchCo.Humidity("fixture")
	merge ^CrunchCo.Humidity("fixture") = rows
	quit $$$OK
}

/// Remove the readings, episodes and poll status of a location (SCO issues are left alone).
ClassMethod Forget(location As %String)
{
	&sql(DELETE FROM CrunchCo_Humidity.HumidityReading WHERE LocationId = :location)
	&sql(DELETE FROM CrunchCo_Humidity.Episode WHERE LocationId = :location)
	kill ^CrunchCo.Humidity("poll", location)
	do ##class(CrunchCo.Humidity.AlertsCube).Refresh()
}

}
