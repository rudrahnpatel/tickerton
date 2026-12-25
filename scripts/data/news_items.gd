class_name NewsItems
## {n} is the company name. `noise` moves the mood around a stock and fades.
## `signal` changes the business itself: sales, growth or margin.

const NOISE := [
	{"t": "Broker cuts {n} to 'sell' after a long lunch", "b": "No new facts in the note, just a new opinion.", "s": -0.10},
	{"t": "Broker calls {n} a 'must own'", "b": "The report is 40 pages long and repeats last quarter's numbers.", "s": 0.09},
	{"t": "Big fund sells its {n} shares", "b": "The fund says it needs cash to repay its own investors.", "s": -0.11},
	{"t": "Rumour: {n} may be bought by a rival", "b": "Nobody can find who said it first.", "s": 0.13},
	{"t": "{n} boss skips a conference, traders fret", "b": "The boss had a cold.", "s": -0.08},
	{"t": "{n} trends on social media", "b": "Mostly rocket pictures. Trading volume triples.", "s": 0.14},
	{"t": "Famous investor says {n} is 'boring'", "b": "The remark was about the logo.", "s": -0.09},
	{"t": "{n} wins 'Best Place to Work'", "b": "A lovely trophy. No effect on sales.", "s": 0.06},
	{"t": "One bad week of sales at {n}", "b": "Roadworks outside the main depot. They finished on Friday.", "s": -0.12},
]

const SIGNAL := [
	{"t": "{n} signs a five-year supply deal", "b": "The new customer is worth about 8% of yearly sales.", "sales": 0.08, "growth": 0.03, "margin": 0.0},
	{"t": "{n} loses its largest customer", "b": "The customer made up about 9% of sales and has gone to a rival.", "sales": -0.09, "growth": -0.03, "margin": -0.005},
	{"t": "New rival undercuts {n} on price", "b": "{n} says it will match the lower prices. Margins will feel it.", "sales": 0.0, "growth": -0.03, "margin": -0.02},
	{"t": "{n} finds a cheaper way to work", "b": "A redesigned process trims costs for good.", "sales": 0.0, "growth": 0.0, "margin": 0.018},
	{"t": "Customers accept a price rise at {n}", "b": "Prices are up 4% and sales volumes held. That is pricing power.", "sales": 0.03, "growth": 0.0, "margin": 0.02},
	{"t": "{n} recalls a faulty product line", "b": "The fix is permanent and so is part of the cost.", "sales": -0.04, "growth": -0.02, "margin": -0.015},
]

## Hints that only turn up at companies where they mean something.
const HINTS := {
	"cooked": [
		{"t": "{n} finance chief quits without notice", "b": "The statement thanks them for 'creative contributions'. No successor is named.", "s": -0.05},
		{"t": "{n} changes how it counts a sale", "b": "Orders now count as sales before the customer has paid.", "s": 0.02},
		{"t": "Supplier says {n} is slow to settle bills", "b": "Odd, for a company reporting record profits.", "s": -0.03},
	],
	"debtor": [
		{"t": "Lender raises the rate on {n}'s loans", "b": "Old loans are being replaced with more expensive ones.", "s": -0.05},
		{"t": "{n} borrows to pay its dividend", "b": "The board calls it 'confidence'. The cash flow statement calls it a new loan.", "s": 0.02},
	],
	"trap": [
		{"t": "{n} closes more branches", "b": "Fewer customers come each year. The dividend stays, for now.", "s": -0.04},
		{"t": "'So cheap!' says a columnist about {n}", "b": "The column compares today's price with last year's profit.", "s": 0.05},
	],
	"hype": [
		{"t": "{n} announces a bold 20-year vision", "b": "It also quietly sells new shares to pay this year's wages.", "s": 0.08},
		{"t": "Queue forms to buy {n} shares", "b": "Several buyers could not say what the company makes.", "s": 0.10},
	],
	"turnaround": [
		{"t": "New boss at {n} sells the company jet", "b": "Loss-making branches closed, debt repaid ahead of schedule.", "s": 0.03},
	],
	"gem": [
		{"t": "No analysts attend {n}'s yearly meeting", "b": "Sales grew again. There was cake left over.", "s": 0.0},
	],
	"compounder": [
		{"t": "{n} opens ten more sites from its own cash", "b": "No borrowing, no new shares.", "s": 0.02},
	],
}

const MACRO := [
	{"t": "Markets cheer a sunny economic forecast", "b": "Everything goes up together, good companies and bad.", "s": 0.12},
	{"t": "Shares everywhere slide on recession talk", "b": "Prices fall across town. Ask whether the businesses changed.", "s": -0.15},
	{"t": "Interest rates cut", "b": "Borrowing gets cheaper and savers look to shares.", "s": 0.10},
	{"t": "Interest rates raised", "b": "Loans cost more, and safe savings look better than they did.", "s": -0.10},
	{"t": "Panic! Biggest one-week fall in years", "b": "Everyone is selling because everyone is selling.", "s": -0.24},
	{"t": "New investors pour into the market", "b": "Taxi drivers are giving stock tips.", "s": 0.16},
]

const VERDICT := {
	"noise": "Looking back: this moved the mood, not the business. The effect faded within weeks.",
	"signal": "Looking back: this changed what the company earns, so the value moved too.",
	"hint": "Looking back: this was a clue about the company's real condition.",
	"live": "",
	"halt": "Looking back: a halt stops the clock, not the fall. It buys time to think instead of panic.",
	"limit": "Looking back: the limit did not change where the price was going. It only made the trip slower, with the door shut.",
	"macro": "Looking back: the whole town moved together. It said little about any one company.",
}
