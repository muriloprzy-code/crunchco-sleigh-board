/// F4.1 / F4.2: expiration buckets of a lot at the reference date (decisions Q8 and Q18).
/// Expired: day before the reference date. Under N days: fewer than ExpiryWindowDays (N) left, the lots F2 cannot
/// ship. N to 45 days. Over 45 days. A lot with exactly N days left is fine, as in F2.
Class CrunchCo.Dashboard.Inventory
{

Parameter LONGDAYS = 45;

/// Bucket names in display order.
ClassMethod BucketNames() As %List
{
	set window = ##class(CrunchCo.Config).Get("ExpiryWindowDays")
	quit $lb("Expired", "Under "_window_" days", window_" to "_..#LONGDAYS_" days", "Over "_..#LONGDAYS_" days")
}

/// Bucket of an SCO expiration timestamp at the configured reference date.
ClassMethod Bucket(expiration As %String) As %String
{
	set names = ..BucketNames()
	set day = ##class(CrunchCo.Config).ParseDate($piece(expiration, " "))
	quit:day="" $list(names, 1)
	set left = day - ##class(CrunchCo.Config).ReferenceDate()
	quit:left<0 $list(names, 1)
	quit:left<##class(CrunchCo.Config).Get("ExpiryWindowDays") $list(names, 2)
	quit:left<=..#LONGDAYS $list(names, 3)
	quit $list(names, 4)
}

/// Sort key so the buckets show in order (1 to 4).
ClassMethod BucketOrder(expiration As %String) As %Integer
{
	quit $listfind(..BucketNames(), ..Bucket(expiration))
}

ClassMethod ProductName(productId As %String) As %String
{
	set name = ""
	&sql(SELECT name INTO :name FROM SC_Data.Product WHERE uid = :productId)
	quit $select(SQLCODE = 0: name, 1: productId)
}

}
