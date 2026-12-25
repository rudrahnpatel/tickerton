class_name Roster
## The real companies on each live market's street, and the index fund that sells a slice of
## the whole market. No banks: their accounts are laid out differently from everyone else's.

const SUFFIX := {"nse": ".NS", "bse": ".BO", "us": ""}
const FUNDS := {
	"nse": {"symbol": "NIFTYBEES.NS", "name": "Nifty 50 fund", "full": "Nippon India ETF Nifty 50 BeES", "index": "Nifty 50"},
	"bse": {"symbol": "HDFCSENSEX.BO", "name": "Sensex fund", "full": "HDFC BSE Sensex ETF", "index": "Sensex"},
	"us": {"symbol": "SPY", "name": "S&P 500 fund", "full": "SPDR S&P 500 ETF Trust", "index": "S&P 500"},
}
const INDIA := [
	{"name": "Reliance", "ticker": "RELIANCE", "trade": "Fuel, phones and shops", "color": "3f7fc4", "shape": "factory",
		"about": "Reliance Industries refines oil, runs the Jio phone network and owns a huge chain of shops.",
		"earns": "Three very different businesses under one roof, so check which one the growth comes from."},
	{"name": "TCS", "ticker": "TCS", "trade": "IT services", "color": "8f6fd1", "shape": "tech",
		"about": "Tata Consultancy Services builds and runs computer systems for big companies around the world.",
		"earns": "It sells its people's time. Few machines to buy, so much of the profit arrives as cash."},
	{"name": "Hind. Unilever", "ticker": "HINDUNILVR", "trade": "Household goods", "color": "3bb7a6", "shape": "shop",
		"about": "Hindustan Unilever makes soap, shampoo, tea and other things found in most Indian homes.",
		"earns": "Small purchases, repeated for years. Brands let it charge a little more."},
	{"name": "Maruti Suzuki", "ticker": "MARUTI", "trade": "Cars", "color": "7bc043", "shape": "garage",
		"about": "India's biggest maker of passenger cars, controlled by Suzuki of Japan.",
		"earns": "Thin profit on each car, multiplied by a great many cars. Good years and bad years follow the economy."},
	{"name": "Sun Pharma", "ticker": "SUNPHARMA", "trade": "Medicines", "color": "e8894a", "shape": "pharmacy",
		"about": "India's largest drug maker, selling at home, in the US and elsewhere.",
		"earns": "Pills are cheap to make once approved. Research and approvals are the expensive part."},
	{"name": "Airtel", "ticker": "BHARTIARTL", "trade": "Phone networks", "color": "c0392f", "shape": "tech",
		"about": "Bharti Airtel runs mobile and broadband networks in India and across Africa.",
		"earns": "Towers and airwaves cost a fortune up front, often with borrowed money. Then customers pay every month."},
	{"name": "Britannia", "ticker": "BRITANNIA", "trade": "Biscuits", "color": "d8a13a", "shape": "bakery",
		"about": "Bakes Good Day, Marie Gold and many other biscuits, plus bread and dairy.",
		"earns": "Tiny packets sold in enormous numbers. Flour, sugar and palm oil prices move the profit."},
	{"name": "Tata Steel", "ticker": "TATASTEEL", "trade": "Steel", "color": "8a8fa3", "shape": "factory",
		"about": "Makes steel in India, the Netherlands and Britain.",
		"earns": "Furnaces cost the same to run full or half empty, so profit swings hard with the steel price."},
	{"name": "NTPC", "ticker": "NTPC", "trade": "Electricity", "color": "4f9bd9", "shape": "solar",
		"about": "India's biggest power producer, mostly coal with a growing share of solar. The government owns over half.",
		"earns": "Long contracts bring steady money. Power stations are expensive, so there is a lot of debt."},
	{"name": "Titan", "ticker": "TITAN", "trade": "Jewellery and watches", "color": "b5792c", "shape": "shop",
		"about": "Owner of Tanishq jewellery, Titan watches and Titan Eye+ spectacles.",
		"earns": "Most sales are gold jewellery. A lot of money sits on the shelves as stock."},
	{"name": "Adani Ports", "ticker": "ADANIPORTS", "trade": "Ports", "color": "356f9e", "shape": "harbor",
		"about": "India's largest private port operator, with Mundra as its giant.",
		"earns": "A port costs a great deal to build. After that, every extra container is mostly profit."},
	{"name": "PVR INOX", "ticker": "PVRINOX", "trade": "Cinemas", "color": "d85a9e", "shape": "cinema",
		"about": "India's largest cinema chain, formed when PVR and INOX merged.",
		"earns": "Tickets are shared with the film makers. Popcorn is not. Rent is due whether films are hits or flops."},
]
const US := [
	{"name": "Apple", "ticker": "AAPL", "trade": "Phones and services", "color": "8a8fa3", "shape": "tech",
		"about": "Makes the iPhone, Mac, iPad and Watch, and runs the App Store.",
		"earns": "People pay up for the devices, then keep paying for apps, storage and subscriptions."},
	{"name": "Nvidia", "ticker": "NVDA", "trade": "Computer chips", "color": "7bc043", "shape": "tech",
		"about": "Designs the chips that most artificial intelligence runs on. Other firms manufacture them.",
		"earns": "Very high profit on each chip. A handful of giant customers place many of the orders."},
	{"name": "Costco", "ticker": "COST", "trade": "Warehouse shops", "color": "c0392f", "shape": "shop",
		"about": "Warehouse stores where members buy in bulk.",
		"earns": "Goods are sold barely above cost. Yearly membership fees supply much of the profit."},
	{"name": "Starbucks", "ticker": "SBUX", "trade": "Coffee", "color": "2f8f6b", "shape": "cafe",
		"about": "The world's largest coffee chain.",
		"earns": "Coffee is cheap, but wages and rent are not. Busy shops spread those costs thinner."},
	{"name": "Johnson & J.", "ticker": "JNJ", "trade": "Medicines", "color": "e0574f", "shape": "pharmacy",
		"about": "Johnson & Johnson makes prescription drugs and medical equipment.",
		"earns": "Patents protect prices for years, then run out. New drugs have to keep arriving."},
	{"name": "Ford", "ticker": "F", "trade": "Cars and trucks", "color": "3f7fc4", "shape": "garage",
		"about": "Makes cars, vans and the F-Series pickup, and lends customers the money to buy them.",
		"earns": "Thin margins and heavy factories. Its lending arm makes the debt look enormous."},
	{"name": "Netflix", "ticker": "NFLX", "trade": "Streaming", "color": "b3262e", "shape": "cinema",
		"about": "Streams films and series to subscribers nearly everywhere.",
		"earns": "A show costs the same whether one person watches or a hundred million do."},
	{"name": "Take-Two", "ticker": "TTWO", "trade": "Video games", "color": "d85a9e", "shape": "arcade",
		"about": "Publisher of Grand Theft Auto, Red Dead Redemption and NBA 2K.",
		"earns": "Years of spending, then one giant launch. Profits come in lumps."},
	{"name": "Nucor", "ticker": "NUE", "trade": "Steel", "color": "6f7f8f", "shape": "factory",
		"about": "America's largest steel maker. It mostly melts scrap.",
		"earns": "Profit follows the steel price up and down, so one good year says little."},
	{"name": "FedEx", "ticker": "FDX", "trade": "Deliveries", "color": "8b45b5", "shape": "harbor",
		"about": "Moves parcels around the world by plane, truck and van.",
		"earns": "Planes fly whether full or empty, so a little more volume means a lot more profit."},
	{"name": "First Solar", "ticker": "FSLR", "trade": "Solar panels", "color": "e8a93a", "shape": "solar",
		"about": "Makes solar panels, many of them in American factories.",
		"earns": "Sells to big solar farms years ahead. Government support matters a great deal."},
	{"name": "American Water", "ticker": "AWK", "trade": "Water", "color": "4f9bd9", "shape": "water",
		"about": "Supplies water and handles waste water in a number of US states.",
		"earns": "Regulators set the prices. Steady profit, constant pipe laying, plenty of debt."},
	{"name": "Mondelez", "ticker": "MDLZ", "trade": "Biscuits and chocolate", "color": "7a4fb0", "shape": "bakery",
		"about": "The company behind Oreo, Cadbury and Milka.",
		"earns": "Small treats bought again and again. Cocoa prices can bite."},
]


static func companies(exchange: String) -> Array:
	var out := []
	for x in (US if exchange == "us" else INDIA):
		var y: Dictionary = x.duplicate()
		y.symbol = y.ticker + SUFFIX[exchange]
		out.append(y)
	return out
