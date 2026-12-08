/// Tests for CrunchCo.Config: defaults, validation and runtime changes without recompiling.
Class CrunchCo.Test.Config Extends %UnitTest.TestCase
{

/// Saved configuration, restored after each test.
Property Saved As %String [ MultiDimensional ];

Method OnBeforeOneTest(testname As %String) As %Status
{
	merge ..Saved = ^CrunchCo.Config
	quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
	kill ^CrunchCo.Config
	merge ^CrunchCo.Config = ..Saved
	quit $$$OK
}

Method TestDefaults()
{
	do ##class(CrunchCo.Config).Reset()
	do $$$AssertEquals(##class(CrunchCo.Config).Get("ReferenceDate"), "2026-12-11", "Reference date defaults to 2026-12-11")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("ExpiryWindowDays"), 21, "Expiry window defaults to 21 days")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumidityThreshold"), 70, "Humidity threshold defaults to 70%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("OnTimeTarget"), 90, "Supplier on-time target defaults to 90%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumiditySourceMode"), "offline", "Humidity source defaults to offline")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumidityPollSeconds"), 3600, "Humidity poll interval defaults to 1 hour")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("OnTimeWarningFloor"), 80, "On-time warning floor defaults to 80%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("WarehouseLocationId"), "LOC-WARE-001", "Warehouse defaults to the contest warehouse")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("DefaultLatitude"), 40.26407, "Fallback latitude defaults to the contest warehouse")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("DefaultLongitude"), -76.79541, "Fallback longitude defaults to the contest warehouse")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("SensitiveProducts"), "PART001,PART003,PART004,PART005,PART006", "Sensitive products default to cookies and candy canes")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("SalesOnTimeTarget"), 95, "Sales on-time target defaults to 95%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("SalesOnTimeWarningFloor"), 85, "Sales on-time warning floor defaults to 85%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("NearExpiryWarningPct"), 20, "Near-expiry OK limit defaults to 20%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("NearExpiryCriticalPct"), 35, "Near-expiry WARNING limit defaults to 35%")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("ShortageHorizonDays"), 7, "F5 shortage horizon defaults to 7 days")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("MondayActionLimit"), 7, "F5 to-do shows up to 7 actions")
}

Method TestSensitiveProductsValidation()
{
	do ##class(CrunchCo.Config).Reset()
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("SensitiveProducts", " PART009, PART001 "), "A list of real product ids is accepted")
	do $$$AssertEquals(##class(CrunchCo.Config).Get("SensitiveProducts"), "PART009,PART001", "Spaces are removed")
	for bad = "", "PART001,NOPE", "PART001,,PART003", "part001" {
		set sc = ##class(CrunchCo.Config).Set("SensitiveProducts", bad)
		do $$$AssertStatusNotOK(sc, "Rejects SensitiveProducts='"_bad_"'")
	}
	do $$$AssertEquals(##class(CrunchCo.Config).Get("SensitiveProducts"), "PART009,PART001", "Value unchanged after rejected sets")
	do $$$AssertStatusNotOK(##class(CrunchCo.Config).Set("DefaultLatitude", 91), "Latitude must be within -90..90")
	do $$$AssertStatusNotOK(##class(CrunchCo.Config).Set("DefaultLongitude", -181), "Longitude must be within -180..180")
	do ##class(CrunchCo.Config).Reset()
}

Method TestReferenceDateIsNotSystemDate()
{
	do ##class(CrunchCo.Config).Reset()
	set expected = $zdateh("2026-12-11", 3)
	do $$$AssertEquals(##class(CrunchCo.Config).ReferenceDate(), expected, "ReferenceDate() returns the configured date as $HOROLOG")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("ReferenceDate", "2027-01-05"))
	do $$$AssertEquals(##class(CrunchCo.Config).ReferenceDate(), $zdateh("2027-01-05", 3), "A new reference date applies without recompiling")
}

Method TestSetAndGet()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 75))
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumidityThreshold"), 75, "Changed threshold is read back")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumiditySourceMode", "live"))
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumiditySourceMode"), "live", "Changed source mode is read back")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumiditySourceMode", "mock"), "mock is a source mode")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityMockUrl", "http://localhost:8080/"))
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumidityMockUrl"), "http://localhost:8080", "Trailing slash dropped")
}

Method TestInvalidValuesAreRejected()
{
	set cases = $listbuild(
		$listbuild("ReferenceDate", "2026-13-40"),
		$listbuild("ReferenceDate", "12/11/2026"),
		$listbuild("ExpiryWindowDays", -1),
		$listbuild("ExpiryWindowDays", "abc"),
		$listbuild("HumidityThreshold", 101),
		$listbuild("OnTimeTarget", -5),
		$listbuild("HumiditySourceMode", "online"),
		$listbuild("HumidityMockUrl", "ftp://weather-mock"),
		$listbuild("HumidityMockUrl", "http://weather-mock/v1/forecast?x=1"),
		$listbuild("HumidityPollSeconds", 0),
		$listbuild("OnTimeWarningFloor", 120),
		$listbuild("WarehouseLocationId", ""),
		$listbuild("WarehouseLocationId", "NO-SUCH-LOCATION"),
		$listbuild("NoSuchSetting", 1))
	set ptr = 0
	while $listnext(cases, ptr, case) {
		set key = $list(case, 1), value = $list(case, 2)
		set before = ##class(CrunchCo.Config).Get(key)
		set sc = ##class(CrunchCo.Config).Set(key, value)
		do $$$AssertStatusNotOK(sc, "Rejects "_key_"="_value)
		do $$$AssertTrue($system.Status.GetErrorText(sc) [ "CONFIG_", "Error text carries a CONFIG_ code: "_$system.Status.GetErrorText(sc))
		do $$$AssertEquals(##class(CrunchCo.Config).Get(key), before, "Value of "_key_" is unchanged after a rejected Set")
	}
}

Method TestInitDefaultsKeepsChangedValues()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("HumidityThreshold", 80))
	do ##class(CrunchCo.Config).InitDefaults()
	do $$$AssertEquals(##class(CrunchCo.Config).Get("HumidityThreshold"), 80, "InitDefaults does not overwrite a value the user changed")
}

}
