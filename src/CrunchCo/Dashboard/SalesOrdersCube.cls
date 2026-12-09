/// F4.3: one fact per SCO sales order, classified with CrunchCo.Dashboard.SalesOrders at the configured reference
/// date (OnTime, Late, Pending, NotDue, NoCommittedDate, NoShipDate). Rebuild after changing the reference date:
/// <example>do ##class(%DeepSee.Utils).%BuildCube("SleighSalesOrders")</example>
Class CrunchCo.Dashboard.SalesOrdersCube Extends %DeepSee.CubeDefinition [ DependsOn = CrunchCo.Dashboard.SalesOrders, ProcedureBlock ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube name="SleighSalesOrders" displayName="Sleigh Board sales orders"
  description="Sales orders with their timeliness at the reference date (on time, late, pending, not due)"
  sourceClass="SC.Data.SalesOrder" nullReplacement="None" defaultListing="Orders">

  <dimension name="Timeliness" displayName="Timeliness" hasAll="true" allCaption="All orders" allDisplayName="All orders">
    <hierarchy name="H1">
      <level name="Timeliness" displayName="Timeliness" sourceExpression="##class(CrunchCo.Dashboard.SalesOrders).ClassifyOrder(%source.uid)"/>
    </hierarchy>
  </dimension>

  <dimension name="OrderStatus" displayName="Order status" hasAll="true" allCaption="All statuses" allDisplayName="All statuses">
    <hierarchy name="H1">
      <level name="OrderStatus" displayName="Order status" sourceProperty="orderStatus"/>
    </hierarchy>
  </dimension>

  <dimension name="CommittedShipDate" displayName="Committed ship date" type="time" sourceProperty="committedShipDate" hasAll="true" allCaption="All dates" allDisplayName="All dates">
    <hierarchy name="H1">
      <level name="Month" displayName="Month" timeFunction="MonthYear"/>
    </hierarchy>
  </dimension>

  <measure name="OnTimeSalesOrders" displayName="On-time orders" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Dashboard.SalesOrders).Is(%source.uid,&quot;OnTime&quot;)"/>
  <measure name="LateSalesOrders" displayName="Late orders" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Dashboard.SalesOrders).Is(%source.uid,&quot;Late&quot;)"/>
  <measure name="PendingSalesOrders" displayName="Pending orders" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Dashboard.SalesOrders).Is(%source.uid,&quot;Pending&quot;)"/>

  <calculatedMember name="OnTimePct" displayName="On-time orders (%)" dimension="Measures" formatString="#.#"
    valueExpression="IIF([Measures].[OnTimeSalesOrders]+[Measures].[LateSalesOrders]=0,&quot;&quot;,100*[Measures].[OnTimeSalesOrders]/([Measures].[OnTimeSalesOrders]+[Measures].[LateSalesOrders]))"/>

  <listing name="Orders" fieldList="uid AS SalesOrder,customerId AS Customer,orderStatus AS Status,committedShipDate AS Committed,orderValue AS Value"/>
</cube>
}

/// Loads every ship date with one query before the facts are processed (see SalesOrders.LoadShipDays).
ClassMethod %OnBuildCube(pFactList As %List = "") As %Status
{
	quit ##class(CrunchCo.Dashboard.SalesOrders).LoadShipDays()
}

ClassMethod %OnAfterBuildCube(pBuildStatus As %Status, pBuildErrors As %Boolean = 0) As %Status
{
	do ##class(CrunchCo.Dashboard.SalesOrders).DropShipDays()
	quit $$$OK
}
}
