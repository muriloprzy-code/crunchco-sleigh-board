/// F4.1: one fact per SCO lot (SC_Data.ProductInventory row), with its expiration bucket at the configured
/// reference date. Built by CrunchCo.Installer; rebuild after changing the reference date or the expiry window:
/// <example>do ##class(%DeepSee.Utils).%BuildCube("SleighInventory")</example>
Class CrunchCo.Dashboard.InventoryCube Extends %DeepSee.CubeDefinition [ DependsOn = CrunchCo.Dashboard.Inventory, ProcedureBlock ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube name="SleighInventory" displayName="Sleigh Board inventory"
  description="Stock by lot with the expiration bucket at the reference date, by product, lot and location"
  sourceClass="SC.Data.ProductInventory" nullReplacement="None" defaultListing="Lots">

  <dimension name="ExpiryBucket" displayName="Expiry bucket" hasAll="true" allCaption="All stock" allDisplayName="All stock">
    <hierarchy name="H1">
      <level name="Bucket" displayName="Bucket" sourceExpression="##class(CrunchCo.Dashboard.Inventory).Bucket(%source.expirationDate)">
        <property name="Order" displayName="Order" hidden="true" sort="asc" sourceExpression="##class(CrunchCo.Dashboard.Inventory).BucketOrder(%source.expirationDate)"/>
      </level>
    </hierarchy>
  </dimension>

  <dimension name="Location" displayName="Location" hasAll="true" allCaption="All locations" allDisplayName="All locations">
    <hierarchy name="H1">
      <level name="Location" displayName="Location" sourceProperty="siteLocationId"/>
    </hierarchy>
  </dimension>

  <dimension name="Product" displayName="Product" hasAll="true" allCaption="All products" allDisplayName="All products">
    <hierarchy name="H1">
      <level name="Product" displayName="Product" sourceExpression="##class(CrunchCo.Dashboard.Inventory).ProductName(%source.productId)"/>
    </hierarchy>
  </dimension>

  <dimension name="Lot" displayName="Lot" hasAll="true" allCaption="All lots" allDisplayName="All lots">
    <hierarchy name="H1">
      <level name="Lot" displayName="Lot" sourceProperty="uid"/>
    </hierarchy>
  </dimension>

  <measure name="Quantity" displayName="Quantity" aggregate="SUM" type="number" sourceProperty="quantity"/>
  <measure name="Lots" displayName="Lots" aggregate="SUM" type="integer" sourceExpression="1"/>

  <listing name="Lots" fieldList="uid AS Lot,productId AS Product,siteLocationId AS Location,expirationDate AS Expires,quantity AS Quantity"/>
</cube>
}

}
