-- Origins and bios live in characters_<lang>.lua, keyed by id.
local characters = {
    {
        id = "ch_001", name = "Hugo Pereyra", nickname = "Hugo", age = 71,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.06, fold_to_pressure = 0.08, bluff = -0.05 },
    },
    {
        id = "ch_002", name = "Michael Turner", nickname = "Mike", age = 52,
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, vpip = 0.05, aggression = -0.05 },
    },
    {
        id = "ch_003", name = "Daniela Ribeiro", nickname = "Dani", age = 34,
        profile_id = "lag", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.08, call_down = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_004", name = "Ethan Park", nickname = "EP", age = 22,
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { bluff = 0.1, tilt = 0.1, vpip = 0.05, aggression = 0.05 },
    },
    {
        id = "ch_005", name = "Gustavo Piñeiro", nickname = "Gus", age = 58,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = -0.04, aggression = -0.08, bluff = -0.05 },
    },
    {
        id = "ch_006", name = "Olga Kowalczyk", nickname = "Ola", age = 66,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { fold_to_pressure = 0.1, bluff = -0.1, call_down = -0.08 },
    },
    {
        id = "ch_007", name = "Marcus Reed", nickname = "Marc", age = 27,
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.07, pfr = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_008", name = "Marina Ledesma", nickname = "Mari", age = 41,
        profile_id = "lag", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { bluff = 0.05, cbet = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_009", name = "Joseph Adebayo", nickname = "Joe", age = 63,
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, aggression = -0.06, tilt = -0.05 },
    },
    {
        id = "ch_010", name = "Patricio Lobos", nickname = "Pato", age = 45,
        profile_id = "rock", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.03, aggression = -0.05, bluff = -0.05 },
    },
    {
        id = "ch_011", name = "Émilie Gagnon", nickname = "Em", age = 29,
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, call_down = 0.1, aggression = -0.05 },
    },
    {
        id = "ch_012", name = "Damián Rojas", nickname = "Dami", age = 36,
        profile_id = "tilter", difficulty = "normal", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { tilt = 0.15, three_bet = 0.08, aggression = 0.05 },
    },
    {
        id = "ch_013", name = "Alberto Fontana", nickname = "Beto", age = 77,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.05, pfr = -0.04, aggression = -0.05, tilt = -0.05 },
    },
    {
        id = "ch_014", name = "Mia Jensen", nickname = "Mia", age = 25,
        profile_id = "tilter", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { pfr = 0.05, bluff = 0.08, tilt = 0.1 },
    },
    {
        id = "ch_015", name = "Raúl Maidana", nickname = "Raúl", age = 49,
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { call_down = 0.1, fold_to_pressure = -0.08, vpip = 0.04 },
    },
    {
        id = "ch_016", name = "Rachel Morrison", nickname = "Rach", age = 31,
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, tilt = 0.08, bluff = 0.06 },
    },
    {
        id = "ch_017", name = "Lucas Brandão", nickname = "Lucas", age = 38,
        profile_id = "rock", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { fold_to_pressure = 0.08, three_bet = -0.04, cbet = 0.05 },
    },
    {
        id = "ch_018", name = "Helen Brooks", nickname = "Helen", age = 61,
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { vpip = 0.07, fold_to_pressure = -0.1, aggression = -0.04 },
    },
    {
        id = "ch_019", name = "Alejandro Méndez", nickname = "Alex", age = 28,
        profile_id = "station", difficulty = "normal", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { bluff = 0.08, three_bet = 0.06, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_020", name = "Néstor Cabrera", nickname = "Néstor", age = 68,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.05, bluff = -0.07, tilt = -0.08 },
    },
    {
        id = "ch_021", name = "André Oliveira", nickname = "André", age = 44,
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { call_down = 0.12, fold_to_pressure = -0.1 },
    },
    {
        id = "ch_022", name = "Sophie Dubois", nickname = "Sophie", age = 23,
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { aggression = 0.06, vpip = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_023", name = "Felipe Aranda", nickname = "Felipe", age = 33,
        profile_id = "tag", difficulty = "normal", venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { cbet = 0.08, bluff = -0.04, aggression = -0.03 },
    },
    {
        id = "ch_024", name = "Samir Patel", nickname = "Sam", age = 39,
        profile_id = "lag", difficulty = "normal", venues = { "sunday_deepstack", "central_club", "fremont_room" },
        tweaks = { bluff = 0.06, vpip = 0.04, call_down = 0.05 },
    },
    {
        id = "ch_025", name = "Silvia Carrizo", nickname = "Silvia", age = 56,
        profile_id = "rock", difficulty = "normal", venues = { "sunday_deepstack", "central_club", "fremont_room" },
        tweaks = { fold_to_pressure = 0.1, call_down = -0.05, vpip = -0.03 },
    },
    {
        id = "ch_026", name = "Kevin Dunleavy", nickname = "Kev", age = 35,
        profile_id = "tilter", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.07, call_down = 0.08, tilt = 0.06 },
    },
    {
        id = "ch_027", name = "Ignacio Salcedo", nickname = "Nacho", age = 47,
        profile_id = "tag", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship", "european_open" },
        tweaks = { pfr = 0.04, cbet = 0.08, three_bet = -0.03 },
    },
    {
        id = "ch_028", name = "Rosa Delgado", nickname = "Rosa", age = 69,
        profile_id = "nit", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { call_down = 0.1, vpip = 0.06, aggression = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_029", name = "Peter Novak", nickname = "Pete", age = 62,
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.05, aggression = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_030", name = "Giulia Moretti", nickname = "Giulia", age = 38,
        profile_id = "rock", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { aggression = 0.06, bluff = 0.07, cbet = 0.07 },
    },
    {
        id = "ch_031", name = "Bruno Salgado", nickname = "Bruno", age = 30,
        profile_id = "tilter", difficulty = "normal", venues = { "central_club", "fremont_room" },
        tweaks = { vpip = 0.06, pfr = 0.07, tilt = 0.1 },
    },
    {
        id = "ch_032", name = "Margaret Ellis", nickname = "Maggie", age = 74,
        profile_id = "trapper", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { tilt = -0.12, bluff = 0.04, three_bet = 0.04, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_033", name = "Tyler Bennett", nickname = "Ty", age = 26,
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.06, call_down = 0.08, aggression = -0.07 },
    },
    {
        id = "ch_034", name = "Mirta Olivera", nickname = "Mirta", age = 59,
        profile_id = "nit", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.08, bluff = -0.08 },
    },
    {
        id = "ch_035", name = "Matías Orsi", nickname = "Mati", age = 32,
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.1, three_bet = 0.06, cbet = 0.06 },
    },
    {
        id = "ch_036", name = "Jung Ha-rin", nickname = "Harin", age = 35,
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { cbet = 0.06, tilt = -0.06, fold_to_pressure = -0.03 },
    },
    {
        id = "ch_037", name = "Thomas Berger", nickname = "Tom", age = 55,
        profile_id = "maniac", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { aggression = 0.06, three_bet = 0.1, tilt = 0.06 },
    },
    {
        id = "ch_038", name = "Priya Raghunathan", nickname = "Priya", age = 40,
        profile_id = "station", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { call_down = 0.1, vpip = 0.05, bluff = -0.05 },
    },
    {
        id = "ch_039", name = "Ernesto Valdés", nickname = "Ernesto", age = 73,
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { vpip = -0.07, pfr = -0.04, tilt = -0.1 },
    },
    {
        id = "ch_040", name = "Carolina Seabra", nickname = "Carolina", age = 42,
        profile_id = "trapper", difficulty = "normal", venues = { "fremont_room", "pacific_room" },
        tweaks = { pfr = 0.04, cbet = 0.1, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_041", name = "David Miller", nickname = "Dave", age = 29,
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.08, three_bet = 0.05, call_down = -0.05 },
    },
    {
        id = "ch_042", name = "Ciro Romano", nickname = "Ciro", age = 54,
        profile_id = "whale", difficulty = "easy", venues = { "fremont_room", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, call_down = 0.1, tilt = 0.04 },
    },
    {
        id = "ch_043", name = "Camilo Arboleda", nickname = "Cami", age = 27,
        profile_id = "maniac", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.08, bluff = 0.06, tilt = 0.06 },
    },
    {
        id = "ch_044", name = "Sarah Mitchell", nickname = "Sarah", age = 46,
        profile_id = "pro", difficulty = "normal",
        venues = { "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room" },
        tweaks = { call_down = -0.06, bluff = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_045", name = "Felix Hartmann", nickname = "Felix", age = 64,
        profile_id = "trapper", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { vpip = -0.05, aggression = 0.04, bluff = -0.06, fold_to_pressure = 0.05 },
    },
    {
        id = "ch_046", name = "Julián Cáceres", nickname = "Julián", age = 31,
        profile_id = "pro", difficulty = "hard",
        venues = { "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room" },
        tweaks = { three_bet = 0.08, bluff = 0.07, tilt = -0.08 },
    },
    {
        id = "ch_047", name = "Monique Davis", nickname = "Monique", age = 51,
        profile_id = "station", difficulty = "normal", venues = { "fremont_room", "pacific_room", "kingsway_casino" },
        tweaks = { call_down = 0.12, vpip = 0.04, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_048", name = "Sergio Belmonte", nickname = "Sergio", age = 50,
        profile_id = "rock", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "european_open" },
        tweaks = { cbet = -0.05, vpip = -0.03, tilt = -0.08 },
    },
    {
        id = "ch_049", name = "Daiana Peralta", nickname = "Dai", age = 33,
        profile_id = "tilter", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_050", name = "Arthur Lim", nickname = "Arthur", age = 48,
        profile_id = "trapper", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { vpip = -0.04, aggression = 0.05, call_down = -0.06, tilt = -0.06 },
    },
    {
        id = "ch_051", name = "Gisela Funes", nickname = "Gise", age = 37,
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.1, aggression = 0.04, call_down = 0.04 },
    },
    {
        id = "ch_052", name = "James Walker", nickname = "Jim", age = 57,
        profile_id = "station", difficulty = "easy", venues = { "central_club", "fremont_room" },
        tweaks = { call_down = 0.1, vpip = 0.04, aggression = -0.04 },
    },
    {
        id = "ch_053", name = "Octavio Lamas", nickname = "Octavio", age = 44,
        profile_id = "tag", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { cbet = 0.05, bluff = -0.05, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_054", name = "Ingrid Solheim", nickname = "Ingrid", age = 52,
        profile_id = "rock", difficulty = "normal", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = -0.04, fold_to_pressure = 0.06, aggression = 0.04 },
    },
    {
        id = "ch_055", name = "Bautista Mena", nickname = "Bauti", age = 26,
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { pfr = 0.05, bluff = 0.07, tilt = 0.06 },
    },
    {
        id = "ch_056", name = "Aníbal Roldán", nickname = "Aníbal", age = 60,
        profile_id = "whale", difficulty = "easy", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { call_down = 0.08, vpip = 0.04, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_057", name = "Seo Tae-gyu", nickname = "Tae", age = 28,
        profile_id = "maniac", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { aggression = 0.05, three_bet = 0.07, tilt = 0.04 },
    },
    {
        id = "ch_058", name = "Matteo Ricci", nickname = "Matteo", age = 39,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room",
            "montecarlo_high_roller", "meridian_room",
        },
        tweaks = { three_bet = 0.05, cbet = 0.04, tilt = -0.1, bluff = 0.04 },
    },
    {
        id = "ch_059", name = "Hernando Villegas", nickname = "Hernando", age = 61,
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = -0.07, fold_to_pressure = 0.06, bluff = -0.07 },
    },
    {
        id = "ch_060", name = "Soledad Ferreira", nickname = "Sole", age = 35,
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.03, bluff = 0.06, call_down = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_061", name = "Dmitri Vasiliev", nickname = "Dima", age = 47,
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, call_down = 0.09, tilt = -0.06 },
    },
    {
        id = "ch_062", name = "Aurelio Fuentes", nickname = "Aurelio", age = 46,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club",
        },
        tweaks = { vpip = -0.05, bluff = 0.04, tilt = -0.12, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_063", name = "Claudia Weiss", nickname = "Claudia", age = 49,
        profile_id = "trapper", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { call_down = -0.05, cbet = 0.06, tilt = -0.08 },
    },
    {
        id = "ch_064", name = "Tsubasa Mori", nickname = "Mori", age = 58,
        profile_id = "trapper", difficulty = "hard",
        venues = { "kingsway_casino", "european_open", "riviera_club", "westbourne_private", "world_championship" },
        tweaks = { vpip = -0.06, bluff = -0.05, call_down = -0.05 },
    },
    {
        id = "ch_065", name = "Rafael Ocampo", nickname = "Rafa", age = 34,
        profile_id = "tag", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { bluff = 0.08, three_bet = 0.05, cbet = 0.06 },
    },
    {
        id = "ch_066", name = "Dulce Sandoval", nickname = "Dulce", age = 58,
        profile_id = "whale", difficulty = "easy", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.07 },
    },
    {
        id = "ch_067", name = "Daniel Cooper", nickname = "Dan", age = 67,
        profile_id = "tag", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { pfr = 0.03, fold_to_pressure = 0.05, aggression = -0.04 },
    },
    {
        id = "ch_068", name = "Nadia El Amrani", nickname = "Nadia", age = 36,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller",
        },
        tweaks = { three_bet = 0.07, cbet = 0.06, bluff = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_069", name = "Lorenzo Bianchi", nickname = "Lorenzo", age = 70,
        profile_id = "rock", difficulty = "normal",
        venues = { "kingsway_casino", "european_open", "riviera_club", "westbourne_private" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.06, call_down = 0.04 },
    },
    {
        id = "ch_070", name = "Dayana Ríos", nickname = "Dayana", age = 29,
        profile_id = "tilter", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { aggression = 0.04, tilt = 0.1, three_bet = 0.06 },
    },
    {
        id = "ch_071", name = "Pieter van Dijk", nickname = "Pieter", age = 53,
        profile_id = "station", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, call_down = 0.08, tilt = -0.08 },
    },
    {
        id = "ch_072", name = "Isabel Montenegro", nickname = "Isa", age = 51,
        profile_id = "tag", difficulty = "normal",
        venues = {
            "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room",
            "meridian_room",
        },
        tweaks = { bluff = 0.04, three_bet = 0.04, tilt = -0.1, cbet = 0.05 },
    },
    {
        id = "ch_073", name = "Gonzalo Pittaluga", nickname = "Gonza", age = 36,
        profile_id = "lag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, pfr = 0.04, bluff = 0.07 },
    },
    {
        id = "ch_074", name = "Noemí Aguirre", nickname = "Noemí", age = 32,
        profile_id = "nit", difficulty = "normal", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = -0.05, call_down = -0.06, aggression = 0.03 },
    },
    {
        id = "ch_075", name = "Axel Lindqvist", nickname = "Axel", age = 41,
        profile_id = "rock", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { tilt = -0.1, bluff = -0.03, three_bet = 0.04 },
    },
    {
        id = "ch_076", name = "Facundo Ledesma", nickname = "Facu", age = 40,
        profile_id = "whale", difficulty = "easy",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.08, call_down = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_077", name = "Valeria Cortés", nickname = "Vale", age = 32,
        profile_id = "maniac", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, bluff = 0.07, tilt = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_078", name = "Cheng Wei-lin", nickname = "Wei", age = 43,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
            "pacific_super_high_roller",
        },
        tweaks = { three_bet = 0.06, cbet = 0.06, bluff = 0.04, tilt = -0.06 },
    },
    {
        id = "ch_079", name = "Leandro Almada", nickname = "Leandro", age = 54,
        profile_id = "tag", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { three_bet = 0.04, bluff = -0.03, fold_to_pressure = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_080", name = "Chua Mei-ling", nickname = "Mei", age = 37,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private",
        },
        tweaks = { cbet = 0.05, bluff = 0.04, tilt = -0.1 },
    },
    {
        id = "ch_081", name = "Esteban Carrasco", nickname = "Esteban", age = 66,
        profile_id = "trapper", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { call_down = -0.04, bluff = 0.03, tilt = -0.12 },
    },
    {
        id = "ch_082", name = "Camille Laurent", nickname = "Camille", age = 45,
        profile_id = "tag", difficulty = "normal",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
            "pacific_high_limit", "mayfair_private",
        },
        tweaks = { pfr = 0.03, tilt = -0.1, cbet = -0.04 },
    },
    {
        id = "ch_083", name = "Robert Callahan", nickname = "Bobby C", age = 61,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { bluff = 0.05, call_down = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_084", name = "Gaspar Iturralde", nickname = "Gaspar", age = 58,
        profile_id = "whale", difficulty = "normal",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit" },
        tweaks = { vpip = 0.04, bluff = -0.04, tilt = 0.06 },
    },
    {
        id = "ch_085", name = "Aiko Tsuchiya", nickname = "Aiko", age = 29,
        profile_id = "tag", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
        },
        tweaks = { cbet = 0.06, bluff = 0.03, tilt = -0.07, pfr = 0.03 },
    },
    {
        id = "ch_086", name = "Joaquín Cifuentes", nickname = "Joaquín", age = 48,
        profile_id = "lag", difficulty = "normal",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
        },
        tweaks = { bluff = 0.06, three_bet = 0.05, tilt = -0.08 },
    },
    {
        id = "ch_087", name = "Sofía Ballesteros", nickname = "Sofía", age = 34,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private", "peninsula_club",
        },
        tweaks = { bluff = 0.08, cbet = 0.05, tilt = -0.06 },
    },
    {
        id = "ch_088", name = "Viktor Szalai", nickname = "Viktor", age = 52,
        profile_id = "lag", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller",
        },
        tweaks = { aggression = 0.05, bluff = 0.06, call_down = 0.03 },
    },
    {
        id = "ch_089", name = "Rocío Altamirano", nickname = "Rocío", age = 27,
        profile_id = "lag", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { three_bet = 0.07, bluff = 0.07, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_090", name = "Felipe Arriagada", nickname = "Felipe", age = 50,
        profile_id = "tilter", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { bluff = 0.07, tilt = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_091", name = "Mauro Castelli", nickname = "Mauro", age = 44,
        profile_id = "tilter", difficulty = "normal",
        venues = { "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit" },
        tweaks = { vpip = 0.07, tilt = 0.12, three_bet = -0.04 },
    },
    {
        id = "ch_092", name = "Amara Okafor", nickname = "Amara", age = 35,
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.06, tilt = -0.1, three_bet = 0.05 },
    },
    {
        id = "ch_093", name = "Ivan Petrović", nickname = "Ivan", age = 41,
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.05, bluff = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_094", name = "Candela Fassi", nickname = "Cande", age = 25,
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller", "mayfair_private",
            "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.04, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_095", name = "Santiago Valdivieso", nickname = "Santi", age = 38,
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { bluff = 0.04, vpip = -0.05, tilt = -0.06, three_bet = 0.06 },
    },
    {
        id = "ch_096", name = "Gunnar Berg", nickname = "Gunnar", age = 69,
        profile_id = "nit", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.06, bluff = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_097", name = "Luz Aramburu", nickname = "Luz", age = 78,
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.04, call_down = -0.05, fold_to_pressure = 0.06 },
    },
    {
        id = "ch_098", name = "Karim Haddad", nickname = "Karim", age = 55,
        profile_id = "trapper", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "mayfair_private",
        },
        tweaks = { vpip = -0.05, bluff = -0.05, tilt = -0.1 },
    },
    {
        id = "ch_099", name = "Pablo Andrade", nickname = "Pablo", age = 47,
        profile_id = "rock", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { fold_to_pressure = 0.06, call_down = -0.06, aggression = 0.04 },
    },
    {
        id = "ch_100", name = "Beltrán Aguinaga", nickname = "Beltrán", age = 62,
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller", "mayfair_private",
            "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.05 },
    },
}

return characters
