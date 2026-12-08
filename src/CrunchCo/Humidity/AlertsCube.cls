/// Humidity alert episodes (F3) as a cube, so the open alerts of a warehouse can be an SCO Business KPI
/// (HumidityAlertsOpen, registered by CrunchCo.Dashboard.SCOKpis). One fact per CrunchCo.Humidity.Episode.
/// CrunchCo.Humidity.Monitor refreshes it whenever an alert opens or closes.
Class CrunchCo.Humidity.AlertsCube Extends %DeepSee.CubeDefinition [ DependsOn = CrunchCo.Humidity.Episode ]
{

Parameter CUBE = "HumidityAlerts";

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube name="HumidityAlerts" displayName="Sleigh Board humidity alerts"
  description="Humidity alert episodes by location and state (Open, Closed)"
  sourceClass="CrunchCo.Humidity.Episode" nullReplacement="None">

  <dimension name="Location" displayName="Location" hasAll="true" allCaption="All locations" allDisplayName="All locations">
    <hierarchy name="H1">
      <level name="Location" displayName="Location" sourceProperty="LocationId"/>
    </hierarchy>
  </dimension>

  <dimension name="AlertState" displayName="Alert state" hasAll="true" allCaption="All alerts" allDisplayName="All alerts">
    <hierarchy name="H1">
      <level name="State" displayName="State" sourceExpression="##class(CrunchCo.Humidity.AlertsCube).State(%source.ClosedAt)"/>
    </hierarchy>
  </dimension>

  <measure name="PeakHumidity" displayName="Peak humidity (%)" aggregate="MAX" type="number" sourceProperty="PeakValue"/>
</cube>
}

/// Open while the episode has no closing time, then Closed.
ClassMethod State(closedAt As %String) As %String
{
	quit $select(closedAt = "": "Open", 1: "Closed")
}

/// Rebuild the cube (a few rows). Errors are ignored: the next refresh or the installer rebuilds it.
ClassMethod Refresh()
{
	try {
		do ##class(%DeepSee.Utils).%BuildCube(..#CUBE, 0, 0)
	} catch {
	}
}

}
