class_name Companies
## The twelve businesses of Tickerton. Names, trades and buildings are fixed;
## which hidden personality each one has is dealt afresh every season, so
## you have to read the reports rather than remember the answers.
## `types` lists the personalities that make sense for the trade.

## The street being played: these twelve, or a live market's real companies.
static var now: Array = LIST

const LIST := [
	{
		"name": "Crumb & Co", "ticker": "CRMB", "trade": "Bakeries", "sales": 420.0, "color": "e8894a", "shape": "bakery",
		"types": ["steady", "compounder", "gem", "trap", "debtor"],
		"about": "Bakes bread overnight and sells it in 310 corner shops before noon.",
		"earns": "Lots of small sales every day. Flour, rent and early-morning wages are the big costs.",
		"buzz_up": "A film star is photographed queueing for a Crumb & Co bun",
		"buzz_down": "A loaf shaped like a sad face goes viral. Crumb & Co is a punchline for a day",
	},
	{
		"name": "Voltbug", "ticker": "VBUG", "trade": "Electric scooters", "sales": 180.0, "color": "7bc043", "shape": "garage",
		"types": ["hype", "growth", "turnaround", "cooked"],
		"about": "Makes beetle-shaped electric scooters and rents them by the minute.",
		"earns": "Sells scooters once, then earns rental fees. Factories have to be paid for up front.",
		"buzz_up": "A flying Voltbug concept sketch gets forty million views",
		"buzz_down": "Someone rides a Voltbug into the town fountain. The clip is everywhere",
	},
	{
		"name": "Dotwell Pharmacy", "ticker": "DOTW", "trade": "Health", "sales": 610.0, "color": "3bb7a6", "shape": "pharmacy",
		"types": ["compounder", "steady", "gem"],
		"about": "Neighbourhood pharmacies, plus Dotwell's own-label medicines.",
		"earns": "Own-label products cost little to make and sell at a good mark-up. People buy in good times and bad.",
		"buzz_up": "A breakfast show calls Dotwell's hand cream 'a tiny miracle'",
		"buzz_down": "A columnist says every pharmacy will be replaced by drones by spring",
	},
	{
		"name": "Faithful Water", "ticker": "FWTR", "trade": "Utilities", "sales": 540.0, "color": "4f9bd9", "shape": "water",
		"types": ["steady", "debtor"],
		"about": "Pumps, cleans and pipes the town's water. Has done so for 90 years.",
		"earns": "Everyone pays a water bill. Pipes are expensive, so borrowing is part of the business.",
		"buzz_up": "Faithful Water's mascot, Drip, wins best parade float",
		"buzz_down": "Tap water tastes faintly of mint for a day. Nobody knows why. It was harmless",
	},
	{
		"name": "Pixel Pond", "ticker": "PXPD", "trade": "Video games", "sales": 260.0, "color": "d85a9e", "shape": "arcade",
		"types": ["growth", "compounder", "hype", "cyclical", "cooked"],
		"about": "The studio behind Frog Duel and its nine sequels.",
		"earns": "A game costs a lot to make and almost nothing to copy, so a hit is very profitable.",
		"buzz_up": "A champion Frog Duel player proposes to their partner on stream",
		"buzz_down": "Fans are furious that the new frog is slightly the wrong green",
	},
	{
		"name": "Girder Brothers", "ticker": "GRDR", "trade": "Steel", "sales": 890.0, "color": "8a8fa3", "shape": "factory",
		"types": ["cyclical", "turnaround", "debtor", "trap"],
		"about": "Rolls steel beams for bridges, warehouses and one roller coaster.",
		"earns": "Furnaces cost the same to run full or half empty, so profit swings hard with orders.",
		"buzz_up": "A documentary about bridges makes steel briefly fashionable",
		"buzz_down": "A Girder Brothers beam is delivered to the wrong town, twice",
	},
	{
		"name": "Reel Time", "ticker": "REEL", "trade": "Cinemas", "sales": 330.0, "color": "c0392f", "shape": "cinema",
		"types": ["trap", "turnaround", "debtor"],
		"about": "Forty old cinemas and the last film rental counter in the region.",
		"earns": "Tickets mostly pay the film makers. The profit is in the popcorn.",
		"buzz_up": "A beloved old film returns for one night and queues go round the block",
		"buzz_down": "A critic gives Reel Time's seats two stars, 'one per spring'",
	},
	{
		"name": "Grumpy Kettle", "ticker": "KETL", "trade": "Coffee and tea", "sales": 300.0, "color": "6b4a3a", "shape": "cafe",
		"types": ["growth", "compounder", "hype", "cooked", "gem"],
		"about": "Cafes where the staff are politely rude and the tea is excellent.",
		"earns": "A cup costs pennies to fill. Growth comes from opening new cafes, which costs money first.",
		"buzz_up": "Being insulted by a Grumpy Kettle barista becomes a birthday tradition",
		"buzz_down": "A barista is accidentally nice. Customers demand refunds",
	},
	{
		"name": "Cloudcuckoo", "ticker": "CUKU", "trade": "Web hosting", "sales": 210.0, "color": "7f8cf0", "shape": "tech",
		"types": ["growth", "compounder", "hype", "cooked"],
		"about": "Keeps websites running from server rooms cooled by an actual mountain breeze.",
		"earns": "Customers pay every month and rarely leave. New customers cost a lot to win.",
		"buzz_up": "A famous blogger says Cloudcuckoo 'just feels fast'",
		"buzz_down": "A chart claims websites are over. The chart is on a website",
	},
	{
		"name": "Sock Drawer", "ticker": "SOCK", "trade": "Clothing", "sales": 240.0, "color": "f0b429", "shape": "shop",
		"types": ["gem", "trap", "steady", "cooked"],
		"about": "Only makes socks. Sells 60 million pairs a year and a lot of singles.",
		"earns": "Plain products, repeat customers. The risk is a warehouse full of last year's patterns.",
		"buzz_up": "The mayor wears odd Sock Drawer socks and starts a trend",
		"buzz_down": "Barefoot week is trending. Sock Drawer shares wobble",
	},
	{
		"name": "Tugboat Freight", "ticker": "TUGS", "trade": "Shipping", "sales": 760.0, "color": "2f6f8f", "shape": "harbor",
		"types": ["cyclical", "debtor", "gem", "turnaround"],
		"about": "Moves containers up and down the coast in 44 stubborn little ships.",
		"earns": "Paid per container. Ships and fuel cost the same whether the decks are full or empty.",
		"buzz_up": "A Tugboat captain rescues a dog. The dog now has a hat",
		"buzz_down": "A ship is stuck sideways in the harbour for an afternoon",
	},
	{
		"name": "Sunpatch Solar", "ticker": "SUNP", "trade": "Energy", "sales": 230.0, "color": "f4a261", "shape": "solar",
		"types": ["hype", "cyclical", "turnaround", "debtor", "growth"],
		"about": "Fits solar roofs and sells the spare power back to the town.",
		"earns": "Installation is paid once, power sales trickle in for 20 years. Panels are bought in advance.",
		"buzz_up": "Children vote Sunpatch the coolest roof in town",
		"buzz_down": "It rains for nine days and everyone blames Sunpatch",
	},
]

## One season's cast. Twelve parts for twelve companies.
const CAST := ["compounder", "compounder", "steady", "steady", "gem", "growth", "hype", "trap", "debtor", "cooked", "cyclical", "turnaround"]

## What the reveal at the end of a season calls each personality.
const PERSONALITY := {
	"compounder": {"name": "Quiet compounder", "clue": "High returns on its owners' money, year after year, and enough cash to pay for its own growth."},
	"steady": {"name": "Steady earner", "clue": "Slow sales growth, dependable margins and a dividend its cash flow could cover."},
	"gem": {"name": "Overlooked gem", "clue": "Growing, low debt, real cash coming in, and still priced like a business going nowhere."},
	"growth": {"name": "Real growth", "clue": "Fast sales growth with margins rising alongside, so growth was turning into profit."},
	"hype": {"name": "Hype stock", "clue": "Exciting sales growth, but it lost money on them and kept selling new shares to stay afloat."},
	"trap": {"name": "Value trap", "clue": "The P/E looked cheap because the market expected profits to shrink. Sales and margins were already sliding."},
	"debtor": {"name": "Over-borrowed", "clue": "A decent business carrying far too much debt. Interest ate more of the profit every quarter."},
	"cooked": {"name": "Cooked books", "clue": "Profits grew but the cash never arrived. Unpaid customer bills piled up much faster than sales."},
	"cyclical": {"name": "Cycle rider", "clue": "Profits swing with the economy. It looks cheapest at the top of the cycle and scariest at the bottom."},
	"turnaround": {"name": "Turnaround", "clue": "Ugly past, but margins had started to recover and debt was coming down."},
}

## Deal personalities so each fits its company.
static func deal(rng: RandomNumberGenerator) -> Array:
	while true:
		var pool := CAST.duplicate()
		var out := []
		out.resize(LIST.size())
		var order := range(LIST.size())
		_shuffle(order, rng)
		# Fussiest companies choose first.
		order.sort_custom(func(a, b): return LIST[a].types.size() < LIST[b].types.size())
		var ok := true
		for i in order:
			var fits := []
			for t in pool:
				if LIST[i].types.has(t):
					fits.append(t)
			if fits.is_empty():
				ok = false
				break
			var pick: String = fits[rng.randi() % fits.size()]
			out[i] = pick
			pool.erase(pick)
		if ok:
			return out
	return []


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
