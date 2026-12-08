/// Ask the weather operation for humidity readings.
Class CrunchCo.Humidity.FetchRequest Extends Ens.Request
{

Property LocationId As %String(MAXLEN = 256);

Property Latitude As %Numeric(SCALE = 6);

Property Longitude As %Numeric(SCALE = 6);

/// offline (bundled fixture), live (Open-Meteo) or mock (the weather-mock container).
Property Mode As %String(VALUELIST = ",offline,live,mock");

}
