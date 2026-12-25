class_name Explain
## Plain-language notes for every statement line and every checkup measure.

## [key, label, multiplier, bold, what it is, what to look for]
const INCOME := [
	["sales", "Sales", 1, true, "Everything customers paid for this year. Also called revenue or turnover.", "Rising year after year is the start of most good stories. Ask where the growth comes from."],
	["cogs", "Cost of goods", -1, false, "What it cost to make the things that were sold: flour, steel, server time.", "If it grows faster than sales, the company is losing its grip on prices or costs."],
	["gross", "Gross profit", 1, true, "Sales minus the cost of making the goods.", "A thick slice here leaves room for everything else."],
	["opex", "Running costs", -1, false, "Wages, rent, advertising, research, head office.", "Good companies let sales grow faster than this line."],
	["wear", "Wear and tear", -1, false, "Depreciation. A machine bought for ten years is charged a bit each year. No cash leaves today.", "Real money was spent earlier, or will be when the machine is replaced."],
	["ebit", "Operating profit", 1, true, "What the business itself earns, before lenders and the tax office are paid.", "The best single line for judging the business. Compare it with sales to get the operating margin."],
	["interest", "Interest", -1, false, "The price of borrowed money.", "If this eats more than a third of operating profit, the lenders are running the show."],
	["one_off", "One-off losses", -1, false, "Unusual charges, such as writing off money that will never be collected.", "Once is bad luck. Every year is a habit."],
	["tax", "Tax", -1, false, "The government's share of the profit.", "Usually a steady share of profit."],
	["ni", "Net profit", 1, true, "What is left for the owners. The famous 'bottom line'.", "Check it against cash from operations. Profit is an opinion, cash is a fact."],
]
## Real companies put far more than losses on this line, and often gains.
const OTHER := ["one_off", "Other items", -1, false, "Everything outside the main business: gains on investments, write-offs, and profit that belongs to other owners of shared businesses. In brackets, it cost money.", "If this line swings a lot, judge the company by its operating profit instead."]
const BALANCE := [
	["cash", "Cash", 1, false, "Money in the bank on the last day of the year.", "Enough to survive a bad year without begging for more."],
	["recv", "Owed by customers", 1, false, "Receivables: things sold but not yet paid for.", "It should grow about as fast as sales. If it races ahead, some of those sales may never turn into money."],
	["inv", "Stock on shelves", 1, false, "Inventory: goods made but not yet sold.", "Piling up faster than sales means customers are losing interest."],
	["fixed", "Buildings and machines", 1, false, "Things bought to be used for years.", "Heavy industries need a lot of this just to stand still."],
	["rest", "Everything else it has", 1, false, "Investments, brands bought with other companies, tax credits and more.", "A big number here is worth a look in the company's own annual report."],
	["assets", "Everything it has", 1, true, "Total assets. All the lines above added together.", "Always equals what it owes plus what the owners have."],
	["pay", "Owed to suppliers", 1, false, "Payables: bills it has not paid yet.", "Suppliers lending you money for free is handy, until they stop."],
	["debt", "Loans", 1, false, "Money borrowed from banks and bond holders. It has to be paid back whatever happens.", "Compare it with operating profit: how many years of profit would clear it?"],
	["owe", "Everything else it owes", 1, false, "Unpaid tax, pensions, customers' deposits, and other owners' part of shared businesses.", "Not all of it is debt, but all of it comes before you."],
	["equity", "Owners' share", 1, true, "Equity: what would be left for shareholders if everything were sold and every debt paid.", "Growing equity without selling new shares means the company is building real wealth."],
]
const CASHFLOW := [
	["ni", "Net profit", 1, false, "The starting point, copied from the income statement.", "Everything below turns this opinion into actual cash."],
	["da", "Add back wear and tear", 1, false, "It was charged against profit, but no cash left this year.", "Usually a steady number."],
	["d_recv", "More owed by customers", -1, false, "Sales that were counted as profit but not paid for yet.", "A big negative number every year is a warning: the profits are not arriving."],
	["d_inv", "More stock on shelves", -1, false, "Cash spent making goods that have not sold.", "Fine for a growing shop. Worrying if sales are flat."],
	["d_pay", "More owed to suppliers", 1, false, "Bills not paid yet, so the cash is still here.", "Helps this year, reverses later."],
	["cf_rest", "Other adjustments", 1, false, "Everything else that separates profit from cash, such as tax timing.", "If this is the biggest line on the page, read the company's own notes."],
	["cfo", "Cash from operations", 1, true, "The cash the everyday business really brought in.", "Over time it should be at least as big as net profit. If not, find out why."],
	["capex", "New buildings and machines", -1, false, "Capital expenditure: cash spent on things that last.", "Some of it only replaces what wore out. The rest is for growth."],
	["fcf", "Free cash flow", 1, true, "Cash left after keeping the business running and growing. It can pay dividends, clear debt or pile up.", "This is what a share is ultimately worth: a claim on future free cash."],
	["div", "Dividends paid", -1, false, "Cash handed to shareholders.", "Safe when it is comfortably smaller than free cash flow."],
	["stock", "Shares sold (bought back)", 1, false, "Positive: it sold new shares to raise cash. In brackets: it bought its own shares.", "Selling shares every year thins your slice. Buying them back thickens it."],
	["d_debt", "New loans (repaid)", 1, false, "Positive: it borrowed more. In brackets: it paid debt back.", "Borrowing to build can be fine. Borrowing to pay dividends is not."],
	["fin_rest", "Other cash in or out", 1, false, "Buying other companies, investments, lease payments and currency changes.", "Large swings here usually mean a takeover or money moved into savings."],
	["d_cash", "Change in cash", 1, true, "All the lines added up: how much the bank balance moved.", "It matches the change in Cash on the balance sheet, to the cent."],
]

## Checkup measures. good/bad are thresholds; `low` means lower is better.
const MEASURES := [
	{"group": "What you pay", "items": [
		{"k": "pe", "name": "P/E ratio", "low": true, "what": "Price to earnings. How many dollars you pay for each dollar of yearly profit.", "tip": "Low can mean bargain or trouble ahead. High can mean growth or hype. Never use it alone."},
		{"k": "fcf_yield", "name": "Free cash yield", "good": 0.05, "bad": 0.0, "what": "Free cash flow as a share of the price of the whole company.", "tip": "Compare it with the 2% your savings pay. More risk should pay you more."},
		{"k": "yield", "name": "Dividend yield", "neutral": true, "what": "Yearly dividend as a share of the price.", "tip": "A very high yield often means the market expects a cut."},
	]},
	{"group": "Is it growing?", "items": [
		{"k": "growth", "name": "Sales growth, 1 year", "good": 0.05, "bad": -0.005, "what": "How much more it sold in the last four quarters than in the four before.", "tip": "Growth only creates value if it brings profit with it."},
		{"k": "growth3", "name": "Sales growth, 3-year average", "good": 0.05, "bad": 0.0, "what": "The steady yearly rate that would explain three years of change.", "tip": "If this is much higher than the 1-year figure, growth is slowing."},
	]},
	{"group": "Is it a good business?", "items": [
		{"k": "op_margin", "name": "Operating margin", "good": 0.12, "bad": 0.05, "what": "How much of each dollar of sales is left after running the business.", "tip": "Watch the direction. A falling margin usually reaches the share price later."},
		{"k": "roe", "name": "Return on equity", "good": 0.15, "bad": 0.07, "what": "Profit for each dollar that belongs to the owners.", "tip": "Above 15% is strong, unless debt is doing the lifting."},
	]},
	{"group": "Can it survive a storm?", "items": [
		{"k": "debt_years", "name": "Debt in years of profit", "low": true, "good": 2.0, "bad": 3.8, "what": "How many years of operating profit it would take to repay every loan.", "tip": "Under two is comfortable. Over four is fragile."},
		{"k": "cover", "name": "Interest cover", "good": 6.0, "bad": 3.0, "what": "How many times operating profit covers the interest bill.", "tip": "Near one means a single bad year could be the last."},
	]},
	{"group": "Is the profit real?", "items": [
		{"k": "cash_conv", "name": "Cash per $1 of profit", "good": 0.9, "bad": 0.6, "what": "Cash from operations divided by net profit.", "tip": "Around or above $1.00 is healthy. Far below, for years, is the classic sign of cooked books."},
		{"k": "recv_growth", "name": "Growth in unpaid bills", "low": true, "vs": "growth", "what": "How fast the money owed by customers is growing.", "tip": "Compare it with sales growth. It should not race ahead."},
		{"k": "dilution", "name": "Change in share count", "low": true, "good": 0.005, "bad": 0.03, "what": "New shares issued in a year, as a share of the total.", "tip": "More shares means a thinner slice for you."},
	]},
]


static func show(k: String, v: float) -> String:
	if not is_finite(v):
		return "n/a"
	match k:
		"pe", "ps", "pb", "debt_years", "cover": return Fmt.ratio(v)
		"cash_conv": return Fmt.price(v)
		"fcf_yield", "yield", "dilution": return Fmt.signed_pct(v, 1) if k == "dilution" else Fmt.pct(v, 1)
		"growth", "growth3", "recv_growth": return Fmt.signed_pct(v, 1)
		_: return Fmt.pct(v, 1)


## 1 good, 0 so-so, -1 bad.
static func light(item: Dictionary, m: Dictionary, street: float) -> int:
	var v: float = m[item.k]
	if item.k == "pe":
		if not is_finite(v):
			return -1
		return 1 if v < street * 0.85 else (-1 if v > street * 1.6 else 0)
	if item.get("neutral", false):
		return 0 if v < 0.025 else (1 if m.div_cover > 1.05 else -1)
	if item.has("vs"):
		var d: float = v - maxf(m[item.vs], 0.0)
		return 1 if d < 0.05 else (-1 if d > 0.18 else 0)
	if not is_finite(v):
		return -1
	if item.get("low", false):
		return 1 if v < item.good else (-1 if v > item.bad else 0)
	return 1 if v > item.good else (-1 if v < item.bad else 0)


## The sum behind a measure, with this company's own numbers in it.
static func sum(k: String, m: Dictionary) -> String:
	var y: Dictionary = m.y
	var p: Dictionary = m.p
	match k:
		"pe": return "Price %s ÷ profit per share %s%s" % [Fmt.price(m.price), Fmt.price(m.eps), ", twelve months to %s" % CompanyScreen.month(y.get("ttm", y).date) if y.has("date") else ""]
		"fcf_yield": return "Free cash %s ÷ company price %s" % [Fmt.money_m(y.fcf), Fmt.money_m(m.cap)]
		"yield": return "Dividend %s ÷ price %s" % [Fmt.price(m.dividend), Fmt.price(m.price)]
		"growth": return "Sales %s, a year earlier %s" % [Fmt.money_m(y.sales), Fmt.money_m(p.sales)]
		"growth3": return "Average yearly change over three years to %s" % Fmt.money_m(y.sales)
		"op_margin": return "Operating profit %s ÷ sales %s. A year ago: %s" % [Fmt.money_m(y.ebit), Fmt.money_m(y.sales), Fmt.pct(m.op_margin_was, 1)]
		"roe": return "Net profit %s ÷ owners' share %s" % [Fmt.money_m(y.ni), Fmt.money_m(y.equity)]
		"debt_years": return "Loans %s ÷ operating profit %s" % [Fmt.money_m(y.debt), Fmt.money_m(y.ebit)]
		"cover": return "Operating profit %s ÷ interest %s" % [Fmt.money_m(y.ebit), Fmt.money_m(y.interest)]
		"cash_conv": return "Cash from operations %s ÷ net profit %s" % [Fmt.money_m(y.cfo), Fmt.money_m(y.ni)]
		"recv_growth": return "Owed by customers %s, a year earlier %s" % [Fmt.money_m(y.recv), Fmt.money_m(p.recv)]
		"dilution": return "%s shares, a year earlier %s" % [Fmt.count_m(y.shares), Fmt.count_m(p.shares)]
	return ""


const WORDS := [
	["Ask / buy price", "What you pay to buy a share right now."],
	["Balance sheet", "A snapshot of what a company has, what it owes, and what is left for the owners."],
	["Bear", "Someone who expects prices to fall. Also Bea."],
	["Bull", "Someone who expects prices to rise. Also Bo."],
	["Buyback", "A company buying its own shares. Fewer shares means each one owns more."],
	["Capital expenditure", "Money spent on things that last for years, such as ovens and ships."],
	["Cash flow statement", "Follows the actual cash in and out. The hardest statement to fake."],
	["Compounding", "Earning returns on your past returns. Slow at first, enormous later."],
	["Cyclical", "A business whose profits swing with the economy, such as steel or shipping."],
	["Depreciation", "Spreading the cost of a machine over the years it is used."],
	["Dilution", "Your slice shrinking because the company printed more shares."],
	["Diversification", "Owning several different things so one mistake cannot ruin you."],
	["Dividend", "Cash a company pays its shareholders, usually from profit."],
	["Drawdown", "How far you have fallen from your highest point."],
	["Earnings per share", "Net profit divided by the number of shares."],
	["Equity", "What belongs to the owners after all debts are paid."],
	["Expectancy", "Average result per trade: win rate times average win, minus loss rate times average loss."],
	["Free cash flow", "Cash left after running costs and investment. The raw material of value."],
	["Fund (index fund)", "One purchase that owns a slice of every company. Hard to beat for its price."],
	["Income statement", "Sales at the top, costs in the middle, profit at the bottom."],
	["Liquidity", "How easily something can be sold without moving its price."],
	["Margin (profit)", "Profit as a share of sales. 15% means 15 cents kept from each dollar."],
	["Margin of safety", "Paying well below what you think something is worth, in case you are wrong."],
	["Market cap", "The price of the whole company: share price times number of shares."],
	["Moat", "Whatever stops rivals from copying a company's profits: a brand, a network, a habit."],
	["Moving average", "The average price over the last so many days. Smooths out the noise."],
	["P/E ratio", "Share price divided by earnings per share. What you pay for a dollar of profit."],
	["Position size", "How much of your money is in one idea."],
	["Receivables", "Money customers owe for things already delivered."],
	["Resistance", "A price where sellers have tended to appear before."],
	["Return on equity", "Net profit divided by equity. How hard the owners' money works."],
	["Risk/reward", "What you stand to gain compared with what you would lose if wrong."],
	["Stop-loss", "An order that sells automatically if the price falls to a level you chose."],
	["Support", "A price where buyers have tended to appear before."],
	["Trend", "The general direction of a price, up, down or sideways."],
	["Value trap", "A stock that looks cheap because the business is shrinking."],
	["Volatility", "How wildly a price swings. Not the same thing as risk of ruin."],
	["Working capital", "Money tied up in unpaid bills and stock on shelves."],
	["Yield", "Yearly income divided by price."],
]
