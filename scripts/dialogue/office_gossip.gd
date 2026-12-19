extends RefCounted

# Each dispute has a recipient, a question and two [choice, reply, recipient reaction] branches.
# The recipient hears the player's suggestion only once it has actually been chosen.
const EDU := &"receptionist"
const HOME := &"records_clerk"
const ID := &"verification_officer"
const MAIN := &"senior_officer"
const DISPUTES := {
	&"leela": [
		[&"nikhil", "Nikhil sold my daughter a ‘100% common’ suggestion for fifty taka. First line: ‘Sit next to the first girl.’ Or ma-ke ekta phone kori?",
			["Call his ma. Speaker on.", "First ring-e dhorechhe. I said ‘Boudi, it’s Leela.’ She just went, ‘Ebar ki korechhe?’", "You told Leela-kakima to call Ma? I have to refund forty kids. I sold twelve copies. The rest did Xerox!"],
			["Make him give her tuition.", "Saturday, six sharp. First sum: fifty taka at two percent interest from the day he took it.", "Kakima’s put me on maths duty. Her daughter’s eight. She’s already asked why I carry the one twice."]],
		[EDU, "For the science exhibition I built a working model of Howrah Bridge. Didi gave my daughter seven. Seven! Even the buses get stuck.",
			["Put Didi’s bus in the jam.", "The S12, exactly where she can see it. I’ll put a tiny Didi inside looking at her watch.", "Leela’s made a little model of me stuck in traffic. I’ve given her eight. The handbag’s wrong."],
			["Let your daughter choose the project.", "She wants a worm farm. Kechho! I’ve just had the balcony painted.", "Leela’s daughter submitted a worm farm. Ten on ten. First time I’ve seen that child finish a sentence without her mother."]],
		[&"maya", "Maya found a spelling mistake in my petition to change the school picnic spot. Meanwhile the bus is booked, the luchi order is placed. Ekhon?",
			["Give Maya the red pen.", "She’s changed ‘humble request’ to ‘final warning’. Ebar hobe.", "Leela let me edit the picnic petition. They’re changing the venue. And the head of the picnic committee."],
			["Who made you picnic secretary?", "I made the group. Ami admin. What more election do you want?", "I asked Leela-di for the election results. She sent a screenshot of ‘You created this group’."]],
		[MAIN, "Main Approval wants to speak at sports day. Last year the nursery kids started the sit-and-draw during his speech. Half of them drew him.",
			["Put the mic at the finish line.", "Baah! Give him the baton, announce a chief guest race, let him earn it.", "Leela says I’m running the relay. I’ve written a few words for each handover."],
			["Let your daughter introduce him.", "She’s written ‘This is the uncle who made us miss tiffin.’ Amar meye. No fear.", "A small girl has asked me to finish before her boiled egg gets cold. I’ve requested a flask."]],
	],
	&"nikhil": [
		[&"leela", "Leela-kakima says I’m a bad influence. Her kid asked my salary. I said, ‘Bari te one figure, outside another.’ That’s financial literacy, boss.",
			["Give Kakima a report card.", "Remarks: ‘Mother present but disruptive.’ Below that, guardian’s signature. Let’s see who signs.", "Nikhil’s written ‘disruptive’ on my report card. Amar! I haven’t even called the other mothers yet."],
			["Offer a week of free coaching.", "Free demo batch. One week. Then I change my SIM.", "Nikhil offered a free week. Excellent. Thirty-two children, one picnic bus. He can start with the ones who feel sick."]],
		[ID, "My admit card photo has a moustache. School play, I was Siraj-ud-Daulah. Forgot to take it off. ID Didi’s looking at me like I actually lost Bengal.",
			["Draw it back on.", "Kajal achhe? Last time I used permanent marker. Had to be Siraj for Saraswati Pujo also.", "Nikhil’s moustache came off on my thumb. Evidence bag, please. The small one."],
			["Blame Mir Jafar.", "Obviously. Betrayed me, took the moustache, left me with a dialogue and no refund.", "He’s named Mir Jafar as a witness. I asked for a current address. He said ‘Check the history book, Didi.’"]],
		[&"biren", "Biren-da won’t give me cha on credit. I offered ten percent of my first salary. He said, ‘Ei jonme?’",
			["Offer twenty.", "Done. That takes me to a hundred and twelve percent. Need a second job before I get the first.", "Nikhil doubled my share. Shunyo into two, shunyo. At least one of us passed maths."],
			["Wash the glasses for him.", "Can I put ‘operations manager, beverage sector’ on my CV?", "One glass he washed. Before it dried he’d put ‘Started a new position’ on LinkedIn."]],
		[&"iqbal", "Iqbal-kaku used to take interviews. Should I practise with him? I’m solid till they ask ‘Tell us something about yourself.’",
			["Try a mock interview.", "He said ‘Bosho.’ I panicked and said ‘You too, Sir.’ He was already sitting.", "Nikhil told me to sit while I was sitting. I stood up out of politeness. He stood up also. We did this three times."],
			["Ask Kaku for a reference.", "He wrote, ‘I know this boy from the tea stall.’ That counts as networking, right?", "Nikhil wanted a character certificate. I certified that he drinks cha. Beyond that I won’t take the risk."]],
	],
	&"iqbal": [
		[&"biren", "Biren poured me a bhaar of cha. I could read yesterday’s Statesman through it. At my age, ma, I can’t read the Statesman without glasses.",
			["Ask for your money back.", "I’ll accept payment in cha pata. I’d like to meet the fellow who’s been doing all this work alone.", "Iqbal-da wants the tea leaves back. Three other people paid for that same spoonful. Whose permission do I take first?"],
			["Blind taste test. Cha versus tap water.", "Municipal jol won. Better colour. Little iron in the finish.", "He chose corporation-er jol over my cha. In front of my morning customers! Kal theke he can take his bhaar to the tap."]],
		[MAIN, "Main Approval sent a condolence bouquet to my wife. She said, ‘For thirty years you haven’t bought me rajanigandha. Ebar at least keep quiet.’",
			["Tell them you’re alive, Kaku.", "After our anniversary, ma. Flowers are very expensive this time of year.", "Iqbal-da’s alive? Ki anondo! Quickly, find out who signed for the vase."],
			["Send a postcard from the other side.", "Dear Sir, reached safely. Plenty of ex-colleagues. Most of them surprised to see me.", "A postcard from the late Mr Ali. ‘Weather pleasant, no mosquitoes.’ Postmark: Uttarpara."]],
		[HOME, "Ashok says our baranda belongs to the flat upstairs. Twenty years I’ve been watering their tulsi, tahole?",
			["Bill them for pigeon storage.", "By weight. I’ve been feeding those fellows muri since April.", "Iqbal-da’s listed fourteen payra as paying guests. Under ‘occupation’ he’s put ‘occupied the balcony’."],
			["Ask them to come and collect it.", "Besh. I’ll sit there with the Sunday paper till the crane arrives.", "Iqbal-da wants his balcony collected. I told him Wednesday. Wednesday’s my day off."]],
		[&"maya", "Maya wants one little signature. Last time the para club said ‘just sign here, Dada’, I was treasurer for nine years.",
			["Sign with your left hand.", "Excellent precaution. Mushkil hochhe, I’m left-handed.", "Iqbal-kaku signed in immaculate Bangla and whispered ‘Ora bujhbe na.’ Who are ‘ora’?"],
			["Check the fine print.", "Ah, Pujo committee. Very good, Maya. Aar ektu holei!", "Who gave Iqbal-kaku his reading glasses? We were one signature away from a treasurer."]],
	],
	&"biren": [
		[&"iqbal", "Every morning Iqbal-da says ‘Ektu taste kori’, dips his own Marie in my cha and leaves. Today he brought a second biscuit. Ekta limit achhe toh!",
			["Charge per dip.", "One taka down, two taka up. Biscuit bhangle, recovery charge extra.", "Biren wants two taka to fish out my Marie. I’ve left it there. Dekhi how he serves the next cup."],
			["Give him the leaves dry.", "One pinch in the palm. Jol uni bari theke anben. Self-service.", "Biren handed me dry tea leaves. I put them in my kurta pocket. First time I’ve got his cha home without spilling it."]],
		[HOME, "Ashok-babu wants a holding number for my cart. Roof achhe, bell achhe, one man crying about rent achhe. What else makes a house?",
			["Paint a door on the side.", "With a nameplate. ‘Biren Bhavan’. Ring twice for cha, once for bad news.", "Biren painted a door on his cart. I knocked. From behind the kettle I heard ‘Ke?’. I knocked again."],
			["List it as a one-room flat.", "South-facing. Five minutes from Metro. Which Metro depends where I park.", "A south-facing flat at that rent? Didi, give me Biren’s number. For official purposes."]],
		[&"leela", "Leela-di wants a discount for the guardians’ meeting. Last time they ordered two lemon teas, moved both benches together and sat till Lakshmi Pujo.",
			["Put an auto meter on the bench.", "Waiting charge from minute one. Let them discuss white socks versus navy blue all year.", "Biren’s put a meter on the bench. I’ve told everyone to bring their own moras."],
			["Ask for a stall at sports day.", "Pakka. I’ll sponsor the sack race. Those are my potato sacks anyway.", "Biren wants the sacks back by four. Fine. He can empty the children out himself."]],
		[ID, "Just as ID Didi took my photo, somebody said ‘Dada, khatay likhe rakhun’. I look like I’ve seen my own ghost.",
			["Ask for another photo.", "Stand behind the camera and play the UPI payment sound. Dekhben, full smile.", "Biren smiled the second he heard ‘ten rupees received’. We repeated it for verification. He’s asking where the twenty went."],
			["Put it beside the cash box.", "Underneath I’ll write ‘Aaj nogod’. Tomorrow I’ll write ‘Aaj nogod’ again.", "Biren wants six enlargements of his photo to discourage credit. I’ve seen it. One will do."]],
	],
	&"maya": [
		[HOME, "Ashok-babu at Housing says one missing letter makes no difference. His nameplate’s stuck on with double-sided tape. Bujhte parchho?",
			["Take the A off Ashok.", "Done. Shok means grief. For the first time since I came here, his name matches his face.", "SHOK? She’s put a little garland round my nameplate! People are coming in and asking when it happened!"],
			["Make him say ‘Maya’ properly.", "He said ‘Maya’ once. Then ‘Maya-di’. Third time ‘Ma, please’. We’re making progress.", "Maya-di’s making me say the last A out loud in front of the entire line. Someone’s keeping taal."]],
		[&"nikhil", "Nikhil’s CV says ‘Fluent in Bengali, Hindi and Excel’. I asked him to say something in Excel. He said ‘Sum’ and walked off.",
			["Correct it for him.", "I’ve moved Excel to ‘Languages spoken at home’. Let his ma sort it out.", "Maya-di says we speak Excel at home. Fair. Ma starts every morning with ‘Tor total koto?’"],
			["Test his fluency.", "I asked him to introduce himself. He wrote ‘#NAME?’ I hate that I laughed.", "Maya-di laughed at my Excel joke. Ek minute, I have to tell the boys. They said it couldn’t be done."]],
		[EDU, "Education Didi circled my name in red. Amar naam. On my own certificate. There’s a vein near my eye doing dhak practice.",
			["Circle her signature.", "Twice. And a little ‘see me’ beside it. Oh, that felt wonderful.", "Maya wrote ‘see me’ on my work. I haven’t felt this sick since my own mother taught geometry."],
			["Ask what the circle means.", "Apparently it means ‘beautiful handwriting’. I may need to intercept a rather forceful email.", "I gave Maya a ring of excellence. Her reply has a subject line that continues into the body."]],
		[MAIN, "Boro-babu signs every memo ‘Yours faithfully, Acting’. Acting what? Busy? Sorry? His age?",
			["Invite him to the para natok.", "Lead role. A man who takes one decision before the interval. Very demanding part.", "Maya has offered me the role of a decisive leader. I’ve asked for a week to think it over."],
			["Add ‘suspiciously’.", "Yours faithfully, Acting Suspiciously. Finally a government document I can sign off on.", "Someone’s improved my signature block. I’ve forwarded it to Vigilance as a courtesy."]],
	],
	EDU: [
		[HOME, "Ashok borrowed my red pen on Saraswati Pujo. Today, just before Durga Pujo, he returns a blue one. How many marks should I deduct?",
			["One per wrong address in his register.", "Ta hole negative marking. Lovely. Fetch my calculator.", "Didi’s marked my whole street directory in red. Those lanes really do end there! I haven’t left the sentences unfinished!"],
			["Let Ashok-babu explain.", "Viva, then. No notes. He may bring the pen for moral support.", "I changed the refill. Education Didi says that’s like returning somebody else’s child in the same school uniform."]],
		[&"leela", "For ‘Amar Jiboner Lokkhyo’, Leela’s daughter wrote ‘To be left alone for ten minutes.’ Her mother’s demanding a recheck.",
			["Award full marks.", "Concise. Achievable if we can keep her mother here another hour.", "Full marks for wanting to be left alone! I’m throwing her a surprise party."],
			["Ask the child privately.", "She’s slid a note under the door. ‘That includes you.’ Good use of brackets on the back.", "My daughter asked to speak to Education alone. I’m respecting her privacy. How thick do you think that door is?"]],
		[MAIN, "Boro-babu wants a prize for perfect attendance. His government quarter is upstairs. He comes down in his hawai choti.",
			["Give him half.", "Half a star, cut vertically. He’ll spend a week looking for the other half.", "Education has given me half a star. Is there a child somewhere with the other half? Have we checked?"],
			["Mark him late for yesterday.", "He was here at eight. His first decision arrived at three.", "She’s marked me late on the grounds that I was ‘present in pencil’."]],
		[ID, "At the school reunion ID Didi started counting faces in my old class photo. Thirty students, thirty-one faces. Ekhon she wants the attendance register from 1998.",
			["Count the teacher.", "Oh. Yes. I’ve been cropping myself out for the last six years.", "The thirty-first face is Education. I ruled her out early. She was smiling."],
			["Check the window.", "There’s the Main Officer. He does love a group photo.", "That face in the glass belongs to Main Approval. I’d know that ceremonial chin anywhere."]],
	],
	HOME: [
		[&"maya", "Maya-di wants to know where her A went. Between us, the typist put it in ‘Garaage’. Same ward. Technically nothing’s missing.",
			["Tell her where it’s parked.", "All right. But if it’s been there since April, she’ll have to pay parking.", "Ashok-babu found my A in a garage in Kasba. He’s asking for parking fees. Ami ki hashbo na kandbo?"],
			["Ashok-babu, just say sorry.", "I’ve drafted a line. ‘An alphabetic incident is regretted.’ Ektu beshi emotional hoye gelo?", "‘An alphabetic incident.’ Three cups of cha, two carbon copies, and he still couldn’t write ‘sorry’."]],
		[EDU, "Didi says I’ve put North Kolkata below South Kolkata. She’s been reading the map from the other side of my desk. Ki kore boli?",
			["Rotate the desk.", "Can’t. The carpet’s gone pale around it. People will know how small my office used to be.", "Housing won’t rotate his desk because of a carpet stain. I’ve drawn a compass on his hand."],
			["Let her sit in your chair.", "She adjusted the height. My feet are dangling. I hope you’re pleased.", "I raised Housing’s chair. He can see the public now. He’s furious."]],
		[&"biren", "Biren’s cart is on the ward boundary. Ektu, just six inches towards the sweet shop, and he’s somebody else’s headache.",
			["Push the cart.", "I did. He pushed back. We’ve been like this since breakfast.", "Housing tried to move my cart. That’s the most exercise either of us has had in years."],
			["Move the boundary.", "Just a little bend around the kettle. Nobody zooms in that far.", "Housing drew a border through my stall. Milk’s local, sugar’s imported. Prices go up at noon."]],
		[MAIN, "Boro-babu wants his office listed as a landmark. We have a two-hundred-year-old banyan tree outside. What do I tell the tree?",
			["Ask the auto drivers.", "They already say ‘Speech-er more, ekjon!’ Fine. Onto the map he goes.", "The auto stand’s named after my speeches! I shall say a few words there this evening."],
			["It’s a protected ruin.", "That would explain why I’m forbidden to fix anything.", "Housing says my office has historical damp. I shall unveil a plaque over the worst of it."]],
	],
	ID: [
		[&"nikhil", "Brishti has washed Nikhil’s face off his photo. The shirt is perfectly clear. Same checks, same missing button. Should I clear the shirt first?",
			["Question the shirt separately.", "Label says ‘Free Size’. Convenient. Fits every suspect in the para.", "ID Didi’s questioning my shirt. It’s my cousin’s. Ei re. Should I have mentioned that?"],
			["Look for a distinguishing mark.", "Cha-er daag. Same diameter as the ring on his CV. Biren’s small bhaar, ten taka.", "I got identified by a tea stain. Biren-da is officially my character reference."]],
		[MAIN, "Boro-babu has two signatures. One for everyday use. The other comes out when a local cable channel is present.",
			["Watch him sign.", "There it goes. A full loop round the date. He’s showing off for us.", "ID applauded my signature today. Quietly, with a camera. Still counts."],
			["Pretend to leave.", "He’s down to a single squiggle. Fascinating. He’s conserving ink in the wild.", "ID hid behind a file while I signed. I gave a very intimate performance."]],
		[&"iqbal", "Iqbal-da looks exactly like his photo from twenty years ago. Either it’s an old photo or he knows something. Duto-i shondehojonok.",
			["Ask about his routine.", "Cha. Bhaat ghum. Decline all invitations to join committees. I’m writing this down.", "ID asked how I stay young. I said ‘Porer byapare naak golai na.’ She wrote it down and asked what my neighbour does."],
			["Look at the ears.", "Same ears. Different spectacles. Wait. Those are my spectacles.", "ID recognised her glasses on my face. I wondered why the newspaper had got so interesting."]],
		[HOME, "Ashok-babu says the man in this photo has moved. I’ve been watching since tiffin. Koi? Same position.",
			["He means changed address.", "Ah. That explains the forwarding envelope. I’ll release the photograph.", "ID detained a passport photo for questioning. I had to send a stamped envelope to bail it out."],
			["Blink first.", "Absolutely not. I’m on duty.", "ID is having a staring contest with a photograph. I’ve drawn curtains on it so we can all go home."]],
	],
	MAIN: [
		[&"iqbal", "Iqbal-da remembers when I was a trainee. Our club’s giving me a shombordhona on Sunday. Should I invite him? His memory is still terribly good.",
			["Let Iqbal-da give the opening speech.", "An old mentor’s blessing! I’ll just collect his speech in advance. For spelling.", "He wants me to speak. I still have the trousers he stapled to his first file. Shall I bring them in a nice packet?"],
			["Give him a seat by the fish fry.", "Excellent. A man holding a paper plate and a cup of cha has no hand free for old photographs.", "They’re putting me next to the fish fry to keep me quiet. It’ll work. Till they start serving the veg chop."]],
		[EDU, "At the Pujo meeting Education Didi asked for one minute of silence. Odd. Nobody’s passed away. She kept looking directly at me.",
			["Give her two.", "Generosity costs nothing. I’ll explain that briefly before the silence.", "He introduced two minutes of silence with a nine-minute preface. I timed it. Twice. In disbelief."],
			["Try a written address.", "Splendid. I’ll distribute copies and read along so nobody falls behind.", "Main Approval’s invented homework for adults. I’ve created a monster."]],
		[ID, "ID Didi wants me to remove my chief guest badge for the photo. Without that little satin flower, how will the public know who I am?",
			["Pin it inside your panjabi.", "Baah! Authority should come from within.", "There’s a rosette under his panjabi. He says it’s inner beauty. I’ve listed it as a distinguishing mark."],
			["Get the badge photographed separately.", "Its own passport photo! We’ll put it in the club souvenir beside mine.", "The badge sat perfectly still and didn’t request a second copy for the press. I’m recommending it for promotion."]],
		[&"biren", "Biren has named a special cha after me. ‘Boro-babu Special’. Oddly affordable. Should I be flattered?",
			["Ask how he makes it.", "‘Lots of hawa, very little kaj.’ Ah. Achha. Cancel the inauguration.", "Boro-babu finally got the joke. Ki loss. I’d bought a ribbon and two scissors."],
			["Put your face on every bhaar.", "Excellent suggestion. On those little cups I’ll look enormous.", "He wants his face on every bhaar. I’ll put it inside, right at the bottom. Shokal shokal a little shock."]],
	],
}

# The first dispute for each speaker can bounce back. The recipient gets
# the matching follow-up only after actually delivering their reaction.
const REBUTTALS := {
	&"leela": [
		[&"leela", "Ma’s making me return the money door to door. Leela-kakima’s flat first. Lift kharap. Four floors to think of something. Help.",
			["Say ‘Kakima, shikkha hoye gechhe.’", "I’ll take a khata also. She likes it when people take notes.", "Nikhil brought a khata. I said just a few words. He’s gone downstairs to buy another."],
			["Offer her the distribution rights.", "One Kakima per school. Boss, we could cover the whole district by Tuesday.", "Nikhil offered me South Kolkata. I threw him out. …Do you think North’s still available?"]],
		[&"leela", "Kakima’s kid offered to teach me maths. Fees: my seat under the fan and a packet of Kurkure. Reasonable?",
			["Take the deal.", "She’s drawn a pie chart of my baki at Biren-da’s. Had to join two pages.", "My daughter’s earning from tuition at eight. I’m not comparing. Just saying, Sharma-boudi’s son is twelve."],
			["Ask for a demo class.", "She gave me a little star for trying. Shotti bolchhi, nobody’s done that in years.", "Nikhil came back for a second class. He’s kept the first star inside his phone cover. Ektu maya laglo."]],
	],
	&"nikhil": [
		[&"nikhil", "Disruptive! On my report card! I’m replying to Nikhil. Tell me frankly, how many exclamation marks say ‘I’m perfectly calm’?",
			["None. Just ‘Bari ay.’", "‘Bari ay.’ Full stop. Uff, even I felt that.", "Kakima sent ‘Bari ay.’ No emoji. Full stop. I’ve checked the train timings to Digha."],
			["Just send a thumbs-up.", "One thumb. Nothing else. Let him marinate.", "Kakima sent a thumb. Does that mean okay, or has she already spoken to Ma?"]],
		[&"nikhil", "Nikhil’s asking what happens if one of the children gets lost at the picnic. He’s sent his own photo to the bus driver. Aagei.",
			["Put his phone number on a badge.", "I’ll write ‘If found, return to Bus No. 2’. Big letters.", "Kakima gave me a badge. The nursery kids have the same one. Honestly, ektu relief."],
			["Put someone sensible in charge.", "My daughter knows the route to Nicco Park. She’ll keep an eye on him.", "My supervisor’s eight. I have to hold the rope with the others."]],
	],
	&"iqbal": [
		[&"iqbal", "Iqbal-da’s come to collect his share of the cha pata. He’s brought a steel tiffin carrier. Three tiers. What am I supposed to put in all three?",
			["One leaf per tier.", "Top one gets a clove also. I don’t want anyone saying Biren’s a small man.", "Three leaves and a lobongo. I gave the clove to my wife. She said, ‘Bonus peyechho?’"],
			["Give him tomorrow’s first brew.", "Achha, fresh pata. Just for him. I’ll make him come before the regulars see.", "Biren made me the first cup. I saw colours I thought I’d lost in the seventies."]],
		[&"iqbal", "The tap won. Iqbal-da has put a genda garland on it. Auto drivers are stopping to take selfies. Amar business-er ki hobe?",
			["Sell tickets.", "Two taka to look. Five to touch the champion. Selfie hole dosh.", "Biren’s charging admission to the tap. As its coach, I should get a percentage."],
			["Make one decent pot of cha.", "Keep watch. If anybody sees how much pata goes in, I’ll have to do it every day.", "I owe Biren an apology. Darun cha. I’ll send him an anonymous letter."]],
	],
	&"biren": [
		[&"biren", "My Marie’s still in Biren’s bhaar. By now it’s reached that delicate stage between biscuit and suji.",
			["Call a truce. Get a spoon.", "One spoon, two grown men. Dekho, nobody should take a video.", "We got the biscuit out together. Iqbal-da ate the bit he recognised."],
			["Arrange a farewell.", "I’ll inform the rest of the packet. They were very close.", "Iqbal-da wants a minute’s silence. For a Marie. When my shop got flooded he said ‘Duto toast dao’."]],
		[&"biren", "Biren’s dry leaves went through the wash in my kurta. My wife wants to know why the whole chhader taar smells of Darjeeling.",
			["Send your compliments.", "Fine first flush. A little detergent on the nose.", "Iqbal-da likes the kurta cha. I’m trying a handkerchief for half cups."],
			["Send the laundry bill.", "Minus ten taka for the cha. Hishheb porishkar.", "Iqbal-da’s billed me for washing and ironing. Kurta’s his. Why am I paying for the pyjama?"]],
	],
	&"maya": [
		[&"maya", "People keep seeing ‘SHOK’ and speaking to me in whispers. One gentleman took his shoes off. How do I get my A back from Maya-di?",
			["Fix her name first.", "Done. Four letters. She’s taking the garland down. Oof, banchlam.", "Ashok-babu fixed my name. I gave him his A back. We split the flowers."],
			["Submit a written request.", "She’s asking for two attested copies of my own nameplate. Ei jonnoi nobody likes coming here.", "Ashok wants his A back. I told him ‘Server down, kal ashben.’ I understand the appeal of this job now."]],
		[&"maya", "I’ve said Maya so often I can’t remember if it’s a name or the beginning of a song.",
			["Say it once like you mean it.", "Maya. Oh. Hashlo.", "He said my name properly. No joke. I’d forgotten how nice it sounds."],
			["Try singing it.", "I was in the office choir once. They made me hold the harmonium on the bus.", "Ashok-babu’s singing my name. He’s gone up a scale. Thak, I withdraw my request."]],
	],
	EDU: [
		[EDU, "Didi’s failed my street directory. Can I apply for review? My father’s eighty-six. I can’t ask him to sign another report card.",
			["Check her school map for mistakes.", "Here. Two staff rooms. Ekta officially, ekta for sleeping after tiffin.", "Ashok found the second staff room. Ke bolechhe oke? There goes my quiet lunch."],
			["Ask for grace marks.", "I’ll draw Shyambazar five-point crossing from memory. One mark per road?", "Ashok drew all five roads correctly. Minus one. Netaji’s horse is facing a mishtir dokan."]],
		[EDU, "Didi wants the original refill. It’s in the bin under yesterday’s aam-er achar. Ebar?",
			["Buy her a new pen.", "One red pen. With a cash memo. She’s not catching me twice.", "Ashok bought me a new red pen. I’ve marked the cash memo ‘Very good. Keep it up.’"],
			["Fish it out.", "There. Smells a little tok. Don’t say anything.", "My pen smells like aam-er achar. I’ve corrected six essays and eaten my entire tiffin by ten."]],
	],
	HOME: [
		[HOME, "Parking fees for my A. In Kasba. On a day I took the bus. How do I pay Ashok-babu?",
			["Give him a capital P.", "For parking. Inside a blue circle. Aar kichhu?", "Maya-di’s given me a parking sign. Finally somewhere to keep my cycle."],
			["Contest the fine.", "My A was stationary. Sorry, stationery. Oh, that’s good.", "Maya argued stationery can’t be parked. I’ve waived the fine to stop the puns."]],
		[HOME, "‘An alphabetic incident is regretted.’ Eta apology, na railway announcement?",
			["Only in the active voice.", "I’ve left two blanks. ‘I’ and ‘am sorry’. He can do this.", "I wrote ‘I am sorry.’ Nothing collapsed. I may try it again on a smaller matter."],
			["Frame it.", "Above my desk. A warning to future generations of copywriters.", "Maya’s framed my apology. It’s the first time anything I’ve written has been displayed indoors."]],
	],
	ID: [
		[ID, "ID Didi’s questioning the shirt. My cousin wants it back by six for a biye bari. Do I have the right to remain fully dressed?",
			["Call your cousin. He owns it.", "Good idea. He’s doing law. First semester, but he’s got the black coat.", "Nikhil’s cousin says the shirt was occupied at the time. For once, a solid alibi."],
			["Offer the trousers as a witness.", "Pants ta amar. At least I know where it was on Friday night.", "The trousers contained a perfectly good spare passport photo. Case closed."]],
		[ID, "That tea stain’s my only valid ID now. How do I save it? Brishti’s starting again.",
			["Get it laminated.", "Done. Ten taka. The Xerox dada said ‘First time, boss.’ He’s been there since 1982.", "Nikhil laminated a tea stain. At last somebody in this office understands evidence preservation."],
			["Ask for a fresh cup.", "Biren-da! Same bhaar, same angle. Hold my elbow.", "Two identical rings now. I’ll need to see a marriage certificate."]],
	],
	MAIN: [
		[MAIN, "At Sunday’s shombordhona should I tell them how Boro-babu got out of those stapled trousers? His in-laws will be in the front row.",
			["Tell them everything.", "Besh. I’ll need two volunteers and the curtain from the club’s last natok.", "Iqbal-da wants two volunteers and a curtain. I know exactly which story this is. I’m feeling a little feverish."],
			["Spare him this once.", "I’ll say ‘Chheleta showed initiative in a tight spot.’ He’ll understand.", "‘Initiative in a tight spot.’ He remembered. He spared me. Give Iqbal-da the chair with the cushion."]],
		[MAIN, "They’ve seated me next to the fish fry. Shall I supply a little commentary between bites?",
			["Say something nice about him.", "The only speaker I know who can make a hot shingara go cold halfway to your mouth.", "Iqbal-da raised a shingara in my honour. I’m getting that photo framed."],
			["Start a slow clap.", "One hand’s holding the plate. I’ll borrow a hand from the gentleman beside me.", "Two pensioners shared a round of applause. Ki shundor. This is the spirit of our para."]],
	],
}

var _pending := {}
var _next := {}
var _mail := {}
var _counts := {}


func rotate(key: String, options: Array) -> String:
	var count: int = _counts.get(key, 0)
	_counts[key] = count + 1
	return options[count % options.size()]


func has_topic(id: StringName) -> bool:
	return not _pending.get(id, []).is_empty() or _next.get(id, 0) < DISPUTES[id].size()


func take_message(id: StringName) -> String:
	if not _mail.has(id) or _mail[id].is_empty():
		return ""
	var message: Dictionary = _mail[id].pop_front()
	if message.has("follow_up"):
		if not _pending.has(id):
			_pending[id] = []
		_pending[id].append(message.follow_up)
	return message.text


func chat(person: ConversationData, pages: Array[String], ui: OfficeUI, dialogue: DialogueRunner) -> void:
	dialogue.start(person, pages)
	if has_topic(person.npc_id):
		ui.offer_gossip(func():
			dialogue.dismiss()
			ask(person, ui, dialogue)
		)


func ask(person: ConversationData, ui: OfficeUI, dialogue: DialogueRunner, event := &"") -> void:
	var id := person.npc_id
	var follow_up: bool = not _pending.get(id, []).is_empty()
	var number: int = _next.get(id, 0)
	var topic: Array = _pending[id].front() if follow_up else DISPUTES[id][number]
	ui.show_choices(person.speaker, "Kauke bolo na…", topic[1], [topic[2][0], topic[3][0]],
			func(index: int):
				var branch: Array = topic[index + 2]
				var message := {"text": branch[2]}
				if follow_up:
					_pending[id].pop_front()
				else:
					_next[id] = number + 1
					if number == 0:
						message.follow_up = REBUTTALS[id][index]
				if not _mail.has(topic[0]):
					_mail[topic[0]] = []
				_mail[topic[0]].append(message)
				if event == &"":
					chat(person, [branch[1]], ui, dialogue)
				else:
					dialogue.start(person, [branch[1]], event)
	)
