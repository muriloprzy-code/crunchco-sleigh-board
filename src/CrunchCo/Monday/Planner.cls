/// F5 planning rules on plain local arrays, with no SQL, so each rule can be tested with small cases.
/// CrunchCo.Monday.Service reads SCO into these arrays and turns the results into Sam's Monday to-do.
/// Days are $HOROLOG day numbers; ref is the reference date and window the ExpiryWindowDays setting.
Class CrunchCo.Monday.Planner
{

/// Expiry day used for stock still in transit: its lots are not known yet, so it is assumed fresh.
Parameter FRESH = 999999;

/// Decisions Q20 to Q22: which basket lines can be built in time, in committed-day order.
/// <p>supply(itemId, n) = $lb(availableDay, expiryDay, quantity, kind, source, supplierId, late)
/// <br>&nbsp; kind "LOT" (stock on hand: availableDay = ref) or "SHIPMENT" (in transit: availableDay = the ETA day,
/// or ref when the ETA is already past; expiryDay = FRESH; late = 1 when the ETA is before ref).
/// Quantities left after the allocation are written back.
/// <br>lines(n) = $lb(orderId, lineNumber, productId, units, committedDay): basket lines still to ship.
/// <br>bom(productId, itemId) = quantity of the item in one basket.</p>
/// <p>A line ships on its committed day, or on ref when that day is past. A unit of supply serves it when it is
/// available by that day and still has window days left then (the F2 rule). A line is built whole or not at all:
/// <ul><li>READY: every part comes from stock on hand;</li>
/// <li>WAITING: it needs stock still in transit that arrives in time;</li>
/// <li>AT_RISK: some part is short. Nothing is reserved for it; the first short part (by item id) blocks it.</li></ul>
/// Supply is used first expired, first out. An order takes the worst status of its lines.</p>
/// Result:
/// <br>result("line", n) = $lb(status, blockingItem)
/// <br>result("order", orderId) = status
/// <br>result("short", itemId) = units of the item that AT_RISK lines short on it need
/// <br>result("blocked", itemId) = baskets (units) blocked by the item; result("blockedOrders", itemId, orderId) = ""
/// <br>result("lateLines", itemId, n) = units: line n needs a late shipment of the item
/// <br>result("left", itemId) = units left that could still serve a line shipping on lastDay (default ref)
ClassMethod Allocate(ByRef supply, ByRef lines, ByRef bom, ref As %Integer, window As %Integer, Output result, lastDay As %Integer = "")
{
	kill result
	// FEFO index per item: expiry day, then available day, then entry number.
	set item = ""
	for {
		set item = $order(supply(item))
		quit:item=""
		set n = ""
		for {
			set n = $order(supply(item, n), 1, s)
			quit:n=""
			set fefo(item, $list(s, 2), $list(s, 1), n) = ""
		}
	}
	// Committed day, then order id, then line number.
	set n = ""
	for {
		set n = $order(lines(n), 1, line)
		quit:n=""
		set order($list(line, 5), $list(line, 1)_" ", $list(line, 2), n) = ""
	}
	set rank = $lb("READY", "WAITING", "AT_RISK")
	set day = ""
	for {
		set day = $order(order(day))
		quit:day=""
		set orderKey = ""
		for {
			set orderKey = $order(order(day, orderKey))
			quit:orderKey=""
			set lineNo = ""
			for {
				set lineNo = $order(order(day, orderKey, lineNo))
				quit:lineNo=""
				set n = ""
				for {
					set n = $order(order(day, orderKey, lineNo, n))
					quit:n=""
					set line = lines(n), orderId = $list(line, 1), product = $list(line, 3), units = $list(line, 4)
					set shipDay = $select(day < ref: ref, 1: day)
					set status = ..BuildLine(.supply, .fefo, .bom, product, units, shipDay, window, .blocking, .short, .lateItems)
					set result("line", n) = $lb(status, blocking)
					set current = $get(result("order", orderId), "READY")
					set:$listfind(rank, status)>$listfind(rank, current) current = status
					set result("order", orderId) = current
					if status = "AT_RISK" {
						set result("blocked", blocking) = $get(result("blocked", blocking)) + units
						set result("blockedOrders", blocking, orderId) = ""
						set item = ""
						for {
							set item = $order(short(item), 1, need)
							quit:item=""
							set result("short", item) = $get(result("short", item)) + need
						}
					}
					set item = ""
					for {
						set item = $order(lateItems(item))
						quit:item=""
						set result("lateLines", item, n) = units
					}
				}
			}
		}
	}
	set:lastDay="" lastDay = ref
	set item = ""
	for {
		set item = $order(fefo(item))
		quit:item=""
		set result("left", item) = ..Usable(.supply, .fefo, item, lastDay, window)
	}
}

/// Build one basket line if every part is there; returns READY, WAITING or AT_RISK (see Allocate).
ClassMethod BuildLine(ByRef supply, ByRef fefo, ByRef bom, product As %String, units As %Numeric, shipDay As %Integer, window As %Integer, Output blocking As %String, Output short, Output lateItems) As %String [ Private ]
{
	kill short, lateItems
	set blocking = "", item = ""
	for {
		set item = $order(bom(product, item), 1, qty)
		quit:item=""
		set need = units * qty
		set:..Usable(.supply, .fefo, item, shipDay, window)<need short(item) = need
		set:($data(short(item)))&&(blocking = "") blocking = item
	}
	quit:blocking'="" "AT_RISK"
	set status = "READY", item = ""
	for {
		set item = $order(bom(product, item), 1, qty)
		quit:item=""
		set need = units * qty
		set exp = ""
		for {
			set exp = $order(fefo(item, exp))
			quit:(exp = "")||(need <= 0)
			continue:exp<(shipDay + window)
			set avail = ""
			for {
				set avail = $order(fefo(item, exp, avail))
				quit:(avail = "")||(avail > shipDay)||(need <= 0)
				set n = ""
				for {
					set n = $order(fefo(item, exp, avail, n))
					quit:(n = "")||(need <= 0)
					set s = supply(item, n), have = $list(s, 3)
					continue:have<=0
					set take = $select(have < need: have, 1: need)
					set $list(s, 3) = have - take, supply(item, n) = s
					set need = need - take
					if $list(s, 4) = "SHIPMENT" {
						set status = "WAITING"
						set:$list(s, 7) lateItems(item) = ""
					}
				}
			}
		}
	}
	quit status
}

/// Units of an item that can serve a line shipping on shipDay. fefo: the index built by Allocate.
ClassMethod Usable(ByRef supply, ByRef fefo, item As %String, shipDay As %Integer, window As %Integer) As %Numeric
{
	set total = 0, exp = shipDay + window - 1
	for {
		set exp = $order(fefo(item, exp))
		quit:exp=""
		set avail = ""
		for {
			set avail = $order(fefo(item, exp, avail))
			quit:(avail = "")||(avail > shipDay)
			set n = ""
			for {
				set n = $order(fefo(item, exp, avail, n))
				quit:n=""
				set total = total + $list(supply(item, n), 3)
			}
		}
	}
	quit total
}

/// Decision Q23 ("use it or lose it") for one item. Forecast demand eats the lots first expired, first out; a lot
/// can be used up to its last shipping day (expiry day - window). What is left in a lot after that day is at risk.
/// <p>lots(n) = $lb(lotId, expiryDay, quantity): lots on hand. daily(day) = units the demand plan needs that day
/// (missing days need nothing). planEnd: last day the demand plan covers; a lot whose last shipping day is after it
/// is not judged, because there is no forecast to judge it with. Lots already past their last shipping day on ref
/// are not eligible (F2) and are left out.</p>
/// lost(lotId) = $lb(units at risk, last shipping day), only for lots with something left.
ClassMethod UseOrLose(ByRef lots, ByRef daily, ref As %Integer, window As %Integer, planEnd As %Integer, Output lost)
{
	kill lost
	set lastJudged = ref - 1, n = ""
	for {
		set n = $order(lots(n), 1, lot)
		quit:n=""
		set last = $list(lot, 2) - window
		continue:(last < ref)||($list(lot, 3) <= 0)
		set queue(last, $list(lot, 1)_" ") = $list(lot, 3)
		set:(last <= planEnd)&&(last > lastJudged) lastJudged = last
	}
	for day = ref:1:lastJudged {
		set need = $get(daily(day))
		set last = day - 1
		for {
			quit:need<=0
			set last = $order(queue(last))
			quit:last=""
			set id = ""
			for {
				set id = $order(queue(last, id), 1, have)
				quit:(id = "")||(need <= 0)
				continue:have<=0
				set take = $select(have < need: have, 1: need)
				set queue(last, id) = have - take, need = need - take
			}
		}
	}
	set last = ""
	for {
		set last = $order(queue(last))
		quit:(last = "")||(last > planEnd)
		set id = ""
		for {
			set id = $order(queue(last, id), 1, have)
			quit:id=""
			set have = $normalize(have, 2)
			set:have>0 lost($extract(id, 1, *-1)) = $lb(have, last)
		}
	}
}

}
