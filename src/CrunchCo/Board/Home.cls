/// F4: the Sleigh Board, the one screen Sam uses: the Monday brief, KPI tiles, ranked actions, suppliers, stock,
/// humidity and sales on tabs, in a light or dark theme. Plain HTML, CSS and JavaScript, with no build step and no
/// external request (decisions 2026-12-09 and 2026-12-10, SDD section 10); the data comes from CrunchCo.Board.Data
/// in the same web application, so the IRIS login protects both. Served at
/// /csp/sleighboard/CrunchCo.Board.Home.cls; /csp/sleighboard/index.html opens it.
Class CrunchCo.Board.Home Extends %CSP.Page
{

Parameter CHARSET = "UTF-8";

Parameter CONTENTTYPE = "text/html";

/// Web application of the page and its data (created by CrunchCo.Installer, password login).
Parameter WEBAPP = "/csp/sleighboard";

/// Path of the page, e.g. for http://localhost:52773 + Path().
ClassMethod Path() As %String
{
	quit ..#WEBAPP_"/CrunchCo.Board.Home.cls"
}

/// Short link to the Sleigh Board: a static page of the web application that forwards to this page. IRIS serves
/// no page at the bare application root, so the short link names index.html.
ClassMethod HomePath() As %String
{
	quit ..#WEBAPP_"/index.html"
}

/// Folder of the static files of the web application (only index.html), under the csp folder of the instance.
ClassMethod HomeDir() As %String
{
	quit ##class(%File).NormalizeDirectory(##class(%File).SubDirectoryName($system.Util.InstallDirectory()_"csp", "sleighboard"))
}

/// The short link page: plain HTML, forwards at once to the Sleigh Board page and also offers the link.
ClassMethod HomePage() As %String
{
	set page = $zconvert(..Path(), "O", "HTML")
	quit "<!DOCTYPE html>"_$char(10)_"<html lang=""en""><head><meta charset=""utf-8"">"
		_"<meta http-equiv=""refresh"" content=""0; url="_page_""">"
		_"<title>Sleigh Board</title></head>"_$char(10)
		_"<body style=""font-family: sans-serif; background: #F4F6F5; color: #1F2A24"">"
		_"<p>Opening the <a href="""_page_""">Sleigh Board</a>...</p></body></html>"_$char(10)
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

/// The page: XData Page with the style (XData Style), the script (XData Script) and the logo (XData Logo) put in place.
ClassMethod Html() As %String
{
	set page = $replace($replace(..XData("Page"), "@@CSS@@", ..XData("Style")), "@@JS@@", ..XData("Script"))
	quit $replace(page, "@@LOGO@@", $translate(..XData("Logo"), $char(10)))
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

/// The logo, 96 x 96 PNG in base64 (web/brand/sleigh-board-logo-96.png, made from web/brand/sleigh-board-logo.jpeg),
/// shown at 48 x 48 and as the tab icon. Inside the page, so the page still makes no request of its own for files.
XData Logo [ MimeType = text/plain ]
{
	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
}

XData Page [ MimeType = text/html ]
{
	<!DOCTYPE html>
	<html lang="en">
	<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<title>Sleigh Board</title>
	<link rel="icon" type="image/png" href="data:image/png;base64,@@LOGO@@">
	<script>
	// The theme is set before the page is drawn: the saved choice, else the system setting.
	(function () {
	  var t = null;
	  try { t = localStorage.getItem("sleighboard.theme"); } catch (e) { t = null; }
	  if (t !== "dark" && t !== "light") t = window.matchMedia && matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
	  document.documentElement.setAttribute("data-theme", t);
	})();
	</script>
	<style>
	@@CSS@@
	</style>
	</head>
	<body>
	<header class="top"><div class="wrap">
	<div class="brand">
	<img class="logo" src="data:image/png;base64,@@LOGO@@" width="48" height="48" alt="">
	<div><h1>Sleigh Board</h1><p id="where">Sam's operations desk</p></div>
	</div>
	<div class="meta">
	<span class="chip">Reference date <b id="asof" class="mono">…</b> <span class="tag">Frozen snapshot</span></span>
	<span class="live" id="live"><i></i>Live SCO data</span>
	<a class="btn" href="/crunchco/api/v1/docs" target="_blank" rel="noopener">API docs</a>
	<button class="btn theme" id="theme" type="button" title="Switch to dark mode" aria-label="Switch to dark mode"><svg class="moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M20.5 14.2A8.5 8.5 0 0 1 9.8 3.5a8.5 8.5 0 1 0 10.7 10.7z"/></svg><svg class="sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.2"/><path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.6 1.6M17.1 17.1l1.6 1.6M5.3 18.7l1.6-1.6M17.1 6.9l1.6-1.6"/></svg><span>Dark</span></button>
	<a class="signout" href="?IRISLogout=end">Sign out</a>
	</div>
	</div></header>
	<nav class="tabs" role="tablist"><div class="wrap"></div></nav>
	<main id="app"><div class="wrap loading">Reading the Monday brief from SCO…</div></main>
	<footer><div class="wrap"><span>Sleigh Board · CrunchCo Distribution · InterSystems Supply Chain Orchestrator</span><span>Read only. The numbers come from SCO data, its analytics cubes and the Sleigh Board KPIs.</span></div></footer>
	<div class="toast" id="toast" role="status"></div>
	<script>
	@@JS@@
	</script>
	</body>
	</html>
}

XData Style [ MimeType = text/css ]
{
	:root{color-scheme:light;--bg:#F4F6F5;--card:#FFFFFF;--line:#E3E7E5;--soft:#F0F3F1;--rowline:#EEF1EF;--hoverline:#C9D1CD;--hoverbg:#FAFBFA;--ink:#1F2A24;--muted:#66736C;--faint:#84918A;--pine2:#1F6B42;--tab:#14452F;--primary:#14452F;--primaryhover:#0F3A27;--primaryink:#FFFFFF;--series:#1F6B42;--seriesstrong:#14452F;--ok:#2E7D4F;--okbg:#E8F4EC;--okline:#BFDDC9;--warn:#B7791F;--warnink:#8A5A12;--warnbg:#FFF6E0;--warnline:#F0D59A;--crit:#C0392B;--critink:#A93226;--critbg:#FDECEA;--critline:#F2C1BB;--gold:#D9B23B;--c1:#BF3C2D;--c2:#E77707;--c3:#CDB71E;--c4:#2A7C4C;--brieftop:#F6FBF8;--briefline:#CFE3D6;--tipbg:#1F2A24;--tipink:#FFFFFF;--arrow:url("data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' width='10' height='6'%3E%3Cpath d='M0 0l5 6 5-6z' fill='%2366736C'/%3E%3C/svg%3E");--mono:ui-monospace,"Cascadia Mono","Segoe UI Mono",Consolas,monospace;--radius:14px;--shadow:0 1px 2px rgba(20,40,30,.04),0 4px 16px rgba(20,40,30,.05)}
	:root[data-theme=dark]{color-scheme:dark;--bg:#0F1F18;--card:#16291F;--line:#2A4636;--soft:#1D3427;--rowline:#223A2D;--hoverline:#3A5C48;--hoverbg:#1B3125;--ink:#F2EFE6;--muted:#A9B9AE;--faint:#7C9285;--pine2:#7FD8A6;--tab:#9BE3BC;--primary:#2E7D4F;--primaryhover:#276E46;--primaryink:#FFFFFF;--series:#5FC491;--seriesstrong:#9BE3BC;--ok:#3DB97A;--okbg:#173B2A;--okline:#2B6047;--warn:#D9A53A;--warnink:#F2C66D;--warnbg:#3A2F14;--warnline:#6B5522;--crit:#F06A60;--critink:#FF9C94;--critbg:#40201D;--critline:#7D3A33;--gold:#D9AE3A;--c1:#F46B63;--c2:#AC5F1D;--c3:#BA9A0D;--c4:#30A576;--brieftop:#1A3326;--briefline:#2E5240;--tipbg:#F2EFE6;--tipink:#0F1F18;--arrow:url("data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' width='10' height='6'%3E%3Cpath d='M0 0l5 6 5-6z' fill='%23A9B9AE'/%3E%3C/svg%3E");--shadow:0 1px 2px rgba(0,0,0,.28),0 6px 20px rgba(0,0,0,.22)}
	*{box-sizing:border-box}
	html,body{margin:0;background:var(--bg);color:var(--ink);font:14px/1.45 "Segoe UI",system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif;-webkit-font-smoothing:antialiased}
	body,.top,.tabs,.card,.action,.chip,.btn,.badge{transition:background-color .2s,border-color .2s,color .2s}
	a{color:var(--pine2)}
	:focus-visible{outline:2px solid var(--pine2);outline-offset:2px}
	.mono{font-family:var(--mono);font-variant-numeric:tabular-nums}
	.wrap{max-width:1360px;margin:0 auto;padding:0 20px}
	.top{background:var(--card);border-bottom:1px solid var(--line)}
	.top .wrap{display:flex;align-items:center;justify-content:space-between;gap:16px;padding-top:14px;padding-bottom:14px;flex-wrap:wrap}
	.brand{display:flex;align-items:center;gap:12px}
	.brand .logo{display:block;width:48px;height:48px;flex:none}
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
	.btn:hover{border-color:var(--hoverline);background:var(--hoverbg)}
	.btn.primary{background:var(--primary);border-color:var(--primary);color:var(--primaryink)}
	.btn.primary:hover{background:var(--primaryhover);border-color:var(--primaryhover)}
	.btn svg{width:14px;height:14px}
	.theme svg{width:15px;height:15px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}
	.theme .sun{display:none}
	:root[data-theme=dark] .theme .sun{display:block}
	:root[data-theme=dark] .theme .moon{display:none}
	.signout{font-size:12.5px;color:var(--muted);text-decoration:none}
	.signout:hover{color:var(--ink)}
	.tabs{background:var(--card);border-bottom:1px solid var(--line);position:sticky;top:0;z-index:5}
	.tabs .wrap{display:flex;gap:4px;overflow-x:auto;scrollbar-width:none}
	.tabs button{appearance:none;border:0;background:none;padding:12px 14px 11px;font:600 13.5px/1 inherit;color:var(--muted);border-bottom:2px solid transparent;cursor:pointer;white-space:nowrap}
	.tabs button:hover{color:var(--ink)}
	.tabs button[aria-selected=true]{color:var(--tab);border-bottom-color:var(--tab)}
	.tabs .count{display:inline-block;min-width:18px;margin-left:6px;padding:1px 6px;border-radius:999px;background:var(--critbg);color:var(--critink);font-size:11px;text-align:center;cursor:pointer}
	.tabs .count:hover{box-shadow:0 0 0 2px var(--crit)}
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
	.brief{padding:20px 22px;border-color:var(--briefline);background:linear-gradient(180deg,var(--brieftop) 0,var(--card) 70%)}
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
	.action{transition:box-shadow .3s}.action:focus{outline:none}.action.flash{box-shadow:0 0 0 3px var(--crit)}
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
	td{padding:9px 10px;border-bottom:1px solid var(--rowline);vertical-align:middle}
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
	.shelf{display:flex;gap:2px;height:16px;border-radius:999px;overflow:hidden;margin:6px 0 14px}
	.shelf span{display:block;height:100%;min-width:3px}
	.c1{background:var(--c1)}.c2{background:var(--c2)}.c3{background:var(--c3)}.c4{background:var(--c4)}.c5{background:var(--faint)}
	.legend{list-style:none;margin:0;padding:0;display:grid;gap:8px}
	.legend li{display:grid;grid-template-columns:12px 1fr auto 64px;gap:10px;align-items:center}
	.legend .dot{width:12px;height:12px;border-radius:4px}
	.legend .pct{text-align:right;color:var(--muted);font-family:var(--mono)}
	.bars{list-style:none;margin:0;padding:0;display:grid;gap:10px}
	.bars li{display:grid;grid-template-columns:minmax(140px,40%) 1fr 92px;gap:12px;align-items:center}
	.bars .label{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
	.bars .track{height:10px;border-radius:999px;background:var(--soft);overflow:hidden}
	.bars .track i{display:block;height:100%;border-radius:999px;background:var(--series)}
	.picker{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
	select{appearance:none;padding:8px 34px 8px 12px;border:1px solid var(--line);border-radius:10px;background:var(--card) var(--arrow) no-repeat right 12px center;font:inherit;color:var(--ink);min-width:260px;max-width:100%}
	.result{margin-top:14px;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:var(--soft)}
	.result.ok{background:var(--okbg);border-color:var(--okline)}.result.crit{background:var(--critbg);border-color:var(--critline)}
	.kv{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:12px;margin-top:10px}
	.kv div{font-size:11px;font-weight:700;letter-spacing:.6px;text-transform:uppercase;color:var(--muted)}
	.kv b{display:block;margin-top:3px;font-family:var(--mono);font-size:15px;font-weight:600;color:var(--ink);letter-spacing:0;text-transform:none;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
	.hero{display:grid;grid-template-columns:auto 1fr;gap:22px;align-items:center}
	.hero .big{font-family:var(--mono);font-size:54px;font-weight:600;line-height:1;letter-spacing:-1.5px}
	.hero.crit .big{color:var(--critink)}.hero.warn .big{color:var(--warnink)}.hero.ok .big{color:var(--pine2)}
	.chartbox{position:relative}
	.chart{width:100%;height:auto;display:block;touch-action:pan-y}
	.chart text{font:11px "Segoe UI",system-ui,sans-serif;fill:var(--muted)}
	.chart .axis{stroke:var(--line)}
	.chart .band{fill:var(--critbg);opacity:.75}
	.chart .alert{stroke:var(--crit);stroke-width:1.5;stroke-dasharray:5 4}
	.chart text.alert-label{fill:var(--critink);font-weight:600}
	.chart .area{fill:var(--series);opacity:.1}
	.chart .seen{fill:none;stroke:var(--seriesstrong);stroke-width:2.5;stroke-linejoin:round}
	.chart .ahead{fill:none;stroke:var(--series);stroke-width:2;stroke-dasharray:6 4;stroke-linejoin:round}
	.chart .dot{fill:var(--seriesstrong);stroke:var(--card);stroke-width:2}
	.chart .peak{fill:var(--crit);stroke:var(--card);stroke-width:2}
	.chart text.peak-label{fill:var(--ink);font-weight:600}
	.chart .cross{stroke:var(--faint);stroke-width:1;stroke-dasharray:3 3}
	.chart .hdot{fill:var(--card);stroke:var(--seriesstrong);stroke-width:2.5}
	.tip{position:absolute;transform:translate(-50%,calc(-100% - 12px));padding:6px 10px;border-radius:8px;background:var(--tipbg);color:var(--tipink);font-size:12px;line-height:1.3;white-space:nowrap;pointer-events:none;box-shadow:var(--shadow)}
	.tip b{font-family:var(--mono);font-size:13px;margin-right:6px}
	.empty{padding:18px 0;color:var(--muted)}
	.loading,.failed{padding:60px 0;text-align:center;color:var(--muted)}
	.failed b{color:var(--critink)}
	footer{padding:0 0 28px;color:var(--faint);font-size:12px}
	footer .wrap{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;border-top:1px solid var(--line);padding-top:14px}
	.toast{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);padding:9px 16px;border-radius:10px;background:var(--tipbg);color:var(--tipink);font-size:13px;opacity:0;transition:opacity .2s;pointer-events:none}
	.toast.show{opacity:1}
	@media (max-width:1180px){.g5{grid-template-columns:repeat(3,minmax(0,1fr))}.g4{grid-template-columns:repeat(2,minmax(0,1fr))}}
	@media (max-width:860px){.g2,.g3{grid-template-columns:1fr}.span2{grid-column:auto}.g5{grid-template-columns:repeat(2,minmax(0,1fr))}.brief h2{font-size:19px}.hero{grid-template-columns:1fr}}
	@media (max-width:520px){.wrap{padding:0 12px}.g5,.g4{grid-template-columns:1fr}.action{grid-template-columns:minmax(0,1fr);padding:12px}.card{padding:14px}.brief{padding:16px}.brief h2{font-size:17px}.meta{gap:8px}.action .rank,.action .go{display:none}.bars li{grid-template-columns:1fr 80px}.bars .track{grid-column:1/-1;order:3}.meta .chip{display:none}.theme span{display:none}}
	@media (prefers-reduced-motion:reduce){*{transition:none!important}}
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
	      return '<li class="action ' + t.cls + '" id="act-' + a.rank + '" tabindex="-1"><span class="rank">' + String(a.rank).padStart(2, "0") + '</span><div><p class="title">' +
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
	      '<div class="row"><button class="btn primary" id="copy" type="button">Copy the brief</button>' +
	      '<span class="fine">Read only: nothing here changes SCO data.</span></div></section>' +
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
	      if (!r.Quantity) return "";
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
	    // Colors come from the theme (CSS classes), so the chart follows the light and dark mode without redrawing.
	    if (h.threshold != null) {
	      svg += '<rect class="band" x="' + L + '" y="' + y(100) + '" width="' + (W - L - R) + '" height="' + (y(h.threshold) - y(100)) + '"/>' +
	        '<line class="alert" x1="' + L + '" x2="' + (W - R) + '" y1="' + y(h.threshold) + '" y2="' + y(h.threshold) + '"/>' +
	        '<text class="alert-label" x="' + (W - R) + '" y="' + (y(h.threshold) - 6) + '" text-anchor="end">Alert ' + h.threshold + "%</text>";
	    }
	    var line = pts.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" ");
	    var area = line + " L" + x(pts[pts.length - 1].time).toFixed(1) + " " + y(lo) + " L" + x(pts[0].time).toFixed(1) + " " + y(lo) + " Z";
	    // Observed readings: solid line; forecast (from the last observed reading on): dashed.
	    var cut = 0;
	    pts.forEach(function (p, i) { if (p.kind === "observed") cut = i; });
	    var seen = pts.slice(0, cut + 1), ahead = pts.slice(cut);
	    var path = function (list) { return list.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" "); };
	    svg += '<path class="area" d="' + area + '"/>';
	    if (seen.length > 1) svg += '<path class="seen" d="' + path(seen) + '"/>';
	    if (ahead.length > 1) svg += '<path class="ahead" d="' + path(ahead) + '"/>';
	    pts.forEach(function (p) {
	      if (p.kind === "observed") svg += '<circle class="dot" cx="' + x(p.time) + '" cy="' + y(p.rh) + '" r="5"/>';
	    });
	    if (h.forecastMaxTime) {
	      var px = x(h.forecastMaxTime), py = y(h.forecastMax);
	      svg += '<circle class="peak" cx="' + px + '" cy="' + py + '" r="5"/><text class="peak-label" x="' + px + '" y="' + (py - 10) +
	        '" text-anchor="middle">Peak ' + h.forecastMax + "%</text>";
	    }
	    // Hover layer: a guide line and a ring on the nearest reading, with a tooltip (see hoverChart).
	    svg += '<g class="hover" visibility="hidden"><line class="cross" x1="0" x2="0" y1="' + T + '" y2="' + (H - B) + '"/><circle class="hdot" r="6" cx="0" cy="0"/></g>';
	    CHART = { pts: pts, x: x, y: y, W: W, H: H };
	    return '<div class="chartbox" id="hchart">' + svg + '</svg><div class="tip" hidden></div></div>';
	  }

	  var CHART = null;
	  function hoverChart(box) {
	    var svg = box.querySelector("svg"), g = svg.querySelector(".hover"), cross = g.querySelector("line"), ring = g.querySelector("circle"), tip = box.querySelector(".tip");
	    function hide() { g.setAttribute("visibility", "hidden"); tip.hidden = true; }
	    function show(ev) {
	      var r = svg.getBoundingClientRect(), sx = (ev.clientX - r.left) / r.width * CHART.W, best = null;
	      CHART.pts.forEach(function (p) { var d = Math.abs(CHART.x(p.time) - sx); if (!best || d < best.d) best = { d: d, p: p }; });
	      if (!best) { hide(); return; }
	      var px = CHART.x(best.p.time), py = CHART.y(best.p.rh);
	      cross.setAttribute("x1", px);
	      cross.setAttribute("x2", px);
	      ring.setAttribute("cx", px);
	      ring.setAttribute("cy", py);
	      g.setAttribute("visibility", "visible");
	      tip.innerHTML = "<b>" + num(best.p.rh) + "%</b>" + esc(hourLabel(best.p.time)) + " · " + (best.p.kind === "observed" ? "observed" : "forecast");
	      tip.hidden = false;
	      tip.style.left = Math.min(Math.max(px / CHART.W * r.width, 80), r.width - 80) + "px";
	      tip.style.top = py / CHART.H * r.height + "px";
	    }
	    svg.addEventListener("pointermove", show);
	    svg.addEventListener("pointerdown", show);
	    svg.addEventListener("pointerleave", hide);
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
	        '<div class="shelf">' + parts.map(function (p) { return p[1] ? '<span class="' + p[2] + '" style="width:' + p[1] / all * 100 + '%" title="' + p[0] + ": " + num(p[1]) + '"></span>' : ""; }).join("") +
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
	    var hc = document.getElementById("hchart");
	    if (hc) hoverChart(hc);
	  }
	  function tabsBar() {
	    var nav = document.querySelector(".tabs .wrap"), urgent = board.monday.actions.filter(function (a) { return (TYPES[a.type] || {}).cls === "crit"; }).length;
	    nav.innerHTML = TABS.map(function (t) {
	      var label = urgent + " urgent action" + (urgent === 1 ? "" : "s") + ": click to see " + (urgent === 1 ? "it" : "them");
	      return '<button type="button" role="tab" data-tab="' + t[0] + '"' + (t[0] === "today" && urgent ? ' aria-label="Today, ' + label + '"' : "") + ">" + t[1] +
	        (t[0] === "today" && urgent ? '<span class="count" data-jump title="' + label + '">' + urgent + "</span>" : "") + "</button>";
	    }).join("");
	    nav.querySelectorAll("button").forEach(function (b) {
	      b.addEventListener("click", function (ev) {
	        if (ev.target.closest("[data-jump]")) { showUrgent(); return; }
	        location.hash = b.dataset.tab;
	      });
	    });
	  }
	  // The red count on Today: open Today (if needed), scroll to the first urgent action and highlight all of them.
	  var jumpAfterRender = false;
	  function showUrgent() {
	    if (current() !== "today") { jumpAfterRender = true; location.hash = "today"; return; }
	    var list = app.querySelectorAll(".action.crit");
	    if (!list.length) return;
	    var still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
	    list[0].scrollIntoView({ block: "center", behavior: still ? "auto" : "smooth" });
	    list[0].focus({ preventScroll: true });
	    list.forEach(function (el) { el.classList.add("flash"); });
	    setTimeout(function () { list.forEach(function (el) { el.classList.remove("flash"); }); }, 2200);
	  }
	  function header() {
	    var w = board.warehouse;
	    document.getElementById("where").textContent = "Sam's operations desk · " + (w.name || w.id) + (w.city ? ", " + w.city + (w.state ? ", " + w.state : "") : "");
	    document.getElementById("asof").textContent = dayLabel(board.asOf, true);
	  }

	  // ---------- light and dark theme ----------
	  // The theme only switches CSS variables: the open tab, the chosen lot and the data stay as they are.
	  var THEME = "sleighboard.theme";
	  function theme() { return document.documentElement.getAttribute("data-theme") === "dark" ? "dark" : "light"; }
	  function saved() { try { return localStorage.getItem(THEME); } catch (e) { return null; } }
	  function showTheme() {
	    var b = document.getElementById("theme"), next = theme() === "dark" ? "light" : "dark";
	    b.title = "Switch to " + next + " mode";
	    b.setAttribute("aria-label", b.title);
	    b.querySelector("span").textContent = next === "dark" ? "Dark" : "Light";
	  }
	  function setTheme(t, keep) {
	    document.documentElement.setAttribute("data-theme", t);
	    if (keep) { try { localStorage.setItem(THEME, t); } catch (e) { /* private browsing: the choice is not kept */ } }
	    showTheme();
	  }
	  function themeButton() {
	    document.getElementById("theme").addEventListener("click", function () { setTheme(theme() === "dark" ? "light" : "dark", true); });
	    if (window.matchMedia) {
	      var system = matchMedia("(prefers-color-scheme: dark)");
	      var follow = function (ev) { if (!saved()) setTheme(ev.matches ? "dark" : "light", false); };
	      if (system.addEventListener) system.addEventListener("change", follow);
	    }
	    showTheme();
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
	  // Answers that are not JSON. 503: IRIS has no free connection (the Community Edition allows 8 at once); the session
	  // is still valid, so say so and let Sam try again. Any other: after 15 minutes without use the session ended and
	  // IRIS answered its login page; reload, so IRIS shows the login and then this page again.
	  function readJSON(r) {
	    if (r.status === 503) throw new Error("IRIS is busy: the Community Edition serves only a few connections at once. Try again in a minute.");
	    var type = r.headers.get("Content-Type") || "";
	    if (type.indexOf("json") < 0) { location.reload(); throw new Error("Your session ended. Log in again."); }
	    return r.json();
	  }

	  function pickLot(ev) {
	    var out = document.getElementById("lot"), id = ev.target.value;
	    if (!id) { out.innerHTML = ""; return; }
	    out.innerHTML = '<p class="hint">Looking for the next lot…</p>';
	    fetch(DATA + "?view=next&item=" + encodeURIComponent(id), { credentials: "same-origin" })
	      .then(function (r) { return readJSON(r); })
	      .then(function (r) { out.innerHTML = lotResult(r); })
	      .catch(function (err) { out.innerHTML = '<div class="result crit"><b>The lot could not be read.</b><p class="hint">' + esc(err.message) + "</p></div>"; });
	  }
	  function load() {
	    fetch(DATA + "?view=board", { credentials: "same-origin" })
	      .then(function (r) { return readJSON(r); })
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
	  window.addEventListener("hashchange", function () {
	    if (!board) return;
	    render();
	    if (jumpAfterRender) { jumpAfterRender = false; showUrgent(); } else window.scrollTo(0, 0);
	  });
	  themeButton();
	  load();
	})();
}

}
