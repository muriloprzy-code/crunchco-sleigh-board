/// Open-Meteo forecast API (live mode of F3): request path and response parsing.
/// https://open-meteo.com/en/docs : current=relative_humidity_2m and hourly=relative_humidity_2m, times in GMT.
/// The HTTP call itself is made by the business operation CrunchCo.Humidity.WeatherOperation.
Class CrunchCo.Humidity.OpenMeteo
{

Parameter SERVER = "api.open-meteo.com";

/// Forecast hours kept after the current reading.
Parameter FORECASTHOURS = 48;

/// Request path and query for the coordinates.
ClassMethod Path(latitude As %Numeric, longitude As %Numeric) As %String
{
	quit "/v1/forecast?latitude="_..Num(latitude)_"&longitude="_..Num(longitude)_"&current=relative_humidity_2m&hourly=relative_humidity_2m&forecast_days=3&timezone=GMT"
}

/// Turn a response body into readings [{time, kind, rh}]: the current value (observed) and the hourly
/// values after it, up to FORECASTHOURS (forecast). Error bodies and missing values are errors.
ClassMethod Parse(body As %DynamicObject, Output readings As %DynamicArray) As %Status
{
	set readings = []
	quit:'$isobject(body) ..Error("empty response")
	quit:body.error ..Error($select(body.reason'="": body.reason, 1: "error response"))
	set current = body.current
	quit:'$isobject(current) ..Error("no current values")
	set rh = current."relative_humidity_2m", time = ..Time(current.time)
	quit:(rh = "")||('$isvalidnum(rh))||(time = "") ..Error("no current relative_humidity_2m")
	do readings.%Push({"time": (time), "kind": "observed", "rh": (+rh)})
	set last = ..AddHours(time, ..#FORECASTHOURS)
	set hourly = body.hourly
	if $isobject(hourly) && $isobject(hourly.time) && $isobject(hourly."relative_humidity_2m") {
		for i = 0:1:hourly.time.%Size() - 1 {
			set t = ..Time(hourly.time.%Get(i)), v = hourly."relative_humidity_2m".%Get(i)
			continue:(t = "")||(v = "")||('$isvalidnum(v))
			continue:(t ']] time)||(t ]] last)
			continue:(t = time)
			do readings.%Push({"time": (t), "kind": "forecast", "rh": (+v)})
		}
	}
	quit $$$OK
}

/// GET path from the Open-Meteo stand-in at HumidityMockUrl (mock mode). Same request and response as
/// Open-Meteo, over plain HTTP. http: the %Net.HttpResponse.
ClassMethod GetMock(path As %String, Output http As %Net.HttpResponse) As %Status
{
	set http = ""
	set url = ##class(CrunchCo.Config).Get("HumidityMockUrl")
	do ##class(%Net.URLParser).Decompose(url, .parts)
	set request = ##class(%Net.HttpRequest).%New()
	set request.Server = $get(parts("host"))
	set:$get(parts("port"))'="" request.Port = parts("port")
	set:$get(parts("scheme"))="https" request.Https = 1, request.SSLConfiguration = ##class(CrunchCo.Humidity.Production).#SSLCONFIG
	set request.Timeout = 10
	set sc = request.Get($get(parts("path"))_path)
	quit:$$$ISERR(sc) sc
	set http = request.HttpResponse
	quit:http.StatusCode'=200 $$$ERROR($$$GeneralError, "HTTP "_http.StatusCode_" from "_url)
	quit $$$OK
}

/// "2026-12-11T08:15" -> "2026-12-11 08:15:00"; "" when not a valid time.
ClassMethod Time(iso As %String) As %String
{
	set t = $translate(iso, "T", " ")
	set:$length(t)=16 t = t_":00"
	quit:t'?4N1"-"2N1"-"2N1" "2N1":"2N1":"2N ""
	set h = $zdatetimeh(t, 3, , , , , , , , "")
	quit:h="" ""
	quit $zdatetime(h, 3)
}

ClassMethod AddHours(time As %String, hours As %Integer) As %String
{
	set h = $zdatetimeh(time, 3)
	set seconds = $piece(h, ",") * 86400 + $piece(h, ",", 2) + (hours * 3600)
	quit $zdatetime((seconds \ 86400)_","_(seconds # 86400), 3)
}

/// Number as Open-Meteo expects it (0.12, not .12).
ClassMethod Num(value As %Numeric) As %String [ Private ]
{
	set s = +value
	set:$extract(s)="." s = "0"_s
	set:$extract(s, 1, 2)="-." s = "-0"_$extract(s, 2, *)
	quit s
}

ClassMethod Error(reason As %String) As %Status [ Private ]
{
	quit $$$ERROR($$$GeneralError, "HUMIDITY_SOURCE_ERROR: Open-Meteo: "_reason)
}

}
