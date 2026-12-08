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

/// Relative humidity (%) above which a humidity alert is raised.
Parameter HumidityThreshold = 70;

/// Supplier on-time delivery target (%). At or above: OK.
Parameter OnTimeTarget = 90;

/// Supplier on-time rate (%) at or above which the status is WARNING (below the target). Below it: CRITICAL.
Parameter OnTimeWarningFloor = 80;

/// The warehouse Sleigh Board shows (SC_Data.Location uid). The own test dataset lives in LOC-TEST-001.
Parameter WarehouseLocationId = "LOC-WARE-001";

/// Humidity source: "offline" (bundled fixture) or "live" (Open-Meteo).
Parameter HumiditySourceMode = "offline";

/// Seconds between humidity polls.
Parameter HumidityPollSeconds = 3600;

/// Every known setting, in display order.
Parameter KEYS = "ReferenceDate,ExpiryWindowDays,HumidityThreshold,OnTimeTarget,OnTimeWarningFloor,WarehouseLocationId,HumiditySourceMode,HumidityPollSeconds";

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

/// Reference date as a $HOROLOG day number.
ClassMethod ReferenceDate() As %Integer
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
		quit:'$listfind($listbuild("offline", "live"), value) ..Error("CONFIG_INVALID_VALUE", "HumiditySourceMode must be 'offline' or 'live', got '"_value_"'")
		quit $$$OK
	}
	if key = "WarehouseLocationId" {
		set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Location WHERE uid = ?", value)
		quit:(value = "")||('rs.%Next())||(rs.%GetData(1) = 0) ..Error("CONFIG_UNKNOWN_LOCATION", "WarehouseLocationId must be an SC_Data.Location uid, got '"_value_"'")
		quit $$$OK
	}
	// Numeric settings: key -> min^max
	set range("ExpiryWindowDays") = "0^365"
	set range("HumidityThreshold") = "0^100"
	set range("OnTimeTarget") = "0^100"
	set range("OnTimeWarningFloor") = "0^100"
	set range("HumidityPollSeconds") = "60^86400"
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
