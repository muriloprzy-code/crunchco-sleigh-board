/// One humidity alert episode for a warehouse: opened when the current or forecast humidity reaches the
/// threshold, closed when both fall below threshold - 5. Each episode has exactly one SCO issue (F3.3).
Class CrunchCo.Humidity.Episode Extends %Persistent
{

Property LocationId As %String(MAXLEN = 256) [ Required ];

/// SC_Data.Issue uid.
Property IssueId As %String(MAXLEN = 256) [ Required ];

/// Time of the observed reading that opened the episode.
Property OpenedAt As %TimeStamp [ Required ];

/// Time of the observed reading that closed it; empty while open.
Property ClosedAt As %TimeStamp;

/// Value (current or forecast) that opened it.
Property OpenValue As %Numeric(SCALE = 1);

/// Highest value (current or forecast) seen during the episode.
Property PeakValue As %Numeric(SCALE = 1);

Index LocationIdx On LocationId;

/// Open episode of a location, or "".
ClassMethod OpenFor(location As %String) As CrunchCo.Humidity.Episode
{
	set id = ""
	&sql(SELECT TOP 1 ID INTO :id FROM CrunchCo_Humidity.Episode WHERE LocationId = :location AND ClosedAt IS NULL ORDER BY ID DESC)
	quit:SQLCODE'=0 ""
	quit ..%OpenId(id)
}

Storage Default
{
<Data name="EpisodeDefaultData">
<Value name="1">
<Value>%%CLASSNAME</Value>
</Value>
<Value name="2">
<Value>LocationId</Value>
</Value>
<Value name="3">
<Value>IssueId</Value>
</Value>
<Value name="4">
<Value>OpenedAt</Value>
</Value>
<Value name="5">
<Value>ClosedAt</Value>
</Value>
<Value name="6">
<Value>OpenValue</Value>
</Value>
<Value name="7">
<Value>PeakValue</Value>
</Value>
</Data>
<DataLocation>^CrunchCo.Humidity.EpisodeD</DataLocation>
<DefaultData>EpisodeDefaultData</DefaultData>
<IdLocation>^CrunchCo.Humidity.EpisodeD</IdLocation>
<IndexLocation>^CrunchCo.Humidity.EpisodeI</IndexLocation>
<StreamLocation>^CrunchCo.Humidity.EpisodeS</StreamLocation>
<Type>%Storage.Persistent</Type>
}

}
