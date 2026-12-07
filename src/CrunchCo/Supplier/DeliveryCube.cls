/// F1.1 / F1.2: one fact per SCO supply shipment, classified with the F1 rules in CrunchCo.Supplier.Metrics
/// at the configured reference date. Built by CrunchCo.Installer; rebuild after changing the reference date:
/// <example>do ##class(%DeepSee.Utils).%BuildCube("SupplierDeliveries")</example>
Class CrunchCo.Supplier.DeliveryCube Extends %DeepSee.CubeDefinition [ DependsOn = CrunchCo.Supplier.Metrics, ProcedureBlock ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube name="SupplierDeliveries" displayName="Supplier deliveries"
  description="Supply shipments with on-time status against the promised (requested) date, by supplier, product, warehouse and promised week or month"
  sourceClass="SC.Data.SupplyShipment" nullReplacement="None" defaultListing="Deliveries">

  <dimension name="Supplier" displayName="Supplier" hasAll="true" allCaption="All suppliers" allDisplayName="All suppliers">
    <hierarchy name="H1">
      <level name="Supplier" displayName="Supplier" sourceExpression="##class(CrunchCo.Supplier.Metrics).SupplierName(%source.supplierId)"/>
    </hierarchy>
  </dimension>

  <dimension name="Product" displayName="Product" hasAll="true" allCaption="All products" allDisplayName="All products">
    <hierarchy name="H1">
      <level name="Product" displayName="Product" list="true" sourceExpression="##class(CrunchCo.Supplier.Metrics).ShipmentProducts(%source.uid)"/>
    </hierarchy>
  </dimension>

  <dimension name="Warehouse" displayName="Warehouse" hasAll="true" allCaption="All warehouses" allDisplayName="All warehouses">
    <hierarchy name="H1">
      <level name="Warehouse" displayName="Warehouse" sourceProperty="destinationLocationId"/>
    </hierarchy>
  </dimension>

  <dimension name="PromisedDate" displayName="Promised date" type="time" sourceProperty="requestedTimeOfArrival" hasAll="true" allCaption="All dates" allDisplayName="All dates">
    <hierarchy name="H1">
      <level name="Month" displayName="Month" timeFunction="MonthYear"/>
    </hierarchy>
    <hierarchy name="H2">
      <level name="Week" displayName="Week" timeFunction="WeekYear"/>
    </hierarchy>
  </dimension>

  <dimension name="DeliveryStatus" displayName="Delivery status" hasAll="true" allCaption="All statuses" allDisplayName="All statuses">
    <hierarchy name="H1">
      <level name="Status" displayName="Status" sourceExpression="##class(CrunchCo.Supplier.Metrics).FactStatus(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival)"/>
    </hierarchy>
  </dimension>

  <dimension name="Counted" displayName="Counted in on-time rate" hasAll="true" allCaption="All" allDisplayName="All">
    <hierarchy name="H1">
      <level name="Counted" displayName="Counted" sourceExpression="##class(CrunchCo.Supplier.Metrics).FactCounted(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival)"/>
    </hierarchy>
  </dimension>

  <measure name="TotalDeliveries" displayName="Deliveries" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactIsCounted(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival)"/>
  <measure name="OnTimeDeliveries" displayName="On-time deliveries" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactIs(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival,&quot;OnTime&quot;)"/>
  <measure name="LateDeliveries" displayName="Late deliveries" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactIs(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival,&quot;Late&quot;)"/>
  <measure name="AtRiskDeliveries" displayName="Shipments at risk" aggregate="SUM" type="integer"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactIs(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival,&quot;AtRisk&quot;)"/>
  <measure name="AvgDelayDays" displayName="Average delay (days, late deliveries)" aggregate="AVG" type="number" formatString="#.##"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactLateDays(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival)"/>
  <measure name="MaxDelayDays" displayName="Max delay (days)" aggregate="MAX" type="number"
    sourceExpression="##class(CrunchCo.Supplier.Metrics).FactLateDays(%source.uid,%source.actualTimeOfArrival,%source.requestedTimeOfArrival)"/>

  <calculatedMember name="OnTimeRate" displayName="On-time rate (%)" dimension="Measures" formatString="#.#"
    valueExpression="IIF([Measures].[TotalDeliveries]=0,&quot;&quot;,100*[Measures].[OnTimeDeliveries]/[Measures].[TotalDeliveries])"/>

  <listing name="Deliveries" fieldList="uid AS Shipment,supplierId AS Supplier,destinationLocationId AS Warehouse,requestedTimeOfArrival AS Promised,actualTimeOfArrival AS Arrived,status AS Status"/>
</cube>
}

}
