/// Adds the F3 hosts to SCO's running production (decision Q6), idempotently and without touching SCO's own
/// items. The change is saved to the production class so it survives a restart.
Class CrunchCo.Humidity.Production
{

Parameter PRODUCTION = "SC.Core.BP.SCDefaultProduction";

Parameter SSLCONFIG = "CrunchCo Open-Meteo";

/// CA bundle of the operating system (Ubuntu, in the SCO image).
Parameter SYSTEMCA = "/etc/ssl/certs/ca-certificates.crt";

/// A CA certificate goes into the CA file only if it stays valid for at least this many days.
Parameter CADAYS = 365;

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

/// TLS client configuration for Open-Meteo (live mode). Verifies the server with the system CA certificates of
/// CAFile. A configuration that still points at the system bundle (versions up to 1.1.0) moves to that file; any
/// other CA file was chosen by the administrator and stays.
ClassMethod SSL() As %Status
{
	new $namespace
	set sc = $$$OK
	try {
		set ca = ..CAFile()
		set $namespace = "%SYS"
		if ##class(Security.SSLConfigs).Exists(..#SSLCONFIG) {
			$$$ThrowOnError(##class(Security.SSLConfigs).Get(..#SSLCONFIG, .old))
			if (ca '= "") && ($get(old("CAFile")) = ..#SYSTEMCA) {
				set props("CAFile") = ca
				$$$ThrowOnError(##class(Security.SSLConfigs).Modify(..#SSLCONFIG, .props))
			}
			quit
		}
		set props("Description") = "Sleigh Board: HTTPS to api.open-meteo.com"
		set props("Type") = 0
		set props("Enabled") = 1
		if ca '= "" {
			set props("CAFile") = ca, props("VerifyPeer") = 1
		} else {
			set props("VerifyPeer") = 0
		}
		$$$ThrowOnError(##class(Security.SSLConfigs).Create(..#SSLCONFIG, .props))
	} catch ex {
		set sc = ex.AsStatus()
	}
	quit sc
}

/// Writes the CA file of the TLS configuration and returns its path, or "" without a system bundle: the system CA
/// certificates that stay valid for at least CADAYS more days. About a minute after it starts, IRIS checks the
/// certificates of every TLS configuration and raises an alert for an expired one, and the alert made the container
/// unhealthy: the image's bundle has a root that expired on 2026-11-27 (Entrust Root Certification Authority).
/// Real time on purpose, not the reference date: IRIS checks against the clock.
ClassMethod CAFile() As %String
{
	quit:'##class(%File).Exists(..#SYSTEMCA) ""
	set dir = ##class(%File).NormalizeDirectory("crunchco-sleigh-board", $system.Util.ManagerDirectory())
	do ##class(%File).CreateDirectoryChain(dir)
	set file = dir_"ca-certificates.pem"
	set h = $ztimestamp, limit = $zdatetime(($piece(h, ",") + ..#CADAYS)_","_$piece(h, ",", 2), 3, 1)
	set in = ##class(%Stream.FileCharacter).%New(), in.Filename = ..#SYSTEMCA
	do ##class(%File).Delete(file)
	set out = ##class(%Stream.FileCharacter).%New()
	$$$ThrowOnError(out.LinkToFile(file))
	set pem = ""
	while 'in.AtEnd {
		set line = $zstrip(in.ReadLine(), ">W"), pem = pem_line_$char(10)
		set:(line = "-----BEGIN CERTIFICATE-----") pem = line_$char(10)
		continue:(line '= "-----END CERTIFICATE-----")
		do:($system.Encryption.X509GetField(pem, "ValidityNotAfter") ]] limit) out.Write(pem)
		set pem = ""
	}
	$$$ThrowOnError(out.%Save())
	quit file
}

}
