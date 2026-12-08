/// Humidity readings returned by the weather operation: a JSON array of {time, kind, rh}.
Class CrunchCo.Humidity.FetchResponse Extends Ens.Response
{

/// fixture or open-meteo.
Property Source As %String(MAXLEN = 32);

Property ReadingsJSON As %String(MAXLEN = "");

}
