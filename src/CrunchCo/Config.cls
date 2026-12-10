/// Single place for Sleigh Board settings.
/// Values live in ^CrunchCo.Config, so they can be changed at runtime without recompiling.
/// Defaults are the class parameters below.
/// <example>
/// write ##class(CrunchCo.Config).Get("HumidityThreshold")
/// do ##class(CrunchCo.Config).Set("ReferenceDate", "2026-12-14")
/// </example>
Class CrunchCo.Config
{

/// Business "today". Never use the system date in business rules.
Parameter ReferenceDate = "2026-12-11";

/// Lots expiring within this many days cannot be shipped to stores in time.
Parameter ExpiryWindowDays = 21;

/// Relative humidity (%) at or above which a humidity alert is raised (current or forecast, decision Q13/Q14).
/// The alert closes when both fall below this value minus 5 points (hysteresis).
Parameter HumidityThreshold = 70;

/// Supplier on-time delivery target (%). At or above: OK.
Parameter OnTimeTarget = 90;

/// Supplier on-time rate (%) at or above which the status is WARNING (below the target). Below it: CRITICAL.
Parameter OnTimeWarningFloor = 80;

/// The warehouse Sleigh Board shows (SC_Data.Location uid). The own test dataset lives in LOC-TEST-001.
Parameter WarehouseLocationId = "LOC-WARE-001";

/// Humidity source: "mock" (the weather-mock container started by docker compose, an Open-Meteo stand-in at
/// HumidityMockUrl), "live" (Open-Meteo on the internet) or "offline" (readings bundled in the database, for IPM
/// installs with no weather service). The Docker image sets "mock".
Parameter HumiditySourceMode = "offline";

/// Base URL of the Open-Meteo stand-in used in "mock" mode (the docker compose service weather-mock).
Parameter HumidityMockUrl = "http://weather-mock";

/// Seconds between humidity polls.
Parameter HumidityPollSeconds = 3600;

/// Warehouse latitude used when the SCO location has no coordinates (F3.1). Default: CrunchCo Distribution
/// Center, Harrisburg, PA, as in the contest dataset.
Parameter DefaultLatitude = 40.26407;

/// Warehouse longitude used when the SCO location has no coordinates (F3.1).
Parameter DefaultLongitude = -76.79541;

/// Humidity-sensitive products (SC_Data.Product uids, comma-separated) listed in humidity issues (F3.6).
/// Default: every cookie product and the candy canes (decision Q15).
Parameter SensitiveProducts = "PART001,PART003,PART004,PART005,PART006";

/// Sales orders on-time target (%), F4.3. At or above: OK.
Parameter SalesOnTimeTarget = 95;

/// Sales orders on-time rate (%) at or above which the status is WARNING (below the target). Below it: CRITICAL.
Parameter SalesOnTimeWarningFloor = 85;

/// Near-expiry stock (%) up to which the status is OK, F4.2 (lower is better).
Parameter NearExpiryWarningPct = 20;

/// Near-expiry stock (%) up to which the status is WARNING; above it: CRITICAL.
Parameter NearExpiryCriticalPct = 35;

/// F5: days after the reference date whose committed sales orders count for "will the baskets ship?" (decision Q20).
Parameter ShortageHorizonDays = 7;

/// F5.6: most actions in Sam's Monday to-do.
Parameter MondayActionLimit = 7;

/// Every known setting, in display order.
Parameter KEYS = "ReferenceDate,ExpiryWindowDays,HumidityThreshold,OnTimeTarget,OnTimeWarningFloor,WarehouseLocationId,HumiditySourceMode,HumidityPollSeconds,DefaultLatitude,DefaultLongitude,SensitiveProducts,SalesOnTimeTarget,SalesOnTimeWarningFloor,NearExpiryWarningPct,NearExpiryCriticalPct,ShortageHorizonDays,MondayActionLimit,HumidityMockUrl";

/// Current value of a setting: the stored value, or its default.
ClassMethod Get(key As %String) As %String
{
	quit:'..IsKey(key) ""
	quit $get(^CrunchCo.Config(key), ..Default(key))
}

/// Validate and store a setting. Returns an error status with a CONFIG_* code when the value is rejected.
ClassMethod Set(key As %String, value As %String) As %Status
{
	set sc = ..Validate(key, .value)
	quit:$$$ISERR(sc) sc
	set ^CrunchCo.Config(key) = value
	quit $$$OK
}

/// Store defaults for settings that have no value yet. Values the user changed are kept.
ClassMethod InitDefaults()
{
	set keys = $listfromstring(..#KEYS, ",")
	set ptr = 0
	while $listnext(keys, ptr, key) {
		set:'$data(^CrunchCo.Config(key)) ^CrunchCo.Config(key) = ..Default(key)
	}
}

/// Restore every setting to its default.
ClassMethod Reset()
{
	kill ^CrunchCo.Config
	do ..InitDefaults()
}

/// The configured warehouse (SC_Data.Location uid).
ClassMethod Warehouse() As %String
{
	quit ..Get("WarehouseLocationId")
}

/// Reference date as a $HOROLOG day number. In SQL (views of CrunchCo_BI): CAST(CrunchCo.Config_ReferenceDate() AS DATE).
ClassMethod ReferenceDate() As %Integer [ SqlProc ]
{
	quit $zdateh(..Get("ReferenceDate"), 3)
}

/// Strict YYYY-MM-DD parser: the $HOROLOG day, or "" when the value is not a real calendar date.
ClassMethod ParseDate(value As %String) As %String
{
	quit:value'?4N1"-"2N1"-"2N ""
	set h = $zdateh(value, 3, , , , , , , "")
	quit:(h = "")||($zdate(h, 3) '= value) ""
	quit h
}

ClassMethod IsKey(key As %String) As %Boolean
{
	quit ($length(key) > 0) && ($listfind($listfromstring(..#KEYS, ","), key) > 0)
}

ClassMethod Default(key As %String) As %String [ Private ]
{
	quit $parameter($classname(), key)
}

/// Check a value for a key; normalizes numbers in place.
ClassMethod Validate(key As %String, ByRef value As %String) As %Status [ Private ]
{
	quit:'..IsKey(key) ..Error("CONFIG_UNKNOWN_KEY", "Unknown setting '"_key_"'")
	if key = "ReferenceDate" {
		quit:..ParseDate(value)="" ..Error("CONFIG_INVALID_DATE", "ReferenceDate must be a valid YYYY-MM-DD date, got '"_value_"'")
		quit $$$OK
	}
	if key = "HumiditySourceMode" {
		quit:'$listfind($listbuild("offline", "live", "mock"), value) ..Error("CONFIG_INVALID_VALUE", "HumiditySourceMode must be 'offline', 'live' or 'mock', got '"_value_"'")
		quit $$$OK
	}
	if key = "HumidityMockUrl" {
		set value = $zstrip(value, "<>W")
		set:$extract(value, *)="/" value = $extract(value, 1, *-1)
		quit:(value '? 1"http"0.1"s"1"://"1.E)||(value [ "?")||(value [ " ") ..Error("CONFIG_INVALID_VALUE", "HumidityMockUrl must be an http(s) base URL such as http://weather-mock, got '"_value_"'")
		quit $$$OK
	}
	if key = "WarehouseLocationId" {
		set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Location WHERE uid = ?", value)
		quit:(value = "")||('rs.%Next())||(rs.%GetData(1) = 0) ..Error("CONFIG_UNKNOWN_LOCATION", "WarehouseLocationId must be an SC_Data.Location uid, got '"_value_"'")
		quit $$$OK
	}
	if key = "SensitiveProducts" {
		set value = $zstrip($translate(value, " "), "<>", ",")
		quit:value="" ..Error("CONFIG_INVALID_VALUE", "SensitiveProducts must list at least one product id")
		set bad = ""
		for i = 1:1:$length(value, ",") {
			set id = $piece(value, ",", i)
			set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Product WHERE %EXACT(uid) = ?", id)
			if (id = "")||('rs.%Next())||(rs.%GetData(1) = 0) { set bad = "["_id_"]" quit }
		}
		set id = $extract(bad, 2, *-1)
		quit:bad'="" ..Error("CONFIG_UNKNOWN_PRODUCT", "SensitiveProducts: '"_id_"' is not an SC_Data.Product uid")
		quit $$$OK
	}
	// Numeric settings: key -> min^max
	set range("ExpiryWindowDays") = "0^365"
	set range("HumidityThreshold") = "0^100"
	set range("OnTimeTarget") = "0^100"
	set range("OnTimeWarningFloor") = "0^100"
	set range("HumidityPollSeconds") = "60^86400"
	set range("DefaultLatitude") = "-90^90"
	set range("SalesOnTimeTarget") = "0^100"
	set range("SalesOnTimeWarningFloor") = "0^100"
	set range("NearExpiryWarningPct") = "0^100"
	set range("NearExpiryCriticalPct") = "0^100"
	set range("DefaultLongitude") = "-180^180"
	set range("ShortageHorizonDays") = "1^60"
	set range("MondayActionLimit") = "1^20"
	quit:'$isvalidnum(value) ..Error("CONFIG_INVALID_NUMBER", key_" must be a number, got '"_value_"'")
	set value = +value
	set min = $piece(range(key), "^", 1), max = $piece(range(key), "^", 2)
	quit:(value < min)||(value > max) ..Error("CONFIG_OUT_OF_RANGE", key_" must be between "_min_" and "_max_", got "_value)
	quit $$$OK
}

ClassMethod Error(code As %String, message As %String) As %Status [ Private ]
{
	quit $$$ERROR($$$GeneralError, code_": "_message)
}

}
