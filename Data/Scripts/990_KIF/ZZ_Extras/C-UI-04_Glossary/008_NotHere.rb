#===============================================================================
# Glossary - Pokémon and items this game doesn't have, so that looking one up
# says so instead of finding nothing. One a mod adds wins over its name here.
#===============================================================================
module KIF
  module Glossary
    NOT_HERE = (
      "Perrserker|Annihilape|Sirfetch'd|Mr. Rime|Kleavor|Clodsire|Farigiraf|Dudunsparce|Overqwil|Sneasler|Ursaluna|Cursola|Wyrdeer|Obstagoon|Starly|Staravia|" \
      "Staraptor|Kricketot|Kricketune|Burmy|Wormadam|Mothim|Combee|Vespiquen|Pachirisu|Buizel|Floatzel|Cherubi|Cherrim|Glameow|Purugly|Stunky|Skuntank|" \
      "Bronzor|Bronzong|Chatot|Hippopotas|Hippowdon|Skorupi|Drapion|Croagunk|Toxicroak|Carnivine|Finneon|Lumineon|Snover|Abomasnow|Uxie|Mesprit|Azelf|Heatran|" \
      "Phione|Manaphy|Shaymin|Victini|Snivy|Servine|Serperior|Tepig|Pignite|Emboar|Oshawott|Dewott|Samurott|Patrat|Watchog|Lillipup|Herdier|Stoutland|" \
      "Purrloin|Liepard|Pansage|Simisage|Pansear|Simisear|Panpour|Simipour|Munna|Musharna|Pidove|Tranquill|Unfezant|Blitzle|Zebstrika|Roggenrola|Boldore|" \
      "Gigalith|Drilbur|Excadrill|Audino|Timburr|Gurdurr|Conkeldurr|Tympole|Palpitoad|Seismitoad|Throh|Sawk|Sewaddle|Swadloon|Leavanny|Petilil|Lilligant|" \
      "Basculin|Basculegion|Darumaka|Darmanitan|Maractus|Dwebble|Crustle|Sigilyph|Runerigus|Tirtouga|Carracosta|Archen|Archeops|Minccino|Cinccino|Gothita|" \
      "Gothorita|Gothitelle|Ducklett|Swanna|Vanillite|Vanillish|Vanilluxe|Deerling|Sawsbuck|Emolga|Karrablast|Escavalier|Foongus|Amoonguss|Frillish|Jellicent|" \
      "Alomomola|Elgyem|Beheeyem|Cubchoo|Beartic|Cryogonal|Shelmet|Accelgor|Mienfoo|Mienshao|Druddigon|Kingambit|Bouffalant|Rufflet|Braviary|Vullaby|" \
      "Mandibuzz|Heatmor|Durant|Cobalion|Terrakion|Virizion|Tornadus|Thundurus|Landorus|Keldeo|Bunnelby|Diggersby|Scatterbug|Spewpa|Vivillon|Litleo|Pyroar|" \
      "Flabébé|Floette|Florges|Skiddo|Gogoat|Pancham|Pangoro|Furfrou|Espurr|Meowstic|Spritzee|Aromatisse|Inkay|Malamar|Binacle|Barbaracle|Clauncher|Clawitzer|" \
      "Helioptile|Heliolisk|Dedenne|Bergmite|Avalugg|Xerneas|Yveltal|Zygarde|Hoopa|Volcanion|Rowlet|Dartrix|Decidueye|Litten|Torracat|Incineroar|Popplio|" \
      "Brionne|Primarina|Pikipek|Trumbeak|Toucannon|Yungoos|Gumshoos|Grubbin|Charjabug|Vikavolt|Crabrawler|Crabominable|Cutiefly|Ribombee|Wishiwashi|Mudbray|" \
      "Mudsdale|Dewpider|Araquanid|Morelull|Shiinotic|Salandit|Salazzle|Bounsweet|Steenee|Tsareena|Comfey|Oranguru|Passimian|Type: Null|Silvally|Komala|" \
      "Turtonator|Togedemaru|Drampa|Tapu Koko|Tapu Lele|Tapu Bulu|Tapu Fini|Cosmog|Cosmoem|Solgaleo|Lunala|Nihilego|Buzzwole|Pheromosa|Xurkitree|Celesteela|" \
      "Kartana|Guzzlord|Magearna|Marshadow|Poipole|Naganadel|Stakataka|Blacephalon|Zeraora|Meltan|Melmetal|Grookey|Thwackey|Rillaboom|Scorbunny|Raboot|" \
      "Cinderace|Sobble|Drizzile|Inteleon|Skwovet|Greedent|Rookidee|Corvisquire|Corviknight|Blipbug|Dottler|Orbeetle|Nickit|Thievul|Gossifleur|Eldegoss|" \
      "Wooloo|Dubwool|Chewtle|Drednaw|Yamper|Boltund|Rolycoly|Carkol|Coalossal|Applin|Flapple|Appletun|Dipplin|Hydrapple|Silicobra|Sandaconda|Cramorant|" \
      "Arrokuda|Barraskewda|Toxel|Toxtricity|Sizzlipede|Centiskorch|Clobbopus|Grapploct|Sinistea|Polteageist|Hatenna|Hattrem|Hatterene|Impidimp|Morgrem|" \
      "Grimmsnarl|Milcery|Alcremie|Falinks|Pincurchin|Snom|Frosmoth|Stonjourner|Eiscue|Indeedee|Morpeko|Cufant|Copperajah|Dracozolt|Arctozolt|Dracovish|" \
      "Arctovish|Duraludon|Archaludon|Dreepy|Drakloak|Dragapult|Zacian|Zamazenta|Eternatus|Kubfu|Urshifu|Zarude|Regieleki|Regidrago|Glastrier|Spectrier|" \
      "Calyrex|Enamorus|Sprigatito|Floragato|Meowscarada|Fuecoco|Crocalor|Skeledirge|Quaxly|Quaxwell|Quaquaval|Lechonk|Oinkologne|Tarountula|Spidops|Nymble|" \
      "Lokix|Pawmi|Pawmo|Pawmot|Tandemaus|Maushold|Fidough|Dachsbun|Smoliv|Dolliv|Arboliva|Squawkabilly|Nacli|Naclstack|Garganacl|Charcadet|Armarouge|" \
      "Ceruledge|Tadbulb|Bellibolt|Wattrel|Kilowattrel|Maschiff|Mabosstiff|Shroodle|Grafaiai|Bramblin|Brambleghast|Toedscool|Toedscruel|Klawf|Capsakid|" \
      "Scovillain|Rellor|Rabsca|Flittle|Espathra|Tinkatink|Tinkatuff|Tinkaton|Wiglett|Wugtrio|Bombirdier|Finizen|Palafin|Varoom|Revavroom|Cyclizar|Orthworm|" \
      "Glimmet|Glimmora|Greavard|Houndstone|Flamigo|Cetoddle|Cetitan|Veluza|Dondozo|Tatsugiri|Great Tusk|Scream Tail|Brute Bonnet|Flutter Mane|Slither Wing|" \
      "Sandy Shocks|Iron Treads|Iron Bundle|Iron Hands|Iron Jugulis|Iron Moth|Iron Thorns|Frigibax|Arctibax|Baxcalibur|Gimmighoul|Gholdengo|Wo-Chien|" \
      "Chien-Pao|Ting-Lu|Chi-Yu|Roaring Moon|Iron Valiant|Koraidon|Miraidon|Walking Wake|Iron Leaves|Poltchageist|Sinistcha|Okidogi|Munkidori|Fezandipiti|" \
      "Ogerpon|Gouging Fire|Raging Bolt|Iron Boulder|Iron Crown|Terapagos|Pecharunt|" \
      "Sweet Apple|Tart Apple|Syrupy Apple|Black Augurite|Peat Block|Auspicious Armor|Malicious Armor|Galarica Cuff|Galarica Wreath|Cracked Pot|Chipped Pot|" \
      "Unremarkable Teacup|Masterpiece Teacup|Metal Alloy|Leader's Crest|Gimmighoul Coin|Scroll of Darkness|Scroll of Waters|Rusted Sword|Rusted Shield|" \
      "Ability Patch|Ability Shield|Clear Amulet|Covert Cloak|Heavy-Duty Boots|Booster Energy|Loaded Dice|Punching Glove|Mirror Herb|Throat Spray|" \
      "Blunder Policy|Room Service|Eject Pack|Utility Umbrella|Fairy Feather|Dynamax Candy|Bottle Cap|Gold Bottle Cap|Roseli Berry|Kee Berry|Maranga Berry|" \
      "Beast Ball|Sachet"
    ).split("|").freeze
  end
end
