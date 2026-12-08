/// Adds the F3 hosts to SCO's running production (decision Q6), idempotently and without touching SCO's own
/// items. The change is saved to the production class so it survives a restart.
Class CrunchCo.Humidity.Production
{

Parameter PRODUCTION = "SC.Core.BP.SCDefaultProduction";

Parameter SSLCONFIG = "CrunchCo Open-Meteo";

/// Create or update the hosts, then apply the change to the running production.
ClassMethod Install() As %Status
{
	set sc = $$$OK
	try {
		$$$ThrowOnError(..SSL())
		set production = ##class(Ens.Config.Production).%OpenId(..#PRODUCTION, , .sc)
		$$$ThrowOnError(sc)
		set service = ..Item(production, "CrunchCo Humidity Poll", "CrunchCo.Humidity.PollService", "Sleigh Board: polls warehouse humidity every HumidityPollSeconds")
		do ..Setting(service, "Host", "TargetConfigName", "CrunchCo Humidity Alert")
		do ..Setting(service, "Adapter", "CallInterval", 60)
		set process = ..Item(production, "CrunchCo Humidity Alert", "CrunchCo.Humidity.AlertProcess", "Sleigh Board: compares humidity with the threshold and raises SCO issues")
		do ..Setting(process, "Host", "OperationName", "CrunchCo Open-Meteo")
		set operation = ..Item(production, "CrunchCo Open-Meteo", "CrunchCo.Humidity.WeatherOperation", "Sleigh Board: humidity readings (offline fixture or Open-Meteo)")
		do ..Setting(operation, "Adapter", "HTTPServer", ##class(CrunchCo.Humidity.OpenMeteo).#SERVER)
		do ..Setting(operation, "Adapter", "HTTPPort", 443)
		do ..Setting(operation, "Adapter", "SSLConfig", ..#SSLCONFIG)
		do ..Setting(operation, "Adapter", "ResponseTimeout", 20)
		do ..Setting(operation, "Host", "FailureTimeout", 30)
		$$$ThrowOnError(production.%Save())
		$$$ThrowOnError(production.SaveToClass())
		if ##class(Ens.Director).GetActiveProductionName() = ..#PRODUCTION {
			$$$ThrowOnError(##class(Ens.Director).UpdateProduction(60))
		}
	} catch ex {
		set sc = ex.AsStatus()
	}
	quit sc
}

ClassMethod Item(production As Ens.Config.Production, name As %String, class As %String, comment As %String) As Ens.Config.Item [ Private ]
{
	for i = 1:1:production.Items.Count() {
		set item = production.Items.GetAt(i)
		quit:item.Name=name
		set item = ""
	}
	if '$isobject($get(item)) {
		set item = ##class(Ens.Config.Item).%New()
		set item.Name = name
		do production.Items.Insert(item)
	}
	set item.ClassName = class
	set item.Category = "CrunchCo"
	set item.Comment = comment
	set item.PoolSize = 1
	set item.Enabled = 1
	quit item
}

ClassMethod Setting(item As Ens.Config.Item, target As %String, name As %String, value As %String) [ Private ]
{
	for i = 1:1:item.Settings.Count() {
		set setting = item.Settings.GetAt(i)
		if (setting.Name = name) && (setting.Target = target) { set setting.Value = value quit }
		set setting = ""
	}
	quit:$isobject($get(setting))
	set setting = ##class(Ens.Config.Setting).%New()
	set setting.Target = target, setting.Name = name, setting.Value = value
	do item.Settings.Insert(setting)
}

/// TLS client configuration for Open-Meteo (live mode). Verifies the server with the system CA bundle.
ClassMethod SSL() As %Status
{
	new $namespace
	set $namespace = "%SYS"
	quit:##class(Security.SSLConfigs).Exists(..#SSLCONFIG) $$$OK
	set props("Description") = "Sleigh Board: HTTPS to api.open-meteo.com"
	set props("Type") = 0
	set props("Enabled") = 1
	set ca = "/etc/ssl/certs/ca-certificates.crt"
	if ##class(%File).Exists(ca) {
		set props("CAFile") = ca, props("VerifyPeer") = 1
	} else {
		set props("VerifyPeer") = 0
	}
	quit ##class(Security.SSLConfigs).Create(..#SSLCONFIG, .props)
}

}
