/// One relative-humidity value for a warehouse (F3, table HumidityReading).
/// Kind is "observed" (the current value of a poll) or "forecast". A reading is unique per location,
/// time and kind: a newer forecast for the same hour replaces the older one.
Class CrunchCo.Humidity.Reading Extends %Persistent [ SqlTableName = HumidityReading ]
{

Property LocationId As %String(MAXLEN = 256) [ Required ];

Property ReadingTime As %TimeStamp [ Required ];

Property RelativeHumidity As %Numeric(MAXVAL = 100, MINVAL = 0, SCALE = 1) [ Required ];

Property Kind As %String(VALUELIST = ",observed,forecast") [ Required ];

/// Where it came from: fixture (offline), open-meteo (live) or test.
Property Source As %String(MAXLEN = 32) [ Required ];

/// When it was stored (audit only; never used in business rules).
Property StoredAt As %TimeStamp [ InitialExpression = {$zdatetime($ztimestamp, 3)} ];

Index LocationTimeKind On (LocationId, ReadingTime, Kind) [ Unique ];

/// Insert or update one reading.
ClassMethod Upsert(location As %String, time As %String, kind As %String, rh As %Numeric, source As %String) As %Status
{
	set reading = ..LocationTimeKindOpen(location, time, kind)
	set:'$isobject(reading) reading = ..%New(), reading.LocationId = location, reading.ReadingTime = time, reading.Kind = kind
	set reading.RelativeHumidity = rh
	set reading.Source = source
	set reading.StoredAt = $zdatetime($ztimestamp, 3)
	quit reading.%Save()
}

Storage Default
{
<Data name="ReadingDefaultData">
<Value name="1">
<Value>%%CLASSNAME</Value>
</Value>
<Value name="2">
<Value>LocationId</Value>
</Value>
<Value name="3">
<Value>ReadingTime</Value>
</Value>
<Value name="4">
<Value>RelativeHumidity</Value>
</Value>
<Value name="5">
<Value>Kind</Value>
</Value>
<Value name="6">
<Value>Source</Value>
</Value>
<Value name="7">
<Value>StoredAt</Value>
</Value>
</Data>
<DataLocation>^CrunchCo.Humidity.ReadingD</DataLocation>
<DefaultData>ReadingDefaultData</DefaultData>
<IdLocation>^CrunchCo.Humidity.ReadingD</IdLocation>
<IndexLocation>^CrunchCo.Humidity.ReadingI</IndexLocation>
<StreamLocation>^CrunchCo.Humidity.ReadingS</StreamLocation>
<Type>%Storage.Persistent</Type>
}

}
