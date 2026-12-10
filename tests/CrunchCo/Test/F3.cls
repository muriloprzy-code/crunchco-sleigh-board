/// F3: humidity alerts raised as SCO issues (SDD section 8, acceptance F3.1 to F3.6).
/// Synthetic series run against the test warehouses LOC-TEST-001 / LOC-TEST-002, so the demo alert of the
/// contest warehouse is never touched. Every issue, reading and episode a test creates is deleted afterwards.
/// Rules (decisions Q13 to Q15): alert when the current OR the 48-hour forecast maximum is at or above the
/// threshold; one issue per episode; close when both are below threshold - 5.
Class CrunchCo.Test.F3 Extends %UnitTest.TestCase
{

Parameter LOC = "LOC-TEST-001";

Parameter NOCOORDS = "LOC-TEST-002";

Property Saved As %String [ MultiDimensional ];

Method OnBeforeOneTest(testname As %String) As %Status
{
	merge ..Saved = ^CrunchCo.Config
	do ##class(CrunchCo.Config).Reset()
	do ..Cleanup()
	quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
	do ..Cleanup()
	kill ^CrunchCo.Config
	merge ^CrunchCo.Config = ..Saved
	quit $$$OK
}

// ---------- F3.1 coordinates ----------

Method TestCoordinatesFromSCO()
{
	set c = ##class(CrunchCo.Humidity.Monitor).Coordinates("LOC-WARE-001")
	do $$$AssertEquals(c.latitude, 40.26407)
	do $$$AssertEquals(c.longitude, -76.79541)
	do $$$AssertEquals(c.source, "sco", "Coordinates come from SC_Data.Location")
}

Method TestCoordinatesFallBackToConfig()
{
	set c = ##class(CrunchCo.Humidity.Monitor).Coordinates(..#NOCOORDS)
	do $$$AssertEquals(c.source, "config", "No SCO coordinates: configured default")
	do $$$AssertEquals(c.latitude, 40.26407, "Documented default latitude")
	do $$$AssertEquals(c.longitude, -76.79541, "Documented default longitude")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("DefaultLatitude", 51.5))
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("DefaultLongitude", -0.12))
	set c = ##class(CrunchCo.Humidity.Monitor).Coordinates(..#NOCOORDS)
	do $$$AssertEquals(c.latitude_","_c.longitude, "51.5,-.12", "Changed defaults apply")
	set url = ##class(CrunchCo.Humidity.OpenMeteo).Path(c.latitude, c.longitude)
	do $$$AssertTrue((url [ "latitude=51.5") && (url [ "longitude=-0.12"), "Open-Meteo request uses the coordinates: "_url)
	do $$$AssertTrue(url [ "relative_humidity_2m", "Asks for relative_humidity_2m")
}

// ---------- F3.2 configurable threshold and interval ----------

Method TestThresholdChangeAppliesWithoutRecompile()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 80))
	do ..Step(1, 75, 75)
	do $$$AssertEquals(..OpenIssues(), 0, "75% is below an 80% threshold: no alert")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 72))
	set result = ##class(CrunchCo.Humidity.Monitor).Evaluate(..#LOC)
	do $$$AssertEquals(result, "opened", "Same reading, lower threshold: alert opens")
	do $$$AssertEquals(..OpenIssues(), 1)
}

Method TestPollIntervalIsConfigurable()
{
	set service = "CrunchCo.Humidity.PollService"
	do $$$AssertNotTrue($classmethod(service, "IsDue", 1000, 1000 + 3599), "Default 3600 s: not due after 3599 s")
	do $$$AssertTrue($classmethod(service, "IsDue", 1000, 1000 + 3600), "Due after 3600 s")
	do $$$AssertTrue($classmethod(service, "IsDue", "", 5), "Never polled: due now")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityPollSeconds", 300))
	do $$$AssertTrue($classmethod(service, "IsDue", 1000, 1300), "New interval applies without restart")
}

// ---------- F3.3 one issue per episode, hysteresis ----------

Method TestOneIssuePerEpisodeWithHysteresis()
{
	set m = "CrunchCo.Humidity.Monitor"
	do $$$AssertEquals(..Step(1, 60, 62), "none", "60% (forecast 62%): normal")
	do $$$AssertEquals(..Step(2, 70, 70), "opened", "70% reaches the threshold: alert opens")
	do $$$AssertEquals(..OpenIssues(), 1)
	set issueId = $classmethod(m, "State", ..#LOC).issueId
	do $$$AssertTrue(issueId '= "", "State shows the open issue")
	do $$$AssertEquals(..Step(3, 78, 85), "none", "Still high: no duplicate issue")
	do $$$AssertEquals(..Step(4, 67, 68), "none", "67%: inside the hysteresis band, stays open")
	do $$$AssertEquals(..Step(5, 64, 66), "none", "Current 64% but forecast 66%: stays open")
	do $$$AssertEquals(..OpenIssues(), 1, "Still exactly one open issue")
	do $$$AssertEquals(..Step(6, 64, 63), "closed", "Both below 65%: alert closes")
	do $$$AssertEquals(..OpenIssues(), 0)
	do $$$AssertEquals(..IssueField(issueId, "status"), "closed", "SCO issue is closed")
	do $$$AssertEquals(..IssueField(issueId, "resolutionType"), "noLongerValid")
	do $$$AssertTrue(..IssueField(issueId, "closeTime") '= "", "closeTime set")
	do $$$AssertEquals(..Step(7, 71, 60), "opened", "A new episode opens a new issue")
	do $$$AssertEquals(..AllIssues(), 2, "Two episodes, two issues")
	set episodes = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*), SUM(CASE WHEN ClosedAt IS NULL THEN 1 ELSE 0 END), MAX(PeakValue) FROM CrunchCo_Humidity.Episode WHERE LocationId = ?", ..#LOC)
	do episodes.%Next()
	do $$$AssertEquals(episodes.%GetData(1)_"/"_episodes.%GetData(2), "2/1", "Episode history: one closed, one open")
	do $$$AssertEquals(episodes.%GetData(3), 85, "Peak tracked over the episode (forecast 85%)")
}

Method TestForecastAloneOpensAlert()
{
	do $$$AssertEquals(..Step(1, 60, 72), "opened", "Current 60% but 72% forecast: warn ahead")
	set state = ##class(CrunchCo.Humidity.Monitor).State(..#LOC)
	do $$$AssertEquals(state.status, "WARNING", "Forecast-only alert is a WARNING")
	do $$$AssertEquals(..Step(2, 72, 72), "none")
	do $$$AssertEquals(##class(CrunchCo.Humidity.Monitor).State(..#LOC).status, "CRITICAL", "Current at the threshold is CRITICAL")
}

Method TestReplayingSameReadingsIsIdempotent()
{
	do ..Step(1, 75, 75)
	do ..Step(1, 75, 75)
	do ..Step(1, 75, 75)
	do $$$AssertEquals(..AllIssues(), 1, "Same data three times: one issue")
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM CrunchCo_Humidity.HumidityReading WHERE LocationId = ?", ..#LOC)
	do rs.%Next()
	do $$$AssertEquals(rs.%GetData(1), 4, "Readings are upserted (1 observed + 3 forecast)")
}

Method TestConcurrentPollsOpenOneIssue()
{
	// The installer's first poll can run while the production polls: simulate four at once.
	for i = 1:1:4 { job ##class(CrunchCo.Humidity.Monitor).Poll(..#LOC) }
	for i = 1:1:60 {
		quit:(##class(CrunchCo.Humidity.Monitor).State(..#LOC).polls >= 4)
		hang 0.5
	}
	set state = ##class(CrunchCo.Humidity.Monitor).State(..#LOC)
	do $$$AssertEquals(state.polls, 4, "Four polls succeeded")
	do $$$AssertEquals(state.stale, 0, "No poll failed")
	do $$$AssertEquals(..AllIssues(), 1, "One episode, one issue")
}

// ---------- F3.4 external failure ----------

Method TestFailureKeepsLastReadingAndMarksStale()
{
	do ..Step(1, 66, 66)
	set sc = $$$ERROR($$$GeneralError, "HUMIDITY_SOURCE_ERROR: simulated HTTP 503 from Open-Meteo")
	set state = ##class(CrunchCo.Humidity.Monitor).Process(..#LOC, sc, "", "open-meteo")
	do $$$AssertTrue($isobject(state), "A failure does not raise an error")
	do $$$AssertEquals(state.stale, 1, "State is marked stale")
	do $$$AssertTrue(state.lastError [ "503", "Error recorded")
	do $$$AssertEquals(state.current, 66, "Last reading kept")
	set kpi = ..KPIValues(..#LOC)
	do $$$AssertEquals($listget(kpi, 7), "STALE", "KPI shows the data as stale")
	do $$$AssertEquals($listget(kpi, 1), 66, "KPI still shows the last value")
	// next success clears the flag
	do ..Step(2, 64, 60)
	do $$$AssertEquals(##class(CrunchCo.Humidity.Monitor).State(..#LOC).stale, 0, "A successful poll clears stale")
	do $$$AssertEquals($listget(..KPIValues(..#LOC), 7), "FRESH")
}

Method TestOpenMeteoErrorBodyIsAFailure()
{
	set sc = ##class(CrunchCo.Humidity.OpenMeteo).Parse({"error": true, "reason": "Latitude must be in range of -90 to 90°."}, .readings)
	do $$$AssertStatusNotOK(sc, "Open-Meteo error body is reported as an error")
	do $$$AssertTrue($system.Status.GetErrorText(sc) [ "Latitude must be", "Reason kept")
	set sc = ##class(CrunchCo.Humidity.OpenMeteo).Parse({"current": {}}, .readings)
	do $$$AssertStatusNotOK(sc, "Missing humidity is an error")
}

Method TestOpenMeteoResponseIsParsed()
{
	set hours = [], values = []
	for i = 0:1:71 {
		set h = $zdatetime($zdatetimeh("2026-12-11 00:00:00", 3) + (i * 3600 \ 86400) _ "," _ (i * 3600 # 86400), 3)
		do hours.%Push($replace($extract(h, 1, 16), " ", "T")), values.%Push(50 + (i # 30))
	}
	set body = {"current": {"time": "2026-12-11T08:15", "relative_humidity_2m": 77}, "hourly": {"time": (hours), "relative_humidity_2m": (values)}}
	do $$$AssertStatusOK(##class(CrunchCo.Humidity.OpenMeteo).Parse(body, .readings))
	do $$$AssertEquals(readings.%Get(0).kind, "observed")
	do $$$AssertEquals(readings.%Get(0).time, "2026-12-11 08:15:00")
	do $$$AssertEquals(readings.%Get(0).rh, 77)
	do $$$AssertEquals(readings.%Size(), 49, "Current reading + 48 hourly forecast values after it")
	do $$$AssertEquals(readings.%Get(1).time, "2026-12-11 09:00:00", "First forecast hour is after the current time")
	do $$$AssertEquals(readings.%Get(48).time, "2026-12-13 08:00:00", "Last forecast hour is within 48 hours")
}

// ---------- F3.5 offline mode ----------

Method TestOfflineFixtureIsDeterministic()
{
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumiditySourceMode"), "offline", "Offline is the default mode")
	set state = ##class(CrunchCo.Humidity.Monitor).Poll(..#LOC)
	do $$$AssertEquals(state.source, "fixture")
	do $$$AssertEquals(state.current, 74, "Fixture: 74% observed")
	do $$$AssertEquals(state.currentTime, "2026-12-11 08:00:00")
	do $$$AssertEquals(state.forecastMax, 83, "Fixture: 83% forecast peak")
	do $$$AssertEquals(state.forecastMaxTime, "2026-12-11 16:00:00")
	do $$$AssertEquals(state.status, "CRITICAL")
	do $$$AssertEquals(state.alertOpen, 1, "The fixture raises the demo alert")
	do ##class(CrunchCo.Humidity.Monitor).Poll(..#LOC)
	do $$$AssertEquals(..AllIssues(), 1, "Polling the fixture again does not duplicate the issue")
}

Method TestDemoAlertIsOpenForTheWarehouse()
{
	// Offline install: the installer's first poll opens it. Docker (mock mode): the production's first poll, about a
	// minute after the container starts, so wait for it.
	for i = 1:1:60 {
		quit:##class(CrunchCo.Humidity.Monitor).State("LOC-WARE-001").alertOpen
		hang 2
	}
	set state = ##class(CrunchCo.Humidity.Monitor).State("LOC-WARE-001")
	do $$$AssertEquals(state.current, 74)
	do $$$AssertEquals(state.alertOpen, 1, "Demo alert is open")
	do $$$AssertEquals(..IssueField(state.issueId, "status"), "open", "and is an open SCO issue")
}

Method TestProductionHostsInstalled()
{
	set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
	do $$$AssertTrue($isobject(production), "SCO production found")
	quit:'$isobject(production)
	for name = "CrunchCo Humidity Poll", "CrunchCo Humidity Alert", "CrunchCo Open-Meteo" {
		set found = 0
		for i = 1:1:production.Items.Count() {
			set item = production.Items.GetAt(i)
			if item.Name = name { set found = 1 do $$$AssertTrue(item.Enabled, name_" is enabled") }
		}
		do $$$AssertTrue(found, name_" is in the SCO production")
	}
	do $$$AssertEquals(##class(Ens.Director).GetActiveProductionName(), "SC.Core.BP.SCDefaultProduction", "SCO production is running")
}

/// The TLS configuration of live mode verifies the server with a CA file in which no certificate expires within a
/// year. IRIS checks the certificates of every TLS configuration and raises an alert for an expired one, which made
/// the container unhealthy: the image's system bundle has a root that expired on 2026-11-27. Real time on purpose:
/// IRIS checks against the clock, not the reference date.
Method TestTLSCertificatesValid()
{
	new $namespace
	set $namespace = "%SYS"
	set sc = ##class(Security.SSLConfigs).Get("CrunchCo Open-Meteo", .props)
	do $$$AssertStatusOK(sc, "TLS configuration exists")
	quit:$$$ISERR(sc)
	do $$$AssertEquals(props("VerifyPeer"), 1, "Verifies the server")
	set file = props("CAFile")
	do $$$AssertTrue(##class(%File).Exists(file), "CA file exists: "_file)
	set h = $ztimestamp, limit = $zdatetime(($piece(h, ",") + 365)_","_$piece(h, ",", 2), 3, 1)
	set stream = ##class(%Stream.FileCharacter).%New(), stream.Filename = file
	set count = 0, early = "", pem = ""
	while 'stream.AtEnd {
		set line = $zstrip(stream.ReadLine(), ">W"), pem = pem_line_$char(10)
		set:(line = "-----BEGIN CERTIFICATE-----") pem = line_$char(10)
		continue:(line '= "-----END CERTIFICATE-----")
		set count = count + 1, until = $system.Encryption.X509GetField(pem, "ValidityNotAfter")
		set:'(until ]] limit) early = early_" "_until
	}
	do $$$AssertTrue(count > 100, "CA file has the system CA certificates: "_count)
	do $$$AssertEquals(early, "", "No CA certificate expires within a year")
}

Method TestPollThroughProduction()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#LOC))
	set before = ##class(CrunchCo.Humidity.Monitor).State(..#LOC).polls
	set sc = ##class(Ens.Director).CreateBusinessService("CrunchCo Humidity Poll", .service)
	do $$$AssertStatusOK(sc, "Business service available")
	quit:$$$ISERR(sc)
	do $$$AssertStatusOK(service.Poll(), "Poll request sent")
	for i = 1:1:40 {
		quit:(##class(CrunchCo.Humidity.Monitor).State(..#LOC).polls > before)
		hang 0.5
	}
	set state = ##class(CrunchCo.Humidity.Monitor).State(..#LOC)
	do $$$AssertTrue(state.polls > before, "Production stored a new poll")
	do $$$AssertEquals(state.current, 74, "Readings came through the operation (offline fixture)")
	do $$$AssertEquals(state.alertOpen, 1, "Process opened the alert")
}

// ---------- F3.5 weather mock (Docker) ----------

/// The weather-mock container serves the same readings as the bundled fixture, in Open-Meteo's format.
Method TestMockResponseMatchesFixture()
{
	set file = ..SourceRoot()_"docker/weather-mock/html/v1/forecast"
	if '##class(%File).Exists(file) {
		do $$$LogMessage("Skipped: "_file_" is not here (IPM install without the repository)")
		quit
	}
	set stream = ##class(%Stream.FileCharacter).%New()
	do stream.LinkToFile(file)
	set body = ##class(%DynamicObject).%FromJSON(stream)
	do $$$AssertStatusOK(##class(CrunchCo.Humidity.OpenMeteo).Parse(body, .mock), "Open-Meteo parser reads the mock response")
	do $$$AssertStatusOK(##class(CrunchCo.Humidity.Monitor).FixtureReadings(.fixture))
	set (fixtureCurrent, fixtureMax, mockMax) = "", iter = fixture.%GetIterator()
	while iter.%GetNext(, .r) {
		set:r.kind="observed" fixtureCurrent = r
		set:(r.kind = "forecast")&&(r.rh > fixtureMax) fixtureMax = r.rh
	}
	set iter = mock.%GetIterator()
	while iter.%GetNext(, .r) { set:(r.kind = "forecast")&&(r.rh > mockMax) mockMax = r.rh }
	do $$$AssertEquals(mock.%Get(0).rh, fixtureCurrent.rh, "Same current humidity as the fixture")
	do $$$AssertEquals(mock.%Get(0).time, fixtureCurrent.time, "Same current time")
	do $$$AssertEquals(mockMax, fixtureMax, "Same 48-hour forecast peak")
}

/// In the Docker stack (mode mock) a poll through the production reads the weather-mock container over HTTP.
Method TestPollThroughMock()
{
	if $get(..Saved("HumiditySourceMode")) '= "mock" {
		do $$$LogMessage("Skipped: this install does not use the weather-mock container (mode "_$get(..Saved("HumiditySourceMode"), "offline")_")")
		quit
	}
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumiditySourceMode", "mock"))
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#LOC))
	set before = ##class(CrunchCo.Humidity.Monitor).State(..#LOC).polls
	set sc = ##class(Ens.Director).CreateBusinessService("CrunchCo Humidity Poll", .service)
	do $$$AssertStatusOK(sc, "Business service available")
	quit:$$$ISERR(sc)
	do $$$AssertStatusOK(service.Poll(), "Poll request sent")
	for i = 1:1:60 {
		quit:(##class(CrunchCo.Humidity.Monitor).State(..#LOC).polls > before)
		hang 0.5
	}
	set state = ##class(CrunchCo.Humidity.Monitor).State(..#LOC)
	do $$$AssertEquals(state.source, "mock", "Readings came from the weather-mock container")
	do $$$AssertEquals(state.lastError, "", "No source error")
	do $$$AssertEquals(state.current, 74, "Current humidity from the mock")
	do $$$AssertEquals(state.forecastMax, 83, "Forecast peak from the mock")
	do $$$AssertEquals(state.alertOpen, 1, "Alert opened")
}

/// An unreachable mock is a recorded source failure, not a crash (F3.4).
Method TestUnreachableMockIsRecorded()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityMockUrl", "http://127.0.0.1:9"))
	set sc = ##class(CrunchCo.Humidity.OpenMeteo).GetMock("/v1/forecast", .http)
	do $$$AssertStatusNotOK(sc, "Connection refused is an error status")
}

ClassMethod SourceRoot() As %String
{
	set root = $get(^CrunchCo.Install("source"))
	quit:root'="" ##class(%File).NormalizeDirectory(root)
	quit "/home/irisowner/app/"
}

// ---------- F3.6 issue text ----------

Method TestIssueListsSensitiveProductsInStock()
{
	do ..Step(1, 75, 80)
	set issueId = ##class(CrunchCo.Humidity.Monitor).State(..#LOC).issueId
	set description = ..IssueField(issueId, "description")
	do $$$AssertTrue($length(description) <= 128, "Description fits SCO's 128 characters")
	do $$$AssertTrue((description [ ..#LOC) && (description [ "75%") && (description [ "70%"), "Description: location, value, threshold: "_description)
	do $$$AssertTrue(description [ "3 sensitive products", "Description counts the sensitive products in stock")
	set data = ##class(%DynamicObject).%FromJSON(..IssueField(issueId, "issueData"))
	do $$$AssertEquals(data.location, ..#LOC)
	do $$$AssertEquals(data.current, 75)
	do $$$AssertEquals(data.forecastMax, 80)
	do $$$AssertEquals(data.threshold, 70)
	do $$$AssertTrue(data.readingTime '= "", "Reading time recorded")
	// LOC-TEST-001 has stock of PART001, PART003 and PART004 among the default sensitive products
	set ids = ""
	set iter = data.products.%GetIterator()
	while iter.%GetNext(, .p) { set ids = ids_$lb(p.id) do $$$AssertTrue(p.name '= "", p.id_" has its name") }
	do $$$AssertEquals($listtostring(ids), "PART001,PART003,PART004", "Sensitive products in stock, by id")
	do $$$AssertEquals(..IssueField(issueId, "triggerType"), "externalEvent")
	do $$$AssertEquals(..IssueField(issueId, "impactedObjectType"), "Location")
	do $$$AssertEquals(..IssueField(issueId, "impactedObjectId"), ..#LOC)
}

Method TestSensitiveListIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("SensitiveProducts", "PART004,PART005"))
	do ..Step(1, 75, 75)
	set data = ##class(%DynamicObject).%FromJSON(..IssueField(##class(CrunchCo.Humidity.Monitor).State(..#LOC).issueId, "issueData"))
	do $$$AssertEquals(data.products.%Size(), 1, "Only PART004 of the configured list is in stock")
	do $$$AssertEquals(data.products.%Get(0).name, "Gingerbread Cookies (10 ct)")
}

// ---------- KPI ----------

Method TestWarehouseHumidityKPI()
{
	do $$$AssertTrue(##class(%DeepSee.Utils).%KPIExists("WarehouseHumidity"), "KPI exists")
	do ..Step(1, 66, 71)
	// $lb(CurrentHumidity, ForecastMax, Threshold, Status, AlertOpen, ReadingTime, DataStatus, IssueId)
	set kpi = ..KPIValues(..#LOC)
	do $$$AssertEquals($listget(kpi, 1), 66)
	do $$$AssertEquals($listget(kpi, 2), 71)
	do $$$AssertEquals($listget(kpi, 3), 70)
	do $$$AssertEquals($listget(kpi, 4), "WARNING")
	do $$$AssertEquals($listget(kpi, 5), 1)
	do $$$AssertEquals($listget(kpi, 7), "FRESH")
	do ..Step(2, 50, 50)
	do $$$AssertEquals($listget(..KPIValues(..#LOC), 4), "OK")
}

// ---------- helpers ----------

/// One synthetic poll: observed value on day n at 08:00, and three forecast hours after it, the highest
/// being forecastMax. Returns the action of Evaluate (opened / closed / none).
Method Step(n As %Integer, current As %Numeric, forecastMax As %Numeric) As %String
{
	set day = $zdateh("2026-12-01", 3) + n
	set base = $zdate(day, 3)
	set readings = [
		{"time": (base_" 08:00:00"), "kind": "observed", "rh": (current)},
		{"time": (base_" 09:00:00"), "kind": "forecast", "rh": (current)},
		{"time": (base_" 10:00:00"), "kind": "forecast", "rh": (forecastMax)},
		{"time": (base_" 11:00:00"), "kind": "forecast", "rh": (current)}
	]
	set state = ##class(CrunchCo.Humidity.Monitor).Process(..#LOC, $$$OK, readings, "test")
	quit $select($isobject(state): state.lastAction, 1: "")
}

/// KPI row for a location: $lb(CurrentHumidity, ForecastMax, Threshold, Status, AlertOpen, ReadingTime, DataStatus, IssueId)
Method KPIValues(location As %String) As %List
{
	do ##class(CrunchCo.Config).Set("WarehouseLocationId", location)
	set kpi = ##class(%DeepSee.Utils).%GetKPIClass("WarehouseHumidity")
	set props = $lb("CurrentHumidity", "ForecastMax", "Threshold", "Status", "AlertOpen", "ReadingTime", "DataStatus", "IssueId")
	set sc = $classmethod(kpi, "%GetKPIValueArray", "WarehouseHumidity", .values, props)
	do $$$AssertStatusOK(sc, "KPI computes")
	quit $get(values(1))
}

Method OpenIssues() As %Integer
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Issue WHERE impactedObjectId = ? AND status = 'open' AND uid %STARTSWITH 'CRUNCHCO-HUMIDITY-'", ..#LOC)
	do rs.%Next()
	quit rs.%GetData(1)
}

Method AllIssues() As %Integer
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Issue WHERE impactedObjectId = ? AND uid %STARTSWITH 'CRUNCHCO-HUMIDITY-'", ..#LOC)
	do rs.%Next()
	quit rs.%GetData(1)
}

ClassMethod IssueField(issueId As %String, field As %String) As %String
{
	quit:issueId="" ""
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT "_field_" FROM SC_Data.Issue WHERE uid = ?", issueId)
	quit:'rs.%Next() ""
	quit rs.%GetData(1)
}

/// Delete what the tests create for the test warehouses (issues, readings, episodes, poll status).
ClassMethod Cleanup()
{
	for location = ..#LOC, ..#NOCOORDS {
		do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Data.Issue WHERE impactedObjectId = ? AND uid %STARTSWITH 'CRUNCHCO-HUMIDITY-'", location)
		do ##class(CrunchCo.Humidity.Monitor).Forget(location)
	}
}

}
