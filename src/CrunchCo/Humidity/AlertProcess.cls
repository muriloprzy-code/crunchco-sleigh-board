/// F3 business process: gets readings from the weather operation, then lets CrunchCo.Humidity.Monitor store
/// them and open or close the SCO issue. A source failure is recorded (data marked stale) and the process
/// still completes, so one bad response never stops the production (F3.4).
Class CrunchCo.Humidity.AlertProcess Extends Ens.BusinessProcess
{

Property OperationName As Ens.DataType.ConfigName [ InitialExpression = "CrunchCo Open-Meteo" ];

Property TimeoutSeconds As %Integer [ InitialExpression = 60 ];

Parameter SETTINGS = "OperationName:Basic,TimeoutSeconds:Basic";

Method OnRequest(request As CrunchCo.Humidity.PollRequest, Output response As Ens.Response) As %Status
{
	set location = request.LocationId
	set:location="" location = ##class(CrunchCo.Config).Warehouse()
	set mode = ##class(CrunchCo.Config).Get("HumiditySourceMode")
	set coords = ##class(CrunchCo.Humidity.Monitor).Coordinates(location)
	set fetch = ##class(CrunchCo.Humidity.FetchRequest).%New()
	set fetch.LocationId = location, fetch.Mode = mode
	set fetch.Latitude = coords.latitude, fetch.Longitude = coords.longitude
	set sc = ..SendRequestSync(..OperationName, fetch, .reply, ..TimeoutSeconds)
	if $$$ISOK(sc) && '$isobject($get(reply)) {
		set sc = $$$ERROR($$$GeneralError, "HUMIDITY_SOURCE_ERROR: no reply from "_..OperationName_" within "_..TimeoutSeconds_" s")
	}
	set readings = "", source = $case(mode, "offline": "fixture", "mock": "mock", : "open-meteo")
	if $$$ISOK(sc) {
		set source = reply.Source
		try {
			set readings = ##class(%DynamicArray).%FromJSON(reply.ReadingsJSON)
		} catch ex {
			set sc = ex.AsStatus()
		}
	}
	set state = ##class(CrunchCo.Humidity.Monitor).Process(location, sc, readings, source)
	if state.lastAction = "failed" {
		$$$LOGWARNING("Humidity poll failed for "_location_", keeping the last reading: "_state.lastError)
	} elseif state.lastAction '= "none" {
		$$$LOGINFO("Humidity alert "_state.lastAction_" for "_location_": "_state.current_"% (issue "_state.issueId_")")
	}
	quit $$$OK
}

}
