class_name Lessons
## Lesson scripts. Step kinds:
##   say    a line from Bo or Bea
##   pick   one right answer out of a few; may show a small table or chart
##   tap    tap the right line in a statement
##   order  put lines in order
##   match  pair words with meanings
##   slide  set a slider to the right number
##   play   a hands-on demo, nothing to get wrong

const CHAPTERS := [
	{"name": "Owning a slice", "color": "e8894a", "lessons": ["share", "price", "compound", "eggs"]},
	{"name": "Reading the reports", "color": "3bb7a6", "lessons": ["income", "balance", "cash", "quality", "flags"]},
	{"name": "What is it worth?", "color": "7f8cf0", "lessons": ["pe", "traps", "tomorrow", "safety"]},
	{"name": "Trading the price", "color": "d85a9e", "lessons": ["candles", "stops", "odds", "mind"]},
]

const ALL := {
	"share": {"name": "What is a share?", "steps": [
		{"t": "say", "who": "bull", "mood": "happy", "text": "Picture the bakery on the corner. It is cut into 1,000 equal slices. Each slice is a share, and you can buy some."},
		{"t": "play", "demo": "slice", "text": "Drag to choose how many shares you own."},
		{"t": "pick", "q": "The bakery makes $5,000 profit this year. You own 100 of its 1,000 shares. How much of that profit is yours?", "opts": ["$100", "$500", "$5,000"], "a": 1, "why": "100 of 1,000 is one tenth, and one tenth of $5,000 is $500. The company may pay it to you, or keep it to grow. Either way it belongs to the owners."},
		{"t": "say", "who": "bear", "mood": "calm", "text": "Owning a slice also means owning the problems. If the bakery burns down, your slice is worth a slice of ashes. But you can never lose more than you paid."},
		{"t": "pick", "q": "Sock Drawer costs $12 a share. Girder Brothers costs $90 a share. Which company is cheaper?", "opts": ["Sock Drawer", "Girder Brothers", "You can't tell from that"], "a": 2, "why": "A share price only tells you the price of one slice. A cake cut into 10 slices has bigger slices than the same cake cut into 1,000."},
		{"t": "slide", "q": "A company has 200 million shares at $15 each. What is the price of the whole company, in billions?", "min": 1.0, "max": 6.0, "step": 0.5, "a": 3.0, "tol": 0.01, "pre": "$", "post": "bn", "why": "200 million × $15 = $3,000 million, or $3 billion. This is called the market cap."},
		{"t": "match", "q": "Match the words", "pairs": [["Share", "One slice of a company"], ["Market cap", "Price of all the slices"], ["Dividend", "Profit paid out to owners"], ["Shareholder", "Someone who owns a slice"]]},
	]},
	"price": {"name": "Price is not value", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "Imagine a neighbour who knocks every day and offers to buy your house. Some days they are thrilled and offer a fortune. Some days they are gloomy and offer half."},
		{"t": "say", "who": "bull", "mood": "calm", "text": "The house has not changed. Only the neighbour's mood has. That neighbour is the stock market."},
		{"t": "pick", "q": "The gloomy neighbour offers half of what your house is worth. What should you do?", "opts": ["Sell before they offer less", "Ignore them, or buy their house", "Repaint your house"], "a": 1, "why": "You never have to accept. Moody prices are there to serve you, not to instruct you. The investor Benjamin Graham called this neighbour Mr. Market."},
		{"t": "pick", "q": "It rains for a week and Sunpatch Solar falls 12%. Its contracts run for 20 years. What changed most?", "opts": ["The price", "The value of the business", "Both equally"], "a": 0, "why": "A week of rain barely dents 20 years of power sales. The price reacted to a mood."},
		{"t": "pick", "q": "Tugboat Freight loses a customer that made up a third of its sales. The price falls 12%. What changed?", "opts": ["Only the mood", "The business itself"], "a": 1, "why": "Losing a third of sales is real. The price fell for a good reason, and may not have fallen enough."},
		{"t": "say", "who": "bear", "mood": "happy", "text": "That's the whole game. When the price moves, ask one question: did the business change, or did the mood?"},
		{"t": "pick", "q": "In Tickerton, what does the weather show?", "opts": ["The market's mood", "How good the companies are", "Tomorrow's prices"], "a": 0, "why": "Rain is fear, sunshine is greed. The buildings show the businesses. Watch for good buildings in bad weather."},
	]},
	"compound": {"name": "Growth on growth", "steps": [
		{"t": "say", "who": "bull", "mood": "happy", "text": "Put $100 somewhere that earns 10%. After a year you have $110. Next year you earn 10% on $110, not on $100."},
		{"t": "slide", "q": "$110 grows by another 10%. How much do you have now?", "min": 110, "max": 130, "step": 1, "a": 121, "tol": 0.1, "pre": "$", "post": "", "why": "10% of $110 is $11, so $121. The extra dollar is growth on growth. It looks tiny. Wait and see."},
		{"t": "play", "demo": "compound", "text": "Drag the years and the rate. Watch what the last few years do."},
		{"t": "pick", "q": "A handy trick: divide 72 by the yearly rate to get the years it takes to double. At 9% a year, how long is that?", "opts": ["About 4 years", "About 8 years", "About 18 years"], "a": 1, "why": "72 ÷ 9 = 8 years. After 24 years your money has doubled three times: 8 times as much."},
		{"t": "pick", "q": "Ana invests from 20 to 30, then stops and lets it grow. Ben starts at 30 and invests the same yearly amount until 60. Both earn 9%. Who has more at 60?", "opts": ["Ben, he paid in three times as much", "Ana, she started earlier", "They are equal"], "a": 1, "why": "Ana's ten early payments had 30 to 40 years to double and double again. At 9% she ends up ahead, with a third of the money put in."},
		{"t": "say", "who": "bear", "mood": "calm", "text": "It works in reverse too. Lose 50% and you need to gain 100% just to get back. Avoiding disasters matters more than finding miracles."},
		{"t": "slide", "q": "You lose 20% of your money. What gain do you need to get back to where you were?", "min": 10, "max": 50, "step": 5, "a": 25, "tol": 0.1, "pre": "", "post": "%", "why": "$100 falls to $80. From $80 you need $20, which is 25% of $80."},
	]},
	"eggs": {"name": "Eggs and baskets", "steps": [
		{"t": "say", "who": "bear", "mood": "worried", "text": "Every company can fail in a way nobody saw coming. So the question isn't whether you'll be wrong. It's what happens when you are."},
		{"t": "play", "demo": "spread", "text": "One of your companies goes bust. Drag to see how much it hurts."},
		{"t": "pick", "q": "Which set of four is best protected against one bad surprise?", "opts": ["Four coffee companies", "A bakery, a steel maker, a pharmacy and a software firm", "Four shares of your favourite company"], "a": 1, "why": "Four coffee companies all suffer when beans get expensive. Different trades have different bad days."},
		{"t": "say", "who": "bull", "mood": "calm", "text": "Or buy the lot! An index fund owns a slice of every company. You'll never pick the best one, and you'll never be ruined by the worst one."},
		{"t": "pick", "q": "What share of professional stock-pickers beat a simple index fund over 15 years or more?", "opts": ["Most of them", "About half", "A small minority"], "a": 2, "why": "Studies that track this year after year find that the large majority fall behind, mostly because of costs and mistakes. That is why the Town Fund is the score to beat."},
		{"t": "pick", "q": "You have $10,000. A friend is certain about one company. What is a sensible most to put in it?", "opts": ["$10,000, certain is certain", "$5,000", "About $1,000 to $2,000"], "a": 2, "why": "If it goes to zero you lose 10 to 20%, which you can recover from. Here the ticket warns you above 25%."},
	]},
	"income": {"name": "The income statement", "steps": [
		{"t": "say", "who": "bull", "mood": "calm", "text": "Three reports tell you nearly everything about a company. The first is a story: money comes in at the top, costs come off, and profit is what survives to the bottom."},
		{"t": "order", "q": "Put the story in order, top to bottom", "items": ["Sales", "Cost of goods", "Running costs", "Interest", "Tax", "Net profit"], "why": "Sales first, then the cost of making things, running the place, paying lenders, paying tax. Owners get what is left."},
		{"t": "slide", "q": "Crumb & Co sold $100m of bread. Flour and baking cost $58m. Shops and wages cost $27m. What is operating profit, in millions?", "min": 5, "max": 45, "step": 1, "a": 15, "tol": 0.1, "pre": "$", "post": "m", "why": "100 − 58 − 27 = 15. The business keeps 15 cents of every dollar before lenders and tax. That 15% is the operating margin."},
		{"t": "tap", "q": "Sales went up, yet net profit fell. Tap the line to blame.", "cols": ["Last year", "This year"], "rows": [["Sales", "100", "112"], ["Cost of goods", "(55)", "(61)"], ["Running costs", "(25)", "(28)"], ["Interest", "(4)", "(15)"], ["Tax", "(4)", "(2)"], ["Net profit", "12", "6"]], "a": 3, "why": "Costs grew in step with sales. Interest almost quadrupled. This company has been borrowing heavily."},
		{"t": "pick", "q": "Two shops each make $10m profit. One needs $50m of sales to do it, the other $500m. Which would you rather own when costs rise a little?", "opts": ["The $50m one", "The $500m one", "No difference"], "a": 0, "why": "The first keeps 20 cents per dollar, the second only 2. If costs rise by 2% of sales, the second shop makes nothing."},
		{"t": "say", "who": "bear", "mood": "calm", "text": "One year tells you little. Read the line across several years and ask: which way is it heading, and why?"},
	]},
	"balance": {"name": "The balance sheet", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "The second report is a photograph, taken on the last day of the year. What the company has on one side. Who has a claim on it on the other."},
		{"t": "slide", "q": "A company has $80m of things. It owes $50m. What is left for the owners, in millions?", "min": 0, "max": 80, "step": 5, "a": 30, "tol": 0.1, "pre": "$", "post": "m", "why": "80 − 50 = 30. That is equity. Has = owes + owners' share, always. That is why it is called a balance sheet."},
		{"t": "match", "q": "Match the line to its meaning", "pairs": [["Receivables", "Customers haven't paid yet"], ["Inventory", "Goods waiting to be sold"], ["Payables", "Bills we haven't paid yet"], ["Equity", "The owners' share"]]},
		{"t": "pick", "q": "Which company is in more danger if sales drop for a year?", "table": {"cols": ["A", "B"], "rows": [["Operating profit", "$20m", "$20m"], ["Loans", "$30m", "$130m"], ["Cash", "$12m", "$3m"]]}, "opts": ["Company A", "Company B"], "a": 1, "why": "B owes six and a half years of profit and has almost no cash. A could clear its loans in a year and a half."},
		{"t": "slide", "q": "Loans of $90m, operating profit of $30m. How many years of profit would repay the debt?", "min": 1, "max": 8, "step": 1, "a": 3, "tol": 0.1, "pre": "", "post": " years", "why": "90 ÷ 30 = 3. Under two is comfortable, over four is fragile. Water companies can carry more, because everyone keeps paying their water bill."},
		{"t": "say", "who": "bear", "mood": "worried", "text": "Debt doesn't kill companies in good years. It waits. When you own shares, everyone else gets paid before you."},
	]},
	"cash": {"name": "Follow the cash", "steps": [
		{"t": "say", "who": "bear", "mood": "happy", "text": "My favourite report! Profit involves judgement. Cash is counted. If the two disagree for long, believe the cash."},
		{"t": "pick", "q": "Voltbug delivers 100 scooters in December. The customer will pay in March. What does December's report show?", "opts": ["Profit now, cash later", "Cash now, profit later", "Nothing until March"], "a": 0, "why": "A sale counts when it is delivered. The unpaid bill sits in receivables. Normal, unless March never comes."},
		{"t": "order", "q": "From profit to free cash. Put it in order", "items": ["Net profit", "Add back wear and tear", "Take off unpaid bills and extra stock", "Cash from operations", "Take off new machines", "Free cash flow"], "why": "Start with profit, undo the parts that weren't cash, then pay for equipment. What remains is free to use."},
		{"t": "slide", "q": "Cash from operations is $40m. The company spent $25m on new ovens. What is free cash flow, in millions?", "min": 0, "max": 65, "step": 5, "a": 15, "tol": 0.1, "pre": "$", "post": "m", "why": "40 − 25 = 15. It could pay a dividend, clear debt, or save it."},
		{"t": "tap", "q": "This company reports lovely profits. Tap the line that worries Bea.", "cols": ["2 yrs ago", "Last year", "This year"], "rows": [["Net profit", "10", "14", "19"], ["Wear and tear", "3", "3", "3"], ["More owed by customers", "(2)", "(11)", "(21)"], ["Cash from operations", "11", "6", "1"]], "a": 2, "why": "Profit nearly doubled, but customers owe more and more. By this year, $19m of profit brought in $1m of cash. Either they can't collect, or the sales weren't real."},
		{"t": "pick", "q": "A young company grows fast and has negative free cash flow. Is that always bad?", "opts": ["Yes, always", "No, if it is spending on things that will pay back"], "a": 1, "why": "Opening shops costs cash today and earns for years. Check that existing shops make money and that the cash won't run out."},
	]},
	"quality": {"name": "What makes a business good", "steps": [
		{"t": "say", "who": "bull", "mood": "calm", "text": "Some businesses turn a dollar into two without breaking a sweat. Others run flat out to stand still. Two numbers tell them apart."},
		{"t": "slide", "q": "Operating profit $18m on sales of $120m. What is the operating margin?", "min": 5, "max": 40, "step": 1, "a": 15, "tol": 0.1, "pre": "", "post": "%", "why": "18 ÷ 120 = 0.15, so 15%. It keeps 15 cents per dollar of sales."},
		{"t": "slide", "q": "Net profit $12m, owners' equity $60m. What is the return on equity?", "min": 5, "max": 40, "step": 5, "a": 20, "tol": 0.1, "pre": "", "post": "%", "why": "12 ÷ 60 = 20%. Every dollar the owners left inside earned 20 cents. Above 15%, year after year, is strong."},
		{"t": "pick", "q": "Which company's 20% return on equity would you trust more?", "table": {"cols": ["A", "B"], "rows": [["Return on equity", "20%", "20%"], ["Debt, years of profit", "0.5", "5.5"]]}, "opts": ["A, with little debt", "B, with lots of debt"], "a": 0, "why": "Borrowing shrinks the owners' share, which makes the ratio look better. A earns it. B rents it from the bank."},
		{"t": "say", "who": "bear", "mood": "calm", "text": "High profits attract copycats. Ask what keeps them out. A loved brand, a habit, a network, a cost nobody can match. That's called a moat."},
		{"t": "pick", "q": "Which has the widest moat?", "opts": ["A sandwich stall in a food court", "The only water pipes in town", "A shop selling phone cases"], "a": 1, "why": "Nobody will build a second set of pipes. Anyone can sell sandwiches or phone cases next door."},
		{"t": "pick", "q": "Coffee beans get 10% dearer. Grumpy Kettle raises prices and nobody leaves. What did you just learn?", "opts": ["It has pricing power", "It is overcharging and will fail", "Nothing useful"], "a": 0, "why": "Pricing power means costs can rise without eating the profit. It is one of the best signs of a moat."},
	]},
	"flags": {"name": "Red flags", "steps": [
		{"t": "say", "who": "bear", "mood": "worried", "text": "Trouble shows up in the accounts long before it shows up in the news. You only need to know where to look."},
		{"t": "tap", "q": "Tap the red flag.", "cols": ["2 yrs ago", "Last year", "This year"], "rows": [["Sales", "100", "104", "107"], ["Net profit", "10", "10", "11"], ["Stock on shelves", "15", "24", "38"], ["Loans", "20", "20", "19"]], "a": 2, "why": "Sales rose 7% while unsold stock more than doubled. Soon it will have to be sold at a discount."},
		{"t": "tap", "q": "And here?", "cols": ["2 yrs ago", "Last year", "This year"], "rows": [["Sales", "80", "110", "150"], ["Net profit", "(12)", "(16)", "(21)"], ["Shares, millions", "50", "64", "85"], ["Loans", "5", "5", "6"]], "a": 2, "why": "It funds its losses by printing shares. Your slice went from 1 in 50 to 1 in 85. Growth on top, dilution underneath."},
		{"t": "tap", "q": "One more.", "cols": ["2 yrs ago", "Last year", "This year"], "rows": [["Operating profit", "30", "29", "28"], ["Free cash flow", "18", "12", "9"], ["Dividends paid", "15", "18", "21"], ["Loans", "60", "75", "98"]], "a": 2, "why": "Paying out $21m with only $9m of free cash. The gap is being borrowed. That dividend is living on credit."},
		{"t": "pick", "q": "One red flag. What does it prove?", "opts": ["Fraud", "Nothing yet, but you should find out why"], "a": 1, "why": "A flag is a question, not a verdict. Stock might be piling up before a big launch. If you can't find a good answer, walk away. There are always other companies."},
		{"t": "say", "who": "bull", "mood": "happy", "text": "Now try Red Flag Hunt in Practice. And when you're back in town, look for a company whose profits never turn into cash. There is usually one."},
	]},
	"pe": {"name": "The P/E ratio", "steps": [
		{"t": "say", "who": "bull", "mood": "calm", "text": "A lemonade stand earns $10 a year. Would you pay $50 for it? $100? $1,000? That question is the P/E ratio."},
		{"t": "slide", "q": "A share costs $36 and the company earns $3 per share. What is the P/E?", "min": 4, "max": 30, "step": 1, "a": 12, "tol": 0.1, "pre": "", "post": "", "why": "36 ÷ 3 = 12. You pay $12 for each $1 of yearly profit. If nothing changed, profits would add up to the price in 12 years."},
		{"t": "pick", "q": "Two bakeries, same size, same growth, same debt. One has a P/E of 9, the other 18. Which is the better buy?", "opts": ["P/E of 9", "P/E of 18"], "a": 0, "why": "If they really are the same, you want the cheaper one. But companies are rarely the same, so always ask why."},
		{"t": "pick", "q": "Cloudcuckoo grows 25% a year with a P/E of 35. Reel Time shrinks 6% a year with a P/E of 7. Which is cheaper?", "opts": ["Reel Time, 7 is less than 35", "Depends how long the growth and the shrinking last"], "a": 1, "why": "Five years of 25% growth triples profit, so you'd be paying about 11 times those future earnings. Reel Time's 7 creeps up every year as its profit melts."},
		{"t": "pick", "q": "A company made a loss. What is its P/E?", "opts": ["Negative, so very cheap", "It has none"], "a": 1, "why": "There is no profit to divide by. Look at sales, margins and how long the cash will last instead."},
		{"t": "match", "q": "What might the market be thinking?", "pairs": [["P/E of 6", "Profits are about to fall"], ["P/E of 15", "Steady, unexciting business"], ["P/E of 50", "Huge growth is coming"], ["No P/E", "It may make money one day"]]},
	]},
	"traps": {"name": "Traps and treasures", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "'It's fallen 60%, it must be cheap.' Famous last words. A thing that fell 90% first fell 80%, and then halved."},
		{"t": "pick", "q": "Which is more likely to be a value trap?", "table": {"cols": ["A", "B"], "rows": [["P/E", "8", "10"], ["Sales growth", "\u22127%", "+5%"], ["Margin, 3 years ago", "15%", "11%"], ["Margin now", "9%", "13%"]]}, "opts": ["Company A", "Company B"], "a": 0, "why": "A is cheaper on last year's profit, but that profit is disappearing. B costs a little more and is getting better."},
		{"t": "pick", "q": "Steel is booming. Girder Brothers has record profits and a P/E of 6. What should you suspect?", "opts": ["A bargain of a lifetime", "The top of the cycle"], "a": 1, "why": "Cyclical companies look cheapest when profits are at their peak, just before they fall. They often look worst right before they recover."},
		{"t": "pick", "q": "Everyone at the bus stop is talking about a scooter company that loses money. Its price tripled this year. What is priced in?", "opts": ["A lot of good news that hasn't happened yet", "Nothing, it can triple again"], "a": 0, "why": "When a price already assumes perfection, merely good results can send it down. A few such companies do deliver. Most don't."},
		{"t": "say", "who": "bull", "mood": "happy", "text": "Treasures are usually dull! A sock maker nobody writes about, growing 7%, no debt, real cash, P/E of 11. Boring is beautiful."},
		{"t": "pick", "q": "Best first question when something looks very cheap?", "opts": ["How much can I buy?", "What does everyone else know that I don't?", "Will it bounce by Friday?"], "a": 1, "why": "Sometimes the answer is nothing, and you have found a treasure. But look for the reason before you assume there isn't one."},
	]},
	"tomorrow": {"name": "Tomorrow's money", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "Would you rather have $100 today or $100 in five years? Today, obviously. You could put it to work. So future money is worth less now."},
		{"t": "slide", "q": "You want to earn 10% a year. What would you pay today for $110 one year from now?", "min": 80, "max": 120, "step": 5, "a": 100, "tol": 0.1, "pre": "$", "post": "", "why": "$100 growing 10% becomes $110. So $110 next year is worth $100 today. This is called discounting."},
		{"t": "say", "who": "bull", "mood": "calm", "text": "Here's the big idea. A company is worth all the cash it will ever give its owners, with each future dollar shrunk back to today."},
		{"t": "play", "demo": "discount", "text": "A machine pays $100 a year for ten years. Drag the return you demand and see what the machine is worth."},
		{"t": "pick", "q": "Interest rates go up, so savings pay more. What happens to the value of far-off profits?", "opts": ["They are worth less today", "They are worth more today", "No change"], "a": 0, "why": "If safe savings pay more, you demand more for waiting. Companies whose profits are far in the future are hit hardest."},
		{"t": "pick", "q": "Your five-year forecast says a share is worth $41.37. How should you treat that number?", "opts": ["As exact", "As a rough guess to compare with the price", "As useless"], "a": 1, "why": "Small changes in growth move the answer a lot. It is better to be roughly right than precisely wrong. Try the sliders in any company's Worth tab."},
	]},
	"safety": {"name": "Room for being wrong", "steps": [
		{"t": "say", "who": "bear", "mood": "happy", "text": "If a bridge must hold 10 tonnes, engineers build it for 30. Not because they can't count, but because they know they can be wrong."},
		{"t": "slide", "q": "You think a share is worth $50 and want a 30% margin of safety. What is the most you should pay?", "min": 20, "max": 50, "step": 5, "a": 35, "tol": 0.1, "pre": "$", "post": "", "why": "30% of 50 is 15, and 50 − 15 = 35. If your estimate is a bit too rosy, you can still come out fine."},
		{"t": "pick", "q": "For which company would you want the biggest margin of safety?", "opts": ["A water utility with 90 years of steady profit", "A two-year-old scooter maker"], "a": 1, "why": "The less predictable the future, the wider the margin. Sometimes so wide that you simply pass."},
		{"t": "say", "who": "bull", "mood": "calm", "text": "Dividends are a different kind of comfort. You get paid while you wait, whatever mood the market is in."},
		{"t": "slide", "q": "A $40 share pays $1.60 a year in dividends. What is the dividend yield?", "min": 1, "max": 10, "step": 1, "a": 4, "tol": 0.1, "pre": "", "post": "%", "why": "1.60 ÷ 40 = 0.04, or 4% a year, if the dividend holds."},
		{"t": "pick", "q": "A share yields 12%. Everything else on the street yields 3%. What is likely going on?", "opts": ["Free money", "The market expects the dividend to be cut"], "a": 1, "why": "The yield is high because the price has fallen. Check whether free cash flow covers the dividend before you believe it."},
		{"t": "pick", "q": "You find nothing cheap enough to buy. What now?", "opts": ["Buy the least bad one", "Wait, in cash or in the fund"], "a": 1, "why": "There is no penalty for waiting for a price you like. Nobody makes you play every hand."},
	]},
	"candles": {"name": "Candles and trends", "steps": [
		{"t": "say", "who": "bull", "mood": "calm", "text": "Investors own businesses for years. Traders ride prices for days or weeks. Different game, different rules. Traders read charts."},
		{"t": "play", "demo": "candle", "text": "Each candle is one day. Drag the closing price and watch it change."},
		{"t": "pick", "q": "What does a solid candle in the loss colour tell you?", "opts": ["The price closed lower than it opened", "The company made a loss", "It will fall tomorrow"], "a": 0, "why": "Candles describe what happened to the price that day. They know nothing about profits, or about tomorrow."},
		{"t": "pick", "q": "Which way is this trending?", "chart": "up", "opts": ["Up", "Down", "Sideways"], "a": 0, "why": "Higher highs and higher lows, with the price above a rising average. That is an uptrend."},
		{"t": "pick", "q": "And this one?", "chart": "range", "opts": ["Up", "Down", "Sideways"], "a": 2, "why": "It bounces between a floor (support) and a ceiling (resistance). Trend-followers wait for it to break out."},
		{"t": "pick", "q": "What is a moving average for?", "opts": ["Predicting the exact price", "Smoothing out noise to show direction"], "a": 1, "why": "It is an average of past closes, so it is always a bit late. It tells you where things have been heading."},
		{"t": "say", "who": "bear", "mood": "calm", "text": "Patterns fail all the time. A trader's edge isn't being right. It's losing little when wrong. That's next."},
	]},
	"stops": {"name": "Stops and sizes", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "Before every trade, answer this: at what price will I admit I'm wrong? Write it down while you're calm. That's your stop-loss."},
		{"t": "slide", "q": "You buy at $50 with a stop at $45. You hold 40 shares. How much do you lose if the stop is hit?", "min": 50, "max": 500, "step": 50, "a": 200, "tol": 0.1, "pre": "$", "post": "", "why": "$5 per share × 40 shares = $200."},
		{"t": "say", "who": "bull", "mood": "calm", "text": "Now the clever bit. Decide the loss first, then work out the size. Many traders risk about 1% of their money on each trade."},
		{"t": "play", "demo": "size", "text": "You have $10,000. Set your risk and your stop, and see how many shares you can buy."},
		{"t": "slide", "q": "$10,000 account, risking 1%. Buy at $20, stop at $18. How many shares?", "min": 10, "max": 100, "step": 10, "a": 50, "tol": 0.1, "pre": "", "post": " shares", "why": "1% of $10,000 is $100. Each share risks $2. So 100 ÷ 2 = 50 shares."},
		{"t": "pick", "q": "The price nears your stop. You feel it will bounce, so you want to move the stop lower.", "opts": ["Move it, trust the feeling", "Leave it alone"], "a": 1, "why": "Small losses become large ones exactly this way. You set the stop when you could think clearly."},
		{"t": "pick", "q": "Bad news overnight. You had a stop at $45, but the market opens at $38. Where are you sold?", "opts": ["$45", "Around $38"], "a": 1, "why": "Stops trigger at the next available price. A gap jumps right over them, which is another reason to keep positions small."},
	]},
	"odds": {"name": "Winning less than half", "steps": [
		{"t": "say", "who": "bull", "mood": "happy", "text": "Would you believe that many good traders lose on more than half their trades? The trick is in the size of the wins."},
		{"t": "slide", "q": "Out of 10 trades you win 4 and lose 6. Wins make $300, losses cost $100. What is your total?", "min": -600, "max": 1200, "step": 100, "a": 600, "tol": 0.1, "pre": "$", "post": "", "why": "4 × 300 = 1,200. 6 × 100 = 600. You end up $600 ahead while being wrong most of the time."},
		{"t": "pick", "q": "Another trader wins 8 out of 10. Wins make $50, losses cost $250. How are they doing?", "opts": ["Great, 80% wins", "Losing money"], "a": 1, "why": "8 × 50 = 400, but 2 × 250 = 500. They lose $100 while feeling brilliant."},
		{"t": "match", "q": "Match the terms", "pairs": [["Win rate", "How often you are right"], ["Risk/reward", "Possible gain against possible loss"], ["Expectancy", "Average result per trade"], ["Drawdown", "Fall from your best point"]]},
		{"t": "pick", "q": "You risk $1 to make $3. How often must you win just to break even?", "opts": ["25% of the time", "50% of the time", "75% of the time"], "a": 0, "why": "One win of $3 pays for three losses of $1. So one in four is enough, before costs."},
		{"t": "say", "who": "bear", "mood": "worried", "text": "Before costs! Every trade pays a fee. Trade 200 times a year at half a percent each and you've handed over everything you started with."},
		{"t": "pick", "q": "What do studies of ordinary people who trade every day tend to find?", "opts": ["Most make steady money", "Most lose money after costs"], "a": 1, "why": "Study after study finds that most day traders lose, and only a tiny share profit year after year. Learn it here, where the money is pretend."},
	]},
	"mind": {"name": "Your own worst enemy", "steps": [
		{"t": "say", "who": "bear", "mood": "calm", "text": "The hardest company to analyse is you. Our brains were built for running from lions, not for pricing sock makers."},
		{"t": "match", "q": "Match the trap to the thought", "pairs": [["Fear of missing out", "Everyone's making money but me"], ["Anchoring", "I'll sell when it's back to what I paid"], ["Confirmation bias", "I only read the good news"], ["Loss aversion", "It isn't a loss until I sell"]]},
		{"t": "pick", "q": "You paid $30. It is now $18 and sales are collapsing. What does the $30 matter?", "opts": ["A lot, I must get it back", "Not at all"], "a": 1, "why": "The company doesn't know what you paid. Only one question counts: with $18 in hand, would you buy this today?"},
		{"t": "pick", "q": "Your stock doubled in a month, and you bought it on a hunch. What do you conclude?", "opts": ["I have a gift", "I got lucky, and should be careful"], "a": 1, "why": "Good result, bad decision. Do it often enough and the luck runs out. That is why Tickerton grades your reasons as well as your returns."},
		{"t": "pick", "q": "What helps most?", "opts": ["Checking prices every hour", "Writing down why you bought", "Trading more often"], "a": 1, "why": "A written reason can be checked later. It stops you from rewriting history and shows you what you are really good at."},
		{"t": "say", "who": "bull", "mood": "happy", "text": "That's the course! Go and make some well-reasoned mistakes. They're free here."},
	]},
}
