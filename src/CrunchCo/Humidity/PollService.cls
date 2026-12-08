/// F3 business service: polls the humidity of the configured warehouse every HumidityPollSeconds.
/// The adapter wakes up every CallInterval seconds (60, set by the installer); the configured interval is read
/// on every wake-up, so changing it in CrunchCo.Config applies without restarting anything (F3.2).
Class CrunchCo.Humidity.PollService Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "CrunchCo Humidity Alert" ];

Parameter SETTINGS = "TargetConfigName:Basic";

Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject) As %Status
{
	quit:'..IsDue($get(^CrunchCo.Humidity("lastPoll")), ..Now()) $$$OK
	quit ..Poll()
}

/// Send one poll request for the configured warehouse.
Method Poll() As %Status
{
	set ^CrunchCo.Humidity("lastPoll") = ..Now()
	set request = ##class(CrunchCo.Humidity.PollRequest).%New()
	set request.LocationId = ##class(CrunchCo.Config).Warehouse()
	quit ..SendRequestAsync(..TargetConfigName, request)
}

/// True when HumidityPollSeconds have passed since the last poll (always true before the first one).
/// Times are seconds; the clock only paces polling and is never used in a business rule.
ClassMethod IsDue(lastPoll As %String, now As %Integer) As %Boolean
{
	quit:lastPoll="" 1
	quit (now - lastPoll) >= ##class(CrunchCo.Config).Get("HumidityPollSeconds")
}

ClassMethod Now() As %Integer
{
	set ts = $ztimestamp
	quit ($piece(ts, ",") * 86400) + $piece($piece(ts, ",", 2), ".")
}

}
