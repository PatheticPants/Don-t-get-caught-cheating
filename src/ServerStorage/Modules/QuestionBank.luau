--!strict
-- Server only: clients never see this module, only the question text and shuffled choices of their own test.
-- Each entry: { question, correct answer, wrong, wrong, wrong, difficulty 1..3 }
local QuestionBank = {}

type Entry = { any }

local BANK: { [string]: { Entry } } = {
	Science = {
		{ "What gas do plants take in from the air to make food?", "Carbon dioxide", "Oxygen", "Nitrogen", "Helium", 1 },
		{ "How many legs does a spider have?", "8", "6", "10", "12", 1 },
		{ "Which planet is known as the Red Planet?", "Mars", "Venus", "Jupiter", "Mercury", 1 },
		{ "What is the chemical symbol for water?", "H2O", "CO2", "O2", "NaCl", 1 },
		{ "What force pulls objects towards the Earth?", "Gravity", "Friction", "Magnetism", "Inertia", 1 },
		{ "Which organ pumps blood around the body?", "Heart", "Lungs", "Liver", "Kidney", 1 },
		{ "What is the hardest natural substance?", "Diamond", "Gold", "Iron", "Quartz", 2 },
		{ "What is the largest planet in our solar system?", "Jupiter", "Saturn", "Neptune", "Earth", 2 },
		{ "What is the chemical symbol for gold?", "Au", "Ag", "Go", "Gd", 2 },
		{ "What part of the cell contains its DNA?", "Nucleus", "Membrane", "Ribosome", "Cytoplasm", 2 },
		{ "How many bones are in the adult human body?", "206", "186", "226", "306", 2 },
		{ "At sea level, water boils at how many degrees Celsius?", "100", "90", "120", "212", 2 },
		{ "Which gas makes up most of Earth's atmosphere?", "Nitrogen", "Oxygen", "Carbon dioxide", "Argon", 2 },
		{ "What is the smallest unit of an element?", "Atom", "Molecule", "Cell", "Grain", 2 },
		{ "What is the chemical symbol for sodium?", "Na", "So", "Sd", "N", 3 },
		{ "What is the powerhouse of the cell?", "Mitochondria", "Nucleus", "Golgi body", "Vacuole", 3 },
		{ "What is the most abundant element in the universe?", "Hydrogen", "Helium", "Oxygen", "Carbon", 3 },
		{ "What is the atomic number of carbon?", "6", "8", "12", "14", 3 },
		{ "Which planet has the shortest day?", "Jupiter", "Mercury", "Earth", "Mars", 3 },
		{ "What unit is electrical resistance measured in?", "Ohms", "Volts", "Amps", "Watts", 3 },
		{ "Which blood cells fight infection?", "White blood cells", "Red blood cells", "Platelets", "Nerve cells", 3 },
		{ "What is the speed of light, roughly, in km per second?", "300,000", "30,000", "3,000,000", "150,000", 3 },
	},
	History = {
		{ "Who was the first President of the United States?", "George Washington", "Abraham Lincoln", "Thomas Jefferson", "John Adams", 1 },
		{ "Which ancient people built the pyramids at Giza?", "Egyptians", "Romans", "Greeks", "Vikings", 1 },
		{ "In what year did humans first land on the Moon?", "1969", "1959", "1975", "1981", 1 },
		{ "What ship sank on its first voyage in 1912?", "Titanic", "Mayflower", "Lusitania", "Endeavour", 1 },
		{ "Who painted the Mona Lisa?", "Leonardo da Vinci", "Michelangelo", "Pablo Picasso", "Vincent van Gogh", 1 },
		{ "Which wall divided a German city until 1989?", "Berlin Wall", "Hadrian's Wall", "Great Wall", "Western Wall", 1 },
		{ "In what year did World War II end?", "1945", "1918", "1939", "1950", 2 },
		{ "Who was the first person to walk on the Moon?", "Neil Armstrong", "Buzz Aldrin", "Yuri Gagarin", "John Glenn", 2 },
		{ "Which empire was ruled by Julius Caesar?", "Roman", "Ottoman", "Persian", "Mongol", 2 },
		{ "What was the name of the ship the Pilgrims sailed in 1620?", "Mayflower", "Santa Maria", "Beagle", "Victory", 2 },
		{ "Who invented the telephone in 1876?", "Alexander Graham Bell", "Thomas Edison", "Nikola Tesla", "Guglielmo Marconi", 2 },
		{ "In what year did World War I begin?", "1914", "1905", "1918", "1923", 2 },
		{ "Which queen ruled Britain for most of the 1800s?", "Victoria", "Elizabeth I", "Anne", "Mary II", 2 },
		{ "Who was the first woman to fly solo across the Atlantic?", "Amelia Earhart", "Bessie Coleman", "Sally Ride", "Harriet Quimby", 2 },
		{ "In what year did the Berlin Wall fall?", "1989", "1979", "1991", "1985", 3 },
		{ "Which city was buried by Mount Vesuvius in 79 AD?", "Pompeii", "Athens", "Carthage", "Troy", 3 },
		{ "The Magna Carta was sealed in which year?", "1215", "1066", "1415", "1620", 3 },
		{ "Who was the first Emperor of Rome?", "Augustus", "Nero", "Julius Caesar", "Constantine", 3 },
		{ "In what year did Columbus first reach the Americas?", "1492", "1392", "1520", "1607", 3 },
		{ "Which war was fought between the north and south of the USA?", "Civil War", "Revolutionary War", "War of 1812", "Korean War", 3 },
		{ "The printing press was invented by whom, around 1440?", "Johannes Gutenberg", "Isaac Newton", "Galileo Galilei", "Martin Luther", 3 },
		{ "Which civilisation built Machu Picchu?", "Inca", "Aztec", "Maya", "Olmec", 3 },
	},
	Geography = {
		{ "What is the largest ocean on Earth?", "Pacific", "Atlantic", "Indian", "Arctic", 1 },
		{ "Which continent is the Sahara Desert in?", "Africa", "Asia", "Australia", "South America", 1 },
		{ "What is the capital of France?", "Paris", "Lyon", "Rome", "Madrid", 1 },
		{ "How many continents are there?", "7", "5", "6", "8", 1 },
		{ "Which country is shaped like a boot?", "Italy", "Spain", "Greece", "Portugal", 1 },
		{ "What is the tallest mountain above sea level?", "Mount Everest", "K2", "Kilimanjaro", "Denali", 1 },
		{ "What is the capital of Japan?", "Tokyo", "Kyoto", "Osaka", "Seoul", 2 },
		{ "Which is the smallest continent?", "Australia", "Europe", "Antarctica", "South America", 2 },
		{ "Which river flows through Egypt?", "Nile", "Amazon", "Danube", "Ganges", 2 },
		{ "What is the capital of Canada?", "Ottawa", "Toronto", "Vancouver", "Montreal", 2 },
		{ "Which country has the largest population in South America?", "Brazil", "Argentina", "Colombia", "Peru", 2 },
		{ "Which desert covers much of northern Africa?", "Sahara", "Gobi", "Kalahari", "Mojave", 2 },
		{ "What is the largest country by area?", "Russia", "Canada", "China", "USA", 2 },
		{ "On which continent is the country of Kenya?", "Africa", "Asia", "South America", "Europe", 2 },
		{ "What is the capital of Australia?", "Canberra", "Sydney", "Melbourne", "Perth", 3 },
		{ "Which is the smallest country in the world?", "Vatican City", "Monaco", "Malta", "San Marino", 3 },
		{ "What is the longest river in South America?", "Amazon", "Orinoco", "Parana", "Madeira", 3 },
		{ "What is the capital of Turkey?", "Ankara", "Istanbul", "Izmir", "Athens", 3 },
		{ "Which US state is the largest by area?", "Alaska", "Texas", "California", "Montana", 3 },
		{ "Mount Kilimanjaro is in which country?", "Tanzania", "Kenya", "Uganda", "Ethiopia", 3 },
		{ "What is the capital of New Zealand?", "Wellington", "Auckland", "Christchurch", "Hamilton", 3 },
		{ "Which strait separates Europe and Africa?", "Gibraltar", "Bering", "Hormuz", "Dover", 3 },
	},
	Maths = {
		{ "What is 7 x 8?", "56", "54", "64", "48", 1 },
		{ "What is half of 90?", "45", "40", "50", "35", 1 },
		{ "How many sides does a hexagon have?", "6", "5", "7", "8", 1 },
		{ "What is 100 - 37?", "63", "73", "67", "53", 1 },
		{ "How many degrees are in a right angle?", "90", "45", "180", "360", 1 },
		{ "What is 12 x 12?", "144", "124", "132", "154", 1 },
		{ "What is the square root of 81?", "9", "8", "7", "11", 2 },
		{ "What is 15% of 200?", "30", "15", "20", "35", 2 },
		{ "How many degrees do the angles of a triangle add up to?", "180", "90", "270", "360", 2 },
		{ "What is 3 to the power of 4?", "81", "64", "27", "12", 2 },
		{ "What is the next prime number after 7?", "11", "9", "10", "13", 2 },
		{ "What is 0.25 written as a fraction?", "1/4", "1/2", "2/5", "1/25", 2 },
		{ "Solve for x: 2x + 6 = 20", "7", "13", "8", "6", 2 },
		{ "What is the perimeter of a square with side 9?", "36", "18", "81", "27", 2 },
		{ "What is 17 x 6?", "102", "96", "112", "92", 3 },
		{ "What is the value of pi to two decimal places?", "3.14", "3.41", "3.12", "3.16", 3 },
		{ "What is 2 to the power of 10?", "1024", "512", "1000", "2048", 3 },
		{ "What is the area of a circle with radius 2? (use pi = 3.14)", "12.56", "6.28", "9.42", "25.12", 3 },
		{ "How many faces does a cube have?", "6", "8", "12", "4", 3 },
		{ "What is 144 divided by 16?", "9", "8", "12", "7", 3 },
		{ "If a train goes 60 km in 45 minutes, what is its speed in km/h?", "80", "75", "90", "45", 3 },
		{ "What is the sum of the first ten whole numbers, 1 to 10?", "55", "45", "50", "60", 3 },
	},
	Language = {
		{ "Which word is a noun?", "Castle", "Quickly", "Sang", "Bright", 1 },
		{ "What is the opposite of 'ancient'?", "Modern", "Old", "Huge", "Quiet", 1 },
		{ "Which word is spelled correctly?", "Because", "Becuase", "Becaus", "Beacause", 1 },
		{ "What is the plural of 'mouse'?", "Mice", "Mouses", "Meese", "Mousen", 1 },
		{ "Which punctuation mark ends a question?", "Question mark", "Comma", "Colon", "Full stop", 1 },
		{ "What do you call a word that describes a noun?", "Adjective", "Verb", "Adverb", "Pronoun", 1 },
		{ "Which word is a synonym for 'happy'?", "Joyful", "Gloomy", "Weary", "Timid", 2 },
		{ "Which word is spelled correctly?", "Necessary", "Neccessary", "Necesary", "Nessecary", 2 },
		{ "What is the past tense of 'run'?", "Ran", "Runned", "Running", "Runs", 2 },
		{ "'The wind whispered' is an example of what?", "Personification", "Simile", "Alliteration", "Rhyme", 2 },
		{ "Who wrote 'Romeo and Juliet'?", "William Shakespeare", "Charles Dickens", "Jane Austen", "Mark Twain", 2 },
		{ "Which word is an adverb?", "Slowly", "Slowish", "Slowness", "Slowed", 2 },
		{ "What is a group of lions called?", "Pride", "Pack", "Herd", "Flock", 2 },
		{ "'As brave as a lion' is an example of what?", "Simile", "Metaphor", "Hyperbole", "Idiom", 2 },
		{ "Which word is spelled correctly?", "Rhythm", "Rythm", "Rhythem", "Rithym", 3 },
		{ "What is a word that sounds like what it describes, like 'buzz'?", "Onomatopoeia", "Oxymoron", "Palindrome", "Anagram", 3 },
		{ "Which word is a palindrome?", "Level", "Lemon", "Listen", "Letter", 3 },
		{ "What is the plural of 'cactus'?", "Cacti", "Cactis", "Cactae", "Cactus's", 3 },
		{ "Who wrote 'Pride and Prejudice'?", "Jane Austen", "Emily Bronte", "Mary Shelley", "George Eliot", 3 },
		{ "Which word is spelled correctly?", "Embarrass", "Embarass", "Embaras", "Emberrass", 3 },
		{ "'Peter Piper picked a peck' is an example of what?", "Alliteration", "Simile", "Irony", "Metaphor", 3 },
		{ "What is the term for two opposite words together, like 'deafening silence'?", "Oxymoron", "Synonym", "Homophone", "Acronym", 3 },
	},
}

export type Question = { text: string, choices: { string }, answer: number, subject: string }

local SUBJECTS = { "Science", "History", "Geography", "Maths", "Language" }
QuestionBank.Subjects = SUBJECTS

local function makeQuestion(e: Entry, subject: string, rng: Random): Question
	local order = { 1, 2, 3, 4 }
	for i = 4, 2, -1 do
		local j = rng:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local choices, answer = {}, 1
	for slot, src in order do
		choices[slot] = tostring(e[1 + src])
		if src == 1 then answer = slot end
	end
	return { text = e[1], choices = choices, answer = answer, subject = subject }
end

-- Draws a test: a few easy ones, then mostly questions most people will not know.
function QuestionBank.draw(subject: string, count: number, rng: Random): { Question }
	local pool: { { e: Entry, s: string } } = {}
	local function add(s: string)
		for _, e in BANK[s] do table.insert(pool, { e = e, s = s }) end
	end
	if BANK[subject] then add(subject) else
		for _, s in SUBJECTS do add(s) end
	end
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	-- target mix by difficulty: 2 easy, 3 medium, rest hard
	local want = { [1] = 2, [2] = 3, [3] = math.max(0, count - 5) }
	local picked: { Question } = {}
	local used = {}
	for diff = 1, 3 do
		for idx, item in pool do
			if want[diff] <= 0 then break end
			if not used[idx] and item.e[6] == diff then
				used[idx] = true; want[diff] -= 1
				table.insert(picked, makeQuestion(item.e, item.s, rng))
			end
		end
	end
	for idx, item in pool do
		if #picked >= count then break end
		if not used[idx] then
			used[idx] = true
			table.insert(picked, makeQuestion(item.e, item.s, rng))
		end
	end
	-- shuffle so difficulty is not in order
	for i = #picked, 2, -1 do
		local j = rng:NextInteger(1, i)
		picked[i], picked[j] = picked[j], picked[i]
	end
	return picked
end

return QuestionBank
