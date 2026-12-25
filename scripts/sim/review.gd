class_name Review
## End-of-season report: separates good decisions from good luck.

const REASON_MIN := 2  ## facts out of three that must support a reason


static func grade(market: Market, book: Portfolio) -> Dictionary:
	var worth := book.worth()
	var you := worth / Portfolio.START_CASH - 1.0
	var fund: float = market.s.fund[-1] / market.s.fund[Market.PRE_DAYS] - 1.0
	var entries := []
	var backed := 0
	var picks := 0
	for j in book.s.journal:
		var r := book.entry_return(j)
		var fund_then: float = market.s.fund[Market.PRE_DAYS + j.day]
		var good: bool = j.id == Market.FUND or j.passed >= REASON_MIN
		var won: bool = r > 0.0
		entries.append({"j": j, "ret": r, "vs": r - (market.s.fund[-1] / fund_then - 1.0), "good": good, "won": won, "tag": tag(good, won)})
		if j.id != Market.FUND:
			picks += 1
			backed += int(good)
	var top: float = book.s.crowd / maxi(book.s.crowd_days, 1)
	var low := Portfolio.START_CASH
	var peak := 0.0
	var drop := 0.0
	for w in book.s.worth:
		peak = maxf(peak, w)
		low = minf(low, w)
		drop = maxf(drop, 1.0 - w / peak)
	var invested: bool = book.s.journal.size() > 0
	var marks := {
		"returns": clampf(55.0 + (you - fund) * 130.0 + you * 60.0, 0.0, 100.0),
		"reasons": 0.0 if not invested else (75.0 if picks == 0 else 100.0 * backed / picks),
		"spread": 0.0 if not invested else clampf(100.0 - maxf(top - 0.20, 0.0) * 180.0, 0.0, 100.0),
		"costs": 0.0 if not invested else clampf(100.0 - book.s.fees / Portfolio.START_CASH * 2500.0, 0.0, 100.0),
	}
	var total: float = marks.returns * 0.35 + marks.reasons * 0.35 + marks.spread * 0.2 + marks.costs * 0.1
	var letter := "D"
	for step in [[85.0, "A"], [70.0, "B"], [52.0, "C"]]:
		if total >= step[0]:
			letter = step[1]
			break
	return {"worth": worth, "you": you, "fund": fund, "entries": entries, "marks": marks, "total": total, "letter": letter,
		"drop": drop, "top": top, "backed": backed, "picks": picks}


static func tag(good: bool, won: bool) -> String:
	if good:
		return "Earned it" if won else "Unlucky"
	return "Got lucky" if won else "Lesson learned"
