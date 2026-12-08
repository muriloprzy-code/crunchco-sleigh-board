/// F3 business operation: returns humidity readings for a location. Mock mode calls the Open-Meteo stand-in
/// container (HumidityMockUrl, plain HTTP); live mode calls Open-Meteo over HTTPS (current and hourly
/// relative_humidity_2m); offline mode reads the readings bundled in the database. An HTTP or parsing failure
/// is returned as an error status; the alert process records it and the production keeps running (F3.4).
Class CrunchCo.Humidity.WeatherOperation Extends Ens.BusinessOperation
{

Parameter ADAPTER = "EnsLib.HTTP.OutboundAdapter";

Parameter INVOCATION = "Queue";

Method Fetch(request As CrunchCo.Humidity.FetchRequest, Output response As CrunchCo.Humidity.FetchResponse) As %Status
{
	set response = ##class(CrunchCo.Humidity.FetchResponse).%New()
	if request.Mode = "offline" {
		set response.Source = "fixture"
		set sc = ##class(CrunchCo.Humidity.Monitor).FixtureReadings(.readings)
		quit:$$$ISERR(sc) sc
		set response.ReadingsJSON = readings.%ToJSON()
		quit $$$OK
	}
	set path = ##class(CrunchCo.Humidity.OpenMeteo).Path(request.Latitude, request.Longitude)
	if request.Mode = "mock" {
		set response.Source = "mock"
		set sc = ##class(CrunchCo.Humidity.OpenMeteo).GetMock(path, .http)
	} else {
		set response.Source = "open-meteo"
		set sc = ..Adapter.GetURL(path, .http)
	}
	set body = ""
	try {
		if $isobject($get(http)) && $isobject(http.Data) { set body = ##class(%DynamicObject).%FromJSON(http.Data) }
	} catch {
		set body = ""
	}
	if $$$ISERR(sc) {
		set reason = $select($isobject(body) && (body.reason '= ""): body.reason, 1: $system.Status.GetErrorText(sc))
		quit $$$ERROR($$$GeneralError, "HUMIDITY_SOURCE_ERROR: "_$select(request.Mode = "mock": "weather mock", 1: "Open-Meteo")_": "_reason)
	}
	set sc = ##class(CrunchCo.Humidity.OpenMeteo).Parse(body, .readings)
	quit:$$$ISERR(sc) sc
	set response.ReadingsJSON = readings.%ToJSON()
	quit $$$OK
}

XData MessageMap
{
<MapItems>
<MapItem MessageType="CrunchCo.Humidity.FetchRequest">
<Method>Fetch</Method>
</MapItem>
</MapItems>
}

}
