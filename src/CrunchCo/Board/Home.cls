/// The Sleigh Board web page: Sam's Monday brief, KPI tiles, ranked actions, suppliers, stock, humidity and sales
/// on tabs. Plain HTML, CSS and JavaScript, with no build step and no external request (decision 2026-12-09, SDD
/// section 10); the data comes from CrunchCo.Board.Data in the same web application, so the IRIS login protects
/// both. Served at /csp/sleighboard/CrunchCo.Board.Home.cls; /csp/sleighboard/index.html opens it.
Class CrunchCo.Board.Home Extends %CSP.Page
{

Parameter CHARSET = "UTF-8";

Parameter CONTENTTYPE = "text/html";

/// Path of the page in the dashboard web application.
ClassMethod Path() As %String
{
	quit ##class(CrunchCo.Dashboard.SleighBoard).#WEBAPP_"/CrunchCo.Board.Home.cls"
}

ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	do %response.SetHeader("Cache-Control", "no-cache")
	quit 1
}

ClassMethod OnPage() As %Status [ ServerOnly = 1 ]
{
	write ..Html()
	quit $$$OK
}

/// The page: XData Page with the style (XData Style) and the script (XData Script) put in place.
ClassMethod Html() As %String
{
	quit $replace($replace(..XData("Page"), "@@CSS@@", ..XData("Style")), "@@JS@@", ..XData("Script"))
}

/// One XData block as text. Every line is stored indented by one tab, so no line of the style or the script can
/// close the block; the tab is removed here.
ClassMethod XData(name As %String) As %String
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId(..%ClassName(1)_"||"_name)
	quit:'$isobject(xdata) ""
	set text = ""
	do xdata.Data.Rewind()
	while 'xdata.Data.AtEnd {
		set line = xdata.Data.ReadLine()
		set:$extract(line)=$char(9) line = $extract(line, 2, *)
		set text = text_$select(text = "": "", 1: $char(10))_line
	}
	quit text
}

XData Page [ MimeType = text/html ]
{
	<!DOCTYPE html>
	<html lang="en">
	<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<title>Sleigh Board</title>
	<link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='8' fill='%2314452F'/%3E%3Cpath d='M16 6v20M7.3 11l17.4 10M7.3 21l17.4-10' stroke='white' stroke-width='2.4' stroke-linecap='round'/%3E%3C/svg%3E">
	<style>
	@@CSS@@
	</style>
	</head>
	<body>
	<header class="top"><div class="wrap">
	<div class="brand">
	<svg viewBox="0 0 42 42" aria-hidden="true"><rect width="42" height="42" rx="11" fill="#14452F"/><g stroke="#fff" stroke-width="2.4" stroke-linecap="round" fill="none"><path d="M21 9v24M10.6 15l20.8 12M10.6 27l20.8-12"/><path d="M17.5 10.5 21 13l3.5-2.5M17.5 31.5 21 29l3.5 2.5M9.8 19.2l3.7 1.8-.3 4.2M32.2 22.8l-3.7-1.8.3-4.2M12.8 33.2l.4-4.2 3.6-1.8M29.2 8.8l-.4 4.2-3.6 1.8"/></g><circle cx="21" cy="21" r="2.6" fill="#D9B23B"/></svg>
	<div><h1>Sleigh Board</h1><p id="where">Sam's operations desk</p></div>
	</div>
	<div class="meta">
	<span class="chip">Reference date <b id="asof" class="mono">…</b> <span class="tag">Frozen snapshot</span></span>
	<span class="live" id="live"><i></i>Live SCO data</span>
	<a class="btn" id="bi" href="#">IRIS BI dashboard</a>
	<a class="btn" href="/crunchco/api/v1/docs" target="_blank" rel="noopener">API docs</a>
	<a class="signout" href="?IRISLogout=end">Sign out</a>
	</div>
	</div></header>
	<nav class="tabs" role="tablist"><div class="wrap"></div></nav>
	<main id="app"><div class="wrap loading">Reading the Monday brief from SCO…</div></main>
	<footer><div class="wrap"><span>Sleigh Board · CrunchCo Distribution · InterSystems Supply Chain Orchestrator</span><span>Read only. Numbers come from SCO, the IRIS BI cubes and the Sleigh Board KPIs.</span></div></footer>
	<div class="toast" id="toast" role="status"></div>
	<script>
	@@JS@@
	</script>
	</body>
	</html>
}

XData Style [ MimeType = text/css ]
{
	:root{--bg:#F4F6F5;--card:#FFFFFF;--line:#E3E7E5;--soft:#F0F3F1;--ink:#1F2A24;--muted:#66736C;--faint:#94A09A;--pine:#14452F;--pine2:#1F6B42;--ok:#2E7D4F;--okbg:#E8F4EC;--okline:#BFDDC9;--warn:#B7791F;--warnink:#8A5A12;--warnbg:#FFF6E0;--warnline:#F0D59A;--crit:#C0392B;--critink:#A93226;--critbg:#FDECEA;--critline:#F2C1BB;--gold:#D9B23B;--orange:#E08A1E;--mono:ui-monospace,"Cascadia Mono","Segoe UI Mono",Consolas,monospace;--radius:14px;--shadow:0 1px 2px rgba(20,40,30,.04),0 4px 16px rgba(20,40,30,.05)}
	*{box-sizing:border-box}
	html,body{margin:0;background:var(--bg);color:var(--ink);font:14px/1.45 "Segoe UI",system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif;-webkit-font-smoothing:antialiased}
	a{color:var(--pine2)}
	.mono{font-family:var(--mono);font-variant-numeric:tabular-nums}
	.wrap{max-width:1360px;margin:0 auto;padding:0 20px}
	.top{background:var(--card);border-bottom:1px solid var(--line)}
	.top .wrap{display:flex;align-items:center;justify-content:space-between;gap:16px;padding-top:14px;padding-bottom:14px;flex-wrap:wrap}
	.brand{display:flex;align-items:center;gap:12px}
	.brand svg{width:42px;height:42px;flex:none}
	.brand h1{margin:0;font-size:19px;line-height:1.1;letter-spacing:.1px}
	.brand p{margin:2px 0 0;color:var(--muted);font-size:12.5px}
	.meta{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
	.chip{display:inline-flex;align-items:center;gap:8px;padding:6px 12px;border:1px solid var(--line);border-radius:10px;background:var(--soft);font-size:12.5px;color:var(--muted);white-space:nowrap}
	.chip b{color:var(--ink);font-weight:600}
	.tag{display:inline-block;padding:1px 8px;border:1px solid var(--line);border-radius:999px;background:var(--card);font-size:10.5px;font-weight:600;letter-spacing:.5px;text-transform:uppercase;color:var(--muted);white-space:nowrap}
	.live{display:inline-flex;align-items:center;gap:7px;padding:5px 11px;border:1px solid var(--okline);border-radius:999px;background:var(--okbg);color:var(--pine2);font-size:12px;font-weight:600;white-space:nowrap}
	.live i{width:7px;height:7px;border-radius:50%;background:var(--ok);box-shadow:0 0 0 3px rgba(46,125,79,.18)}
	.live.off{border-color:var(--line);background:var(--soft);color:var(--muted)}.live.off i{background:var(--faint);box-shadow:none}
	.btn{display:inline-flex;align-items:center;gap:7px;padding:7px 13px;border:1px solid var(--line);border-radius:10px;background:var(--card);color:var(--ink);font:600 12.5px/1.2 inherit;text-decoration:none;cursor:pointer;white-space:nowrap}
	.btn:hover{border-color:#C9D1CD;background:#FAFBFA}
	.btn.primary{background:var(--pine);border-color:var(--pine);color:#fff}
	.btn.primary:hover{background:#0F3A27}
	.btn svg{width:14px;height:14px}
	.signout{font-size:12.5px;color:var(--muted);text-decoration:none}
	.signout:hover{color:var(--ink)}
	.tabs{background:var(--card);border-bottom:1px solid var(--line);position:sticky;top:0;z-index:5}
	.tabs .wrap{display:flex;gap:4px;overflow-x:auto;scrollbar-width:none}
	.tabs button{appearance:none;border:0;background:none;padding:12px 14px 11px;font:600 13.5px/1 inherit;color:var(--muted);border-bottom:2px solid transparent;cursor:pointer;white-space:nowrap}
	.tabs button:hover{color:var(--ink)}
	.tabs button[aria-selected=true]{color:var(--pine);border-bottom-color:var(--pine)}
	.tabs .count{display:inline-block;min-width:18px;margin-left:6px;padding:1px 6px;border-radius:999px;background:var(--critbg);color:var(--critink);font-size:11px;text-align:center}
	main{padding:20px 0 28px}
	.grid{display:grid;gap:16px}
	.g2{grid-template-columns:repeat(2,minmax(0,1fr))}
	.g3{grid-template-columns:repeat(3,minmax(0,1fr))}
	.g4{grid-template-columns:repeat(4,minmax(0,1fr))}
	.g5{grid-template-columns:repeat(5,minmax(0,1fr))}
	.span2{grid-column:span 2}
	.stack{display:grid;gap:16px}
	.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px 18px;min-width:0}
	.card h3{margin:0;font-size:14.5px;letter-spacing:.1px}
	.card .hint{margin:2px 0 0;color:var(--muted);font-size:12.5px}
	.card-head{display:flex;align-items:flex-start;justify-content:space-between;gap:12px;margin-bottom:12px}
	.kicker{margin:0 0 6px;font-size:11px;font-weight:700;letter-spacing:.9px;text-transform:uppercase;color:var(--pine2);display:flex;align-items:center;gap:8px;flex-wrap:wrap}
	.brief{padding:20px 22px;border-color:#CFE3D6;background:linear-gradient(180deg,#F6FBF8 0,#FFFFFF 70%)}
	.brief h2{margin:4px 0 8px;font-size:23px;line-height:1.3;letter-spacing:-.1px;font-weight:650;max-width:1100px}
	.brief p.sub{margin:0;color:var(--muted);max-width:980px}
	.brief .row{display:flex;align-items:center;gap:10px;margin-top:14px;flex-wrap:wrap}
	.brief .fine{color:var(--faint);font-size:12px}
	.badge{display:inline-flex;align-items:center;gap:5px;padding:2px 9px;border:1px solid var(--line);border-radius:999px;background:var(--soft);color:var(--muted);font-size:10.5px;font-weight:700;letter-spacing:.6px;white-space:nowrap;text-transform:uppercase}
	.ok .badge,.badge.ok{background:var(--okbg);border-color:var(--okline);color:var(--pine2)}
	.warn .badge,.badge.warn{background:var(--warnbg);border-color:var(--warnline);color:var(--warnink)}
	.crit .badge,.badge.crit{background:var(--critbg);border-color:var(--critline);color:var(--critink)}
	.tile{position:relative;padding:14px 16px 14px 18px;display:flex;flex-direction:column;gap:6px;overflow:hidden}
	.tile::before{content:"";position:absolute;left:0;top:0;bottom:0;width:4px;background:var(--faint)}
	.tile.info::before{background:var(--pine2)}.tile.info .value{color:var(--ink)}.tile.ok::before{background:var(--ok)}.tile.warn::before{background:var(--warn)}.tile.crit::before{background:var(--crit)}
	.tile .label{font-size:11px;font-weight:700;letter-spacing:.7px;text-transform:uppercase;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
	.tile .row{display:flex;align-items:center;justify-content:space-between;gap:8px;min-width:0}
	.tile .value{font-family:var(--mono);font-size:30px;font-weight:600;line-height:1.05;letter-spacing:-.5px}
	.tile.ok .value{color:var(--pine2)}.tile.warn .value{color:var(--warnink)}.tile.crit .value{color:var(--critink)}
	.tile .value small{font-size:15px;color:var(--muted);font-weight:500;margin-left:4px;letter-spacing:0}
	.tile .sub{font-size:12.5px;color:var(--muted)}
	.meter{position:relative;height:7px;border-radius:999px;background:var(--soft);margin:2px 0}
	.meter .fill{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:var(--faint)}
	.ok .meter .fill{background:var(--ok)}.warn .meter .fill{background:var(--gold)}.crit .meter .fill{background:var(--crit)}
	.meter .mark{position:absolute;top:-4px;bottom:-4px;width:2px;margin-left:-1px;background:var(--ink);border-radius:1px}
	.actions{list-style:none;margin:0;padding:0;display:grid;gap:10px}
	.action{display:grid;grid-template-columns:34px minmax(0,1fr) auto;gap:14px;align-items:start;padding:14px 16px;border:1px solid var(--line);border-left:4px solid var(--faint);border-radius:12px;background:var(--card)}
	.action.crit{border-left-color:var(--crit)}.action.warn{border-left-color:var(--warn)}.action.ok{border-left-color:var(--ok)}
	.action>div{min-width:0}
	.action .rank{font-family:var(--mono);font-size:12px;color:var(--faint);padding-top:3px}
	.action .title{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin:0;font-size:15px;font-weight:650}
	.action p{margin:4px 0 0;color:var(--muted)}
	.prio{display:inline-block;padding:1px 9px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:.3px}
	.prio.crit{background:var(--critbg);color:var(--critink)}.prio.warn{background:var(--warnbg);color:var(--warnink)}.prio.ok{background:var(--okbg);color:var(--pine2)}.prio.none{background:var(--soft);color:var(--muted)}
	.refs{display:flex;gap:6px;flex-wrap:wrap;margin-top:9px}
	.ref{display:inline-flex;align-items:center;gap:6px;padding:3px 9px;border:1px solid var(--line);border-radius:8px;background:var(--soft);font-family:var(--mono);font-size:11.5px;color:var(--ink);max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
	.ref span{color:var(--faint)}
	.go{align-self:center}
	table{width:100%;border-collapse:collapse}
	th{text-align:left;font-size:10.5px;font-weight:700;letter-spacing:.7px;text-transform:uppercase;color:var(--muted);padding:0 10px 8px;border-bottom:1px solid var(--line);white-space:nowrap}
	td{padding:9px 10px;border-bottom:1px solid #EEF1EF;vertical-align:middle}
	tr:last-child td{border-bottom:0}
	th:first-child,td:first-child{padding-left:0}th:last-child,td:last-child{padding-right:0}
	.n{text-align:right;font-family:var(--mono);font-variant-numeric:tabular-nums;white-space:nowrap}
	td.d{font-family:var(--mono);white-space:nowrap;color:var(--muted)}
	td.name{font-weight:600}
	.sub2{color:var(--muted);font-size:12.5px;font-weight:400}
	.scroll{overflow-x:auto}
	.bar{position:relative;height:8px;min-width:90px;border-radius:999px;background:var(--soft)}
	.bar i{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:var(--ok)}
	.bar.warn i{background:var(--gold)}.bar.crit i{background:var(--crit)}
	.bar b{position:absolute;top:-4px;bottom:-4px;width:2px;margin-left:-1px;background:var(--ink)}
	.shelf{display:flex;height:16px;border-radius:999px;overflow:hidden;background:var(--soft);margin:6px 0 14px}
	.shelf span{display:block;height:100%}
	.c1{background:var(--crit)}.c2{background:var(--orange)}.c3{background:var(--gold)}.c4{background:var(--ok)}.c5{background:#9AA3A0}
	.legend{list-style:none;margin:0;padding:0;display:grid;gap:8px}
	.legend li{display:grid;grid-template-columns:12px 1fr auto 64px;gap:10px;align-items:center}
	.legend .dot{width:12px;height:12px;border-radius:4px}
	.legend .pct{text-align:right;color:var(--muted);font-family:var(--mono)}
	.bars{list-style:none;margin:0;padding:0;display:grid;gap:10px}
	.bars li{display:grid;grid-template-columns:minmax(140px,40%) 1fr 92px;gap:12px;align-items:center}
	.bars .label{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
	.bars .track{height:10px;border-radius:999px;background:var(--soft);overflow:hidden}
	.bars .track i{display:block;height:100%;border-radius:999px;background:var(--pine2)}
	.picker{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
	select{appearance:none;padding:8px 34px 8px 12px;border:1px solid var(--line);border-radius:10px;background:#fff url("data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' width='10' height='6'%3E%3Cpath d='M0 0l5 6 5-6z' fill='%2366736C'/%3E%3C/svg%3E") no-repeat right 12px center;font:inherit;color:var(--ink);min-width:260px;max-width:100%}
	.result{margin-top:14px;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:var(--soft)}
	.result.ok{background:var(--okbg);border-color:var(--okline)}.result.crit{background:var(--critbg);border-color:var(--critline)}
	.kv{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:12px;margin-top:10px}
	.kv div{font-size:11px;font-weight:700;letter-spacing:.6px;text-transform:uppercase;color:var(--muted)}
	.kv b{display:block;margin-top:3px;font-family:var(--mono);font-size:15px;font-weight:600;color:var(--ink);letter-spacing:0;text-transform:none;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
	.hero{display:grid;grid-template-columns:auto 1fr;gap:22px;align-items:center}
	.hero .big{font-family:var(--mono);font-size:54px;font-weight:600;line-height:1;letter-spacing:-1.5px}
	.hero.crit .big{color:var(--critink)}.hero.warn .big{color:var(--warnink)}.hero.ok .big{color:var(--pine2)}
	.chart{width:100%;height:auto;display:block}
	.chart text{font:11px "Segoe UI",system-ui,sans-serif;fill:var(--muted)}
	.chart .axis{stroke:var(--line)}
	.empty{padding:18px 0;color:var(--muted)}
	.loading,.failed{padding:60px 0;text-align:center;color:var(--muted)}
	.failed b{color:var(--critink)}
	footer{padding:0 0 28px;color:var(--faint);font-size:12px}
	footer .wrap{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;border-top:1px solid var(--line);padding-top:14px}
	.toast{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);padding:9px 16px;border-radius:10px;background:var(--ink);color:#fff;font-size:13px;opacity:0;transition:opacity .2s;pointer-events:none}
	.toast.show{opacity:1}
	@media (max-width:1180px){.g5{grid-template-columns:repeat(3,minmax(0,1fr))}.g4{grid-template-columns:repeat(2,minmax(0,1fr))}}
	@media (max-width:860px){.g2,.g3{grid-template-columns:1fr}.span2{grid-column:auto}.g5{grid-template-columns:repeat(2,minmax(0,1fr))}.brief h2{font-size:19px}.hero{grid-template-columns:1fr}}
	@media (max-width:520px){.wrap{padding:0 12px}.g5,.g4{grid-template-columns:1fr}.action{grid-template-columns:minmax(0,1fr);padding:12px}.card{padding:14px}.brief{padding:16px}.brief h2{font-size:17px}.meta{gap:8px}.action .rank,.action .go{display:none}.bars li{grid-template-columns:1fr 80px}.bars .track{grid-column:1/-1;order:3}.meta .chip{display:none}}
}

XData Script [ MimeType = text/javascript ]
{
	(function () {
	  "use strict";
	  var DATA = "CrunchCo.Board.Data.cls";
	  var TABS = [
	    ["today", "Today"], ["suppliers", "Suppliers"], ["stock", "Stock"], ["humidity", "Humidity"], ["sales", "Sales"]
	  ];
	  var TYPES = {
	    HUMIDITY: { label: "Humidity", prio: "Now", cls: "crit", tab: "humidity" },
	    SHORTAGE: { label: "Shortage", prio: "Now", cls: "crit", tab: "sales" },
	    CALL: { label: "Call", prio: "Today", cls: "warn", tab: "suppliers" },
	    USE_OR_LOSE: { label: "Use or lose", prio: "Today", cls: "warn", tab: "stock" },
	    REORDER: { label: "Reorder", prio: "Watch", cls: "none", tab: "stock" },
	    ALL_CLEAR: { label: "All clear", prio: "OK", cls: "ok", tab: "today" }
	  };
	  var board = null;
	  var app = document.getElementById("app");

	  // ---------- formatting ----------
	  function esc(s) {
	    // Character codes, not quote characters: the class compiler pairs quotes in the stored page.
	    return String(s == null ? "" : s).replace(/[&<>\x22\x27]/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; });
	  }
	  function num(n, d) {
	    if (n == null || n === "" || isNaN(n)) return "n/a";
	    return Number(n).toLocaleString("en-US", { minimumFractionDigits: d || 0, maximumFractionDigits: d || 0 });
	  }
	  function money(n) { return "$" + num(n); }
	  var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
	  var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
	  function parseDay(s) {
	    var m = /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}))?/.exec(s || "");
	    return m ? new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +(m[4] || 0), +(m[5] || 0))) : null;
	  }
	  function dayLabel(s, year) {
	    var d = parseDay(s);
	    if (!d) return esc(s);
	    return DAYS[d.getUTCDay()] + " " + d.getUTCDate() + " " + MONTHS[d.getUTCMonth()] + (year ? " " + d.getUTCFullYear() : "");
	  }
	  function hourLabel(s) {
	    var d = parseDay(s);
	    return d ? DAYS[d.getUTCDay()] + " " + String(d.getUTCHours()).padStart(2, "0") + ":00" : "";
	  }
	  function cls(status) {
	    return { OK: "ok", WARNING: "warn", CRITICAL: "crit" }[status] || "none";
	  }
	  function clamp(p) { return Math.max(0, Math.min(100, +p || 0)); }
	  function kpi(name) { return (board.kpis[name] || [])[0] || {}; }
	  function rows(name) { return board.kpis[name] || []; }

	  // ---------- building blocks ----------
	  function badge(status) {
	    return '<span class="badge ' + cls(status) + '">' + esc(status || "NO DATA") + "</span>";
	  }
	  function meter(value, target) {
	    return '<div class="meter" title="Target ' + esc(target) + '%"><span class="fill" style="width:' + clamp(value) +
	      '%"></span><span class="mark" style="left:' + clamp(target) + '%"></span></div>';
	  }
	  function tile(t) {
	    // The label has its own line and the status sits next to the value, so the values of a row of tiles align.
	    return '<div class="card tile ' + (t.status ? cls(t.status) : "info") + '"><div class="label" title="' + esc(t.label) + '">' + esc(t.label) +
	      '</div><div class="row"><div class="value">' + t.value + "</div>" + (t.status ? badge(t.status) : "") + "</div>" +
	      (t.meter || "") + '<div class="sub">' + t.sub + "</div></div>";
	  }
	  function card(title, hint, body, extra) {
	    return '<section class="card' + (extra || "") + '"><div class="card-head"><div><h3>' + esc(title) + "</h3>" +
	      (hint ? '<p class="hint">' + hint + "</p>" : "") + "</div></div>" + body + "</section>";
	  }
	  function table(head, body, empty) {
	    if (!body.length) return '<p class="empty">' + esc(empty) + "</p>";
	    return '<div class="scroll"><table><thead><tr>' + head.map(function (h) {
	      return "<th" + (h[1] ? ' class="n"' : "") + ">" + esc(h[0]) + "</th>";
	    }).join("") + "</tr></thead><tbody>" + body.join("") + "</tbody></table></div>";
	  }
	  function shortId(id) { return String(id || "").split("-")[0]; }

	  // ---------- tiles ----------
	  function tiles(which) {
	    var h = board.humidity.state, b = board.monday.baskets, e = kpi("NearExpiryStockPct"),
	      s = kpi("SalesOrdersOnTimePct"), d = kpi("OnTimeDelivery");
	    var all = {
	      humidity: tile({ label: "Humidity now", status: h.status, value: h.current == null ? "n/a" : num(h.current) + "<small>%</small>",
	        sub: "48 h peak " + num(h.forecastMax) + "%, alert at " + num(h.threshold) + "%" + (h.stale ? ", stale data" : ""),
	        meter: meter(h.current, h.threshold) }),
	      baskets: tile({ label: "Baskets this week", status: b.status, value: num(b.orders),
	        sub: num(b.ordersReady) + " ready, " + num(b.ordersWaiting) + " waiting on trucks, " + num(b.ordersAtRisk) + " at risk",
	        meter: meter(b.orders ? b.ordersReady / b.orders * 100 : 0, 100) }),
	      expiry: tile({ label: "Near expiry", status: e.Status, value: num(e.NearExpiryPct, 1) + "<small>%</small>",
	        sub: num(e.NearExpiryQuantity) + " of " + num(e.TotalQuantity) + " units expire within 21 days" }),
	      sales: tile({ label: "Sales on time", status: s.Status, value: num(s.OnTimePct, 1) + "<small>%</small>",
	        sub: num(s.LateSalesOrders) + " late of " + num(s.TotalDue) + " due; target " + num(s.Target) + "%", meter: meter(s.OnTimePct, s.Target) }),
	      suppliers: tile({ label: "Suppliers on time", status: d.Status, value: num(d.OnTimeRate, 1) + "<small>%</small>",
	        sub: num(d.OnTimeDeliveries) + " of " + num(d.TotalDeliveries) + " deliveries; target " + num(d.Target) + "%", meter: meter(d.OnTimeRate, d.Target) })
	    };
	    return which.map(function (k) { return all[k]; }).join("");
	  }

	  // ---------- lists ----------
	  function callList() {
	    var body = board.monday.calls.map(function (c) {
	      return '<tr><td class="name">' + esc(c.name) + (c.waitingFor ? '<div class="sub2">Baskets wait for ' + esc(c.waitingFor) + "</div>" : "") +
	        '</td><td class="n">' + num(c.lateShipments) + '</td><td class="n">' + num(c.lateShipmentUnits) + '</td><td class="n">' +
	        num(c.daysLate) + ' d</td><td class="n">' + num(c.basketsWaiting) + "</td></tr>";
	    });
	    return card("Call list", "Suppliers with trucks past their ETA, most urgent first",
	      table([["Supplier"], ["Trucks", 1], ["Units", 1], ["Late", 1], ["Baskets", 1]], body, "No truck is late."));
	  }
	  function packFirst() {
	    var body = rows("PackFirst").map(function (r) {
	      return '<tr title="Lot ' + esc(r.Lot) + '"><td class="name">' + esc(r.name) + '</td><td class="d">' + esc(r.Expires) +
	        '</td><td class="n">' + num(r.DaysLeft) + ' d</td><td class="n">' + num(r.Quantity) + "</td></tr>";
	    });
	    return card("Pack first", "The next lot of the five products closest to expiry (21-day rule)",
	      table([["Product"], ["Expires"], ["Left", 1], ["Units", 1]], body, "No lot to pack."));
	  }
	  function useOrLose() {
	    var body = board.monday.useOrLose.map(function (r) {
	      return '<tr title="Lot ' + esc(r.lotId) + '"><td class="name">' + esc(r.name) + '</td><td class="d">' + esc(r.useBy) +
	        '</td><td class="n">' + num(r.units) + "</td></tr>";
	    });
	    return card("Use it or lose it", "Stock the demand plan will not use before its last shipping day",
	      table([["Product"], ["Use by"], ["Units at risk", 1]], body, "Nothing at risk."));
	  }

	  // ---------- actions ----------
	  function refs(a) {
	    var out = [];
	    if (a.issueId) out.push('<span class="ref" title="' + esc(a.issueId) + '"><span>SCO issue</span>' + esc(a.issueId.replace(/^CRUNCHCO-/, "")) + "</span>");
	    if (a.supplierId) out.push('<span class="ref"><span>supplier</span>' + esc(a.supplierId) + "</span>");
	    if (a.itemId) out.push('<span class="ref"><span>item</span>' + esc(a.itemId) + "</span>");
	    if (a.lotId) out.push('<span class="ref" title="' + esc(a.lotId) + '"><span>lot</span>' + esc(shortId(a.lotId)) + "</span>");
	    return out.length ? '<div class="refs">' + out.join("") + "</div>" : "";
	  }
	  function actionList() {
	    return '<ol class="actions">' + board.monday.actions.map(function (a) {
	      var t = TYPES[a.type] || { label: a.type, prio: "", cls: "none", tab: "today" };
	      return '<li class="action ' + t.cls + '"><span class="rank">' + String(a.rank).padStart(2, "0") + '</span><div><p class="title">' +
	        '<span class="prio ' + t.cls + '">' + esc(t.prio) + "</span>" + esc(a.title) + '</p><p title="' + esc(a.detail) + '">' + esc(a.reason) +
	        "</p>" + refs(a) + "</div>" + (t.tab !== "today" ? '<a class="btn go" href="#' + t.tab + '">' + esc(t.label) + " details</a>" : "") + "</li>";
	    }).join("") + "</ol>";
	  }

	  // ---------- tabs ----------
	  function today() {
	    var acts = board.monday.actions.length;
	    return '<div class="stack"><section class="card brief"><p class="kicker">Monday brief <span class="tag">' + dayLabel(board.asOf, true) +
	      '</span><span class="tag">' + acts + " action" + (acts === 1 ? "" : "s") + '</span></p><h2>' + esc(board.headline) +
	      '</h2><p class="sub">Read from the SCO data of ' + esc(board.warehouse.name || board.warehouse.id) + ' at the reference date. The rules rank the work; Sam decides.</p>' +
	      '<div class="row"><button class="btn primary" id="copy" type="button">Copy the brief</button><a class="btn" href="' + esc(board.dashboard) +
	      '">Open the IRIS BI dashboard</a><span class="fine">Read only: nothing here changes SCO data.</span></div></section>' +
	      '<div class="grid g5">' + tiles(["humidity", "baskets", "expiry", "sales", "suppliers"]) + "</div>" +
	      card("What to do first", "Ranked: humidity and shortages first, then calls, stock to use and reorders", actionList()) +
	      '<div class="grid g2">' + callList() + packFirst() + "</div></div>";
	  }

	  function suppliers() {
	    var d = kpi("OnTimeDelivery"), target = d.Target || 90, floor = d.WarningFloor || 80;
	    var list = board.suppliers.slice().sort(function (a, b) { return (a.onTimeRate || 0) - (b.onTimeRate || 0); });
	    var below = list.filter(function (s) { return s.status === "CRITICAL"; }).length;
	    var body = list.map(function (s) {
	      return '<tr><td class="name">' + esc(s.supplierName) + '</td><td style="width:34%"><div class="bar ' + cls(s.status) + '"><i style="width:' +
	        clamp(s.onTimeRate) + '%"></i><b style="left:' + clamp(target) + '%" title="Target ' + target + '%"></b></div></td><td class="n">' +
	        num(s.onTimeRate, 1) + '%</td><td class="n">' + num(s.onTimeDeliveries) + " / " + num(s.totalDeliveries) + '</td><td class="n">' +
	        num(s.avgDelayDays, 1) + ' d</td><td class="n">' + num(s.atRisk) + "</td><td>" + badge(s.status) + "</td></tr>";
	    });
	    return '<div class="stack"><div class="grid g4">' + tiles(["suppliers"]) +
	      tile({ label: "Late deliveries", status: d.LateDeliveries ? "WARNING" : "OK", value: num(d.LateDeliveries), sub: "delivered after the promised date" }) +
	      tile({ label: "In transit, past due", status: d.AtRiskDeliveries ? "WARNING" : "OK", value: num(d.AtRiskDeliveries), sub: "shipments not arrived by their date" }) +
	      tile({ label: "Suppliers below " + floor + "%", status: below ? "CRITICAL" : "OK", value: num(below), sub: "of " + list.length + " suppliers" }) +
	      "</div>" + card("On-time delivery by supplier", "Deliveries that arrived by the promised date (F1); the mark is the " + target + "% target",
	        table([["Supplier"], ["On-time rate"], ["Rate", 1], ["On time", 1], ["Avg delay", 1], ["At risk", 1], ["Status"]], body, "No deliveries.")) +
	      callList() + "</div>";
	  }

	  function stock() {
	    var buckets = rows("FreshByChristmas"), total = buckets.reduce(function (t, r) { return t + (r.Quantity || 0); }, 0);
	    var shelf = buckets.map(function (r, i) {
	      return '<span class="c' + (i + 1) + '" style="width:' + (total ? r.Quantity / total * 100 : 0) + '%" title="' + esc(r.name) + ": " + num(r.Quantity) + ' units"></span>';
	    }).join("");
	    var legend = buckets.map(function (r, i) {
	      return '<li><span class="dot c' + (i + 1) + '"></span><span>' + esc(r.name) + '</span><span class="n">' + num(r.Quantity) +
	        '</span><span class="pct">' + num(total ? r.Quantity / total * 100 : 0, 1) + "%</span></li>";
	    }).join("");
	    var opts = board.products.map(function (p) { return '<option value="' + esc(p.itemId) + '">' + esc(p.name) + " (" + esc(p.itemId) + ")</option>"; }).join("");
	    return '<div class="stack"><div class="grid g2">' +
	      card("Shelf life of the stock", num(total) + " units in the warehouse, by days left at the reference date",
	        '<div class="shelf">' + shelf + '</div><ul class="legend">' + legend + "</ul>") +
	      card("Lot picker", "Which lot of a product to pack next: first expired, first out, skipping lots with fewer than 21 days left (F2)",
	        '<div class="picker"><select id="item" aria-label="Product"><option value="">Choose a product</option>' + opts +
	        '</select></div><div id="lot"></div>') +
	      "</div>" + '<div class="grid g2">' + packFirst() + useOrLose() + "</div></div>";
	  }

	  function lotResult(r) {
	    if (r.error) {
	      var d = r.error.details;
	      return '<div class="result crit"><b>' + esc(r.error.code.replace(/_/g, " ")) + "</b><p class=\"hint\">" + esc(r.error.message) + "</p>" +
	        (d ? '<div class="kv"><div>Lots checked<b>' + num(d.lotsChecked) + "</b></div><div>Expired<b>" + num(d.expired) +
	          "</b></div><div>Under " + num(d.windowDays) + " days<b>" + num(d.expiringSoon) + "</b></div><div>Out of stock<b>" + num(d.outOfStock) + "</b></div></div>" : "") + "</div>";
	    }
	    return '<div class="result ok"><b>Pack this lot</b><div class="kv"><div>Lot<b title="' + esc(r.batchId) + '">' + esc(shortId(r.batchId)) +
	      "</b></div><div>Expires<b>" + esc(String(r.expirationDate || "").slice(0, 10)) + "</b></div><div>Days left<b>" + num(r.daysToExpire) +
	      "</b></div><div>On hand<b>" + num(r.quantityOnHand) + "</b></div></div></div>";
	  }

	  function humidity() {
	    var h = board.humidity.state, list = board.humidity.sensitive;
	    var body = list.map(function (p) { return '<tr><td class="name">' + esc(p.name) + '</td><td class="d">' + esc(p.id) + '</td><td class="n">' + num(p.quantity) + "</td></tr>"; });
	    return '<div class="stack"><section class="card"><div class="hero ' + cls(h.status) + '"><div class="big">' + (h.current == null ? "n/a" : num(h.current) + "%") +
	      '</div><div><p class="kicker">Frost Watch ' + badge(h.status) + '</p><h3>' + (h.status === "CRITICAL" ? "Humidity is above the alert level: protect the cookies"
	        : h.status === "WARNING" ? "Humidity is forecast to reach the alert level" : h.status === "OK" ? "Humidity is below the alert level" : "No humidity data") +
	      '</h3><p class="hint">Observed ' + esc(hourLabel(h.currentTime)) + "; 48 h peak " + num(h.forecastMax) + "% on " + esc(hourLabel(h.forecastMaxTime)) +
	      "; alert at " + num(h.threshold) + "%; source " + esc(h.source || "n/a") + (h.stale ? " (stale)" : "") + "</p>" +
	      (h.issueId ? '<div class="refs"><span class="ref" title="' + esc(h.issueId) + '"><span>SCO issue</span>' + esc(h.issueId) + "</span></div>" : "") +
	      "</div></div></section>" + card("Relative humidity, observed and forecast", "Hourly readings from the weather feed: dot observed, dashed line forecast, red line the alert level", chart()) +
	      card("Humidity-sensitive stock in the warehouse", "What to move away from the dock when the alert is on", table([["Product"], ["Item"], ["Units", 1]], body, "No sensitive stock.")) +
	      "</div>";
	  }

	  function chart() {
	    var pts = board.humidity.series, h = board.humidity.state;
	    if (!pts.length) return '<p class="empty">No readings yet.</p>';
	    var W = 760, H = 250, L = 40, R = 14, T = 14, B = 30;
	    var t0 = parseDay(pts[0].time).getTime(), t1 = parseDay(pts[pts.length - 1].time).getTime();
	    if (t1 === t0) t1 = t0 + 3600000;
	    var lo = Math.min(h.threshold || 100, Math.min.apply(null, pts.map(function (p) { return p.rh; }))) - 10;
	    lo = Math.max(0, Math.floor(lo / 10) * 10);
	    function x(t) { return L + (parseDay(t).getTime() - t0) / (t1 - t0) * (W - L - R); }
	    function y(v) { return T + (100 - v) / (100 - lo) * (H - T - B); }
	    var svg = '<svg class="chart" viewBox="0 0 ' + W + " " + H + '" role="img" aria-label="Relative humidity chart">';
	    for (var v = lo; v <= 100; v += 10) {
	      svg += '<line class="axis" x1="' + L + '" x2="' + (W - R) + '" y1="' + y(v) + '" y2="' + y(v) + '"/><text x="' + (L - 8) + '" y="' + (y(v) + 4) + '" text-anchor="end">' + v + "%</text>";
	    }
	    var step = 6 * 3600000;
	    for (var t = Math.ceil(t0 / step) * step; t <= t1; t += step) {
	      var d = new Date(t), xx = L + (t - t0) / (t1 - t0) * (W - L - R);
	      svg += '<text x="' + xx + '" y="' + (H - 8) + '" text-anchor="middle">' + DAYS[d.getUTCDay()] + " " + String(d.getUTCHours()).padStart(2, "0") + ":00</text>";
	    }
	    if (h.threshold != null) {
	      svg += '<rect x="' + L + '" y="' + y(100) + '" width="' + (W - L - R) + '" height="' + (y(h.threshold) - y(100)) + '" fill="#FDECEA" opacity=".6"/>' +
	        '<line x1="' + L + '" x2="' + (W - R) + '" y1="' + y(h.threshold) + '" y2="' + y(h.threshold) + '" stroke="#C0392B" stroke-width="1.5" stroke-dasharray="5 4"/>' +
	        '<text x="' + (W - R) + '" y="' + (y(h.threshold) - 6) + '" text-anchor="end" style="fill:#A93226;font-weight:600">Alert ' + h.threshold + "%</text>";
	    }
	    var line = pts.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" ");
	    var area = line + " L" + x(pts[pts.length - 1].time).toFixed(1) + " " + y(lo) + " L" + x(pts[0].time).toFixed(1) + " " + y(lo) + " Z";
	    // Observed readings: solid line; forecast (from the last observed reading on): dashed.
	    var cut = 0;
	    pts.forEach(function (p, i) { if (p.kind === "observed") cut = i; });
	    var seen = pts.slice(0, cut + 1), ahead = pts.slice(cut);
	    var path = function (list) { return list.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" "); };
	    svg += '<path d="' + area + '" fill="#1F6B42" opacity=".07"/>';
	    if (seen.length > 1) svg += '<path d="' + path(seen) + '" fill="none" stroke="#14452F" stroke-width="2.5" stroke-linejoin="round"/>';
	    if (ahead.length > 1) svg += '<path d="' + path(ahead) + '" fill="none" stroke="#1F6B42" stroke-width="2" stroke-dasharray="6 4" stroke-linejoin="round"/>';
	    pts.forEach(function (p) {
	      if (p.kind === "observed") svg += '<circle cx="' + x(p.time) + '" cy="' + y(p.rh) + '" r="5" fill="#14452F" stroke="#fff" stroke-width="2"><title>Observed ' + p.rh + "% at " + esc(hourLabel(p.time)) + "</title></circle>";
	    });
	    if (h.forecastMaxTime) {
	      var px = x(h.forecastMaxTime), py = y(h.forecastMax);
	      svg += '<circle cx="' + px + '" cy="' + py + '" r="5" fill="#C0392B" stroke="#fff" stroke-width="2"/><text x="' + px + '" y="' + (py - 10) +
	        '" text-anchor="middle" style="fill:#1F2A24;font-weight:600">Peak ' + h.forecastMax + "%</text>";
	    }
	    return svg + "</svg>";
	  }

	  function sales() {
	    var b = board.monday.baskets, rev = rows("RevenueByProduct"), max = Math.max.apply(null, rev.map(function (r) { return r.Revenue || 0; }).concat([1]));
	    var total = rev.reduce(function (t, r) { return t + (r.Revenue || 0); }, 0);
	    var parts = [["Ready from stock", b.basketsReady, "c4"], ["Waiting on trucks", b.basketsWaiting, "c3"], ["At risk", b.basketsAtRisk, "c1"]];
	    var all = b.baskets || 1;
	    var bars = rev.map(function (r) {
	      return '<li><span class="label" title="' + esc(r.name) + '">' + esc(r.name) + '</span><span class="track"><i style="width:' + (r.Revenue / max * 100) +
	        '%"></i></span><span class="n">' + money(r.Revenue) + "</span></li>";
	    }).join("");
	    return '<div class="stack"><div class="grid g3">' + tiles(["baskets", "sales"]) +
	      tile({ label: "Sales order revenue", status: null, value: money(total), sub: "over " + rev.length + " gift baskets" }) + "</div>" +
	      '<div class="grid g2">' + card("Baskets due by " + dayLabel(board.monday.horizonEnd), num(b.baskets) + " baskets in " + num(b.orders) + " open orders",
	        '<div class="shelf">' + parts.map(function (p) { return '<span class="' + p[2] + '" style="width:' + p[1] / all * 100 + '%" title="' + p[0] + ": " + num(p[1]) + '"></span>'; }).join("") +
	        '</div><ul class="legend">' + parts.map(function (p) {
	          return '<li><span class="dot ' + p[2] + '"></span><span>' + p[0] + '</span><span class="n">' + num(p[1]) + '</span><span class="pct">' + num(p[1] / all * 100, 1) + "%</span></li>";
	        }).join("") + "</ul>") +
	      card("Revenue by gift basket", "Sales order value per basket (USD)", '<ul class="bars">' + bars + "</ul>") + "</div></div>";
	  }

	  // ---------- page ----------
	  var VIEWS = { today: today, suppliers: suppliers, stock: stock, humidity: humidity, sales: sales };
	  function current() {
	    var t = location.hash.replace("#", "");
	    return VIEWS[t] ? t : "today";
	  }
	  function render() {
	    var tab = current();
	    document.querySelectorAll(".tabs button").forEach(function (b) { b.setAttribute("aria-selected", String(b.dataset.tab === tab)); });
	    app.innerHTML = '<div class="wrap">' + VIEWS[tab]() + "</div>";
	    var copy = document.getElementById("copy");
	    if (copy) copy.addEventListener("click", copyBrief);
	    var item = document.getElementById("item");
	    if (item) item.addEventListener("change", pickLot);
	  }
	  function tabsBar() {
	    var nav = document.querySelector(".tabs .wrap"), urgent = board.monday.actions.filter(function (a) { return (TYPES[a.type] || {}).cls === "crit"; }).length;
	    nav.innerHTML = TABS.map(function (t) {
	      return '<button type="button" role="tab" data-tab="' + t[0] + '">' + t[1] + (t[0] === "today" && urgent ? '<span class="count">' + urgent + "</span>" : "") + "</button>";
	    }).join("");
	    nav.querySelectorAll("button").forEach(function (b) {
	      b.addEventListener("click", function () { location.hash = b.dataset.tab; });
	    });
	  }
	  function header() {
	    var w = board.warehouse;
	    document.getElementById("where").textContent = "Sam's operations desk · " + (w.name || w.id) + (w.city ? ", " + w.city + (w.state ? ", " + w.state : "") : "");
	    document.getElementById("asof").textContent = dayLabel(board.asOf, true);
	    document.getElementById("bi").href = board.dashboard;
	  }
	  function toast(text) {
	    var t = document.getElementById("toast");
	    t.textContent = text;
	    t.classList.add("show");
	    setTimeout(function () { t.classList.remove("show"); }, 1800);
	  }
	  function copyBrief() {
	    var text = "Sleigh Board, " + dayLabel(board.asOf, true) + "\n" + board.headline + "\n\n" + board.monday.actions.map(function (a) {
	      return a.rank + ". " + a.title + ": " + a.reason;
	    }).join("\n");
	    var done = function () { toast("Brief copied"); };
	    if (navigator.clipboard && window.isSecureContext) {
	      navigator.clipboard.writeText(text).then(done);
	    } else {
	      var area = document.createElement("textarea");
	      area.value = text;
	      document.body.appendChild(area);
	      area.select();
	      document.execCommand("copy");
	      area.remove();
	      done();
	    }
	  }
	  function pickLot(ev) {
	    var out = document.getElementById("lot"), id = ev.target.value;
	    if (!id) { out.innerHTML = ""; return; }
	    out.innerHTML = '<p class="hint">Looking for the next lot…</p>';
	    fetch(DATA + "?view=next&item=" + encodeURIComponent(id), { credentials: "same-origin" })
	      .then(function (r) { return r.json(); })
	      .then(function (r) { out.innerHTML = lotResult(r); })
	      .catch(function () { out.innerHTML = '<div class="result crit">The lot could not be read.</div>'; });
	  }
	  function load() {
	    fetch(DATA + "?view=board", { credentials: "same-origin" })
	      .then(function (r) {
	        var type = r.headers.get("Content-Type") || "";
	        if (type.indexOf("json") < 0) { location.reload(); throw new Error("signed out"); }
	        return r.json();
	      })
	      .then(function (data) {
	        if (data.error) throw new Error(data.error.message);
	        board = data;
	        header();
	        tabsBar();
	        render();
	      })
	      .catch(function (err) {
	        document.getElementById("live").className = "live off";
	        app.innerHTML = '<div class="wrap failed"><b>The Sleigh Board could not read its data.</b><p>' + esc(err.message) + "</p></div>";
	      });
	  }
	  window.addEventListener("hashchange", function () { if (board) { render(); window.scrollTo(0, 0); } });
	  load();
	})();
}

}
