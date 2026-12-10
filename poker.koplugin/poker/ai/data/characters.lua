local characters = {
    {
        id = "ch_001", name = "Hugo Pereyra", nickname = "Hugo", age = 71,
        origin = "Rosario, Argentina",
        bio = "Contador jubilado y padre de tres hijos. Empezó a jugar al póker con sus compañeros de "
            .. "trabajo en los años ochenta. Desde que se jubiló juega regularmente dos veces por "
            .. "semana.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.06, fold_to_pressure = 0.08, bluff = -0.05 },
    },
    {
        id = "ch_002", name = "Michael Turner", nickname = "Mike", age = 52,
        origin = "Manchester, Reino Unido",
        bio = "Supervisor de mantenimiento en una planta industrial. Descubrió el póker durante un "
            .. "viaje a Las Vegas con amigos en 2008. Prefiere las partidas informales a los torneos.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, vpip = 0.05, aggression = -0.05 },
    },
    {
        id = "ch_003", name = "Daniela Ribeiro", nickname = "Dani", age = 34,
        origin = "Belo Horizonte, Brasil",
        bio = "Trabaja en el área comercial de una empresa de equipamiento médico. Aprendió a jugar "
            .. "durante la universidad y retomó el póker después de mudarse por trabajo.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.08, call_down = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_004", name = "Ethan Park", nickname = "EP", age = 22,
        origin = "Vancouver, Canadá",
        bio = "Estudiante de informática. Compitió durante varios años en videojuegos online y "
            .. "recientemente empezó a interesarse por el póker. Tiene poca experiencia jugando en vivo.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { bluff = 0.1, tilt = 0.1, vpip = 0.05, aggression = 0.05 },
    },
    {
        id = "ch_005", name = "Gustavo Piñeiro", nickname = "Gus", age = 58,
        origin = "Vigo, España",
        bio = "Trabaja en una empresa de transporte marítimo. Los turnos le impiden asistir todas las "
            .. "semanas a la partida que organiza su cuñado.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = -0.04, aggression = -0.08, bluff = -0.05 },
    },
    {
        id = "ch_006", name = "Olga Kowalczyk", nickname = "Ola", age = 66,
        origin = "Gdansk, Polonia",
        bio = "Se jubiló tras trabajar en administración hospitalaria. Vive sola desde su divorcio y "
            .. "comparte varias actividades con el mismo grupo de amigos, entre ellas el póker.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { fold_to_pressure = 0.1, bluff = -0.1, call_down = -0.08 },
    },
    {
        id = "ch_007", name = "Marcus Reed", nickname = "Marc", age = 27,
        origin = "Baltimore, Estados Unidos",
        bio = "Instala equipos de climatización. Su hermano mayor organiza partidas los viernes y "
            .. "Marcus suele pasar después del trabajo.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.07, pfr = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_008", name = "Marina Ledesma", nickname = "Mari", age = 41,
        origin = "Neuquén, Argentina",
        bio = "Administra dos locales de indumentaria con una socia. Conoció a buena parte de sus "
            .. "amigos actuales en un club de juegos de mesa.",
        profile_id = "lag", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { bluff = 0.05, cbet = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_009", name = "Joseph Adebayo", nickname = "Joe", age = 63,
        origin = "Londres, Reino Unido",
        bio = "Conductor de autobús jubilado. Nació en Lagos y vive en Londres desde los veinticuatro "
            .. "años. Juega a las cartas con antiguos compañeros del depósito.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, aggression = -0.06, tilt = -0.05 },
    },
    {
        id = "ch_010", name = "Patricio Lobos", nickname = "Pato", age = 45,
        origin = "Valdivia, Chile",
        bio = "Profesor de secundaria. Se incorporó a una partida mensual organizada por otros docentes "
            .. "cuando sus hijos empezaron la universidad.",
        profile_id = "rock", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.03, aggression = -0.05, bluff = -0.05 },
    },
    {
        id = "ch_011", name = "Émilie Gagnon", nickname = "Em", age = 29,
        origin = "Quebec, Canadá",
        bio = "Trabaja en atención al cliente para una aseguradora. Sus primeras partidas fueron "
            .. "durante la pandemia, por videollamada con sus primos.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, call_down = 0.1, aggression = -0.05 },
    },
    {
        id = "ch_012", name = "Damián Rojas", nickname = "Dami", age = 36,
        origin = "Quilmes, Argentina",
        bio = "Electricista independiente. Comparte la custodia de su hijo y suele reservar los fines "
            .. "de semana libres para salir con amigos.",
        profile_id = "tilter", difficulty = "normal", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { tilt = 0.15, three_bet = 0.08, aggression = 0.05 },
    },
    {
        id = "ch_013", name = "Alberto Fontana", nickname = "Beto", age = 77,
        origin = "Montevideo, Uruguay",
        bio = "Trabajó en una imprenta familiar hasta que sus hijos asumieron el negocio. Conoce el "
            .. "póker desde antes de que el hold'em se popularizara entre sus conocidos.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.05, pfr = -0.04, aggression = -0.05, tilt = -0.05 },
    },
    {
        id = "ch_014", name = "Mia Jensen", nickname = "Mia", age = 25,
        origin = "Aarhus, Dinamarca",
        bio = "Estudia fisioterapia y trabaja algunas tardes en una residencia de mayores. Comparte "
            .. "departamento con dos amigas que también juegan.",
        profile_id = "tilter", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { pfr = 0.05, bluff = 0.08, tilt = 0.1 },
    },
    {
        id = "ch_015", name = "Raúl Maidana", nickname = "Raúl", age = 49,
        origin = "Corrientes, Argentina",
        bio = "Encargado de compras en una distribuidora de alimentos. Su grupo de póker se reúne desde "
            .. "hace doce años, aunque casi todos han cambiado de trabajo desde entonces.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { call_down = 0.1, fold_to_pressure = -0.08, vpip = 0.04 },
    },
    {
        id = "ch_016", name = "Rachel Morrison", nickname = "Rach", age = 31,
        origin = "Glasgow, Reino Unido",
        bio = "Enfermera en un servicio de urgencias. Aprendió las reglas con su pareja y todavía "
            .. "confunde algunas variantes del juego.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, tilt = 0.08, bluff = 0.06 },
    },
    {
        id = "ch_017", name = "Lucas Brandão", nickname = "Lucas", age = 38,
        origin = "Porto Alegre, Brasil",
        bio = "Representante comercial de una empresa de materiales de construcción. Viaja bastante por "
            .. "el sur de Brasil y conoce clubes en varias ciudades.",
        profile_id = "rock", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { fold_to_pressure = 0.08, three_bet = -0.04, cbet = 0.05 },
    },
    {
        id = "ch_018", name = "Helen Brooks", nickname = "Helen", age = 61,
        origin = "Phoenix, Estados Unidos",
        bio = "Vendió su parte de una pequeña agencia de viajes. Una amiga de la infancia la invitó a "
            .. "jugar al póker después de que se mudara a Arizona.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { vpip = 0.07, fold_to_pressure = -0.1, aggression = -0.04 },
    },
    {
        id = "ch_019", name = "Alejandro Méndez", nickname = "Alex", age = 28,
        origin = "Monterrey, México",
        bio = "Editor de video freelance. Descubrió el juego en la universidad y suele reunir a sus "
            .. "amigos cuando alguno termina un proyecto importante.",
        profile_id = "lag", difficulty = "normal", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { bluff = 0.08, three_bet = 0.06, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_020", name = "Néstor Cabrera", nickname = "Néstor", age = 68,
        origin = "Madrid, España",
        bio = "Trabajó en recepción de hoteles durante casi toda su vida adulta. Se jubiló "
            .. "recientemente y sigue en contacto con varios compañeros del turno de noche.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.05, bluff = -0.07, tilt = -0.08 },
    },
    {
        id = "ch_021", name = "André Oliveira", nickname = "André", age = 44,
        origin = "Recife, Brasil",
        bio = "Tiene un pequeño negocio de reparación de electrodomésticos. Su esposa juega al bridge y "
            .. "ambos frecuentan el mismo club social.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { call_down = 0.12, fold_to_pressure = -0.1 },
    },
    {
        id = "ch_022", name = "Sophie Dubois", nickname = "Sophie", age = 23,
        origin = "Lille, Francia",
        bio = "Estudia comunicación audiovisual. Empezó a jugar con sus compañeros de residencia y "
            .. "nunca ha participado en un torneo grande.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { aggression = 0.06, vpip = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_023", name = "Felipe Aranda", nickname = "Felipe", age = 33,
        origin = "Santiago, Chile",
        bio = "Arquitecto en un estudio de seis personas. Pasó un año trabajando en Barcelona y allí "
            .. "conoció a varios aficionados al póker con los que sigue en contacto.",
        profile_id = "tag", difficulty = "normal", venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { cbet = 0.08, bluff = -0.04, aggression = -0.03 },
    },
    {
        id = "ch_024", name = "Samir Patel", nickname = "Sam", age = 39,
        origin = "Leicester, Reino Unido",
        bio = "Gestiona una farmacia junto con su hermana. Juega desde sus años de estudiante, con "
            .. "interrupciones largas cuando nacieron sus hijos.",
        profile_id = "lag", difficulty = "normal", venues = { "sunday_deepstack", "central_club", "fremont_room" },
        tweaks = { bluff = 0.06, vpip = 0.04, call_down = 0.05 },
    },
    {
        id = "ch_025", name = "Silvia Carrizo", nickname = "Silvia", age = 56,
        origin = "San Juan, Argentina",
        bio = "Fue vicedirectora de una escuela y ahora trabaja en supervisión educativa. Se aficionó "
            .. "al póker a través de un grupo que inicialmente se reunía para cenar.",
        profile_id = "rock", difficulty = "normal", venues = { "sunday_deepstack", "central_club", "fremont_room" },
        tweaks = { fold_to_pressure = 0.1, call_down = -0.05, vpip = -0.03 },
    },
    {
        id = "ch_026", name = "Kevin Dunleavy", nickname = "Kev", age = 35,
        origin = "Cleveland, Estados Unidos",
        bio = "Mecánico en un concesionario. Volvió a Ohio después de varios años en Texas y retomó las "
            .. "partidas con sus amigos de la secundaria.",
        profile_id = "tilter", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.07, call_down = 0.08, tilt = 0.06 },
    },
    {
        id = "ch_027", name = "Ignacio Salcedo", nickname = "Nacho", age = 47,
        origin = "Córdoba, Argentina",
        bio = "Escribano en un estudio que comparte con dos socios. Desde hace más de una década "
            .. "participa en torneos de inscripción moderada durante sus vacaciones.",
        profile_id = "tag", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship", "european_open" },
        tweaks = { pfr = 0.04, cbet = 0.08, three_bet = -0.03 },
    },
    {
        id = "ch_028", name = "Rosa Delgado", nickname = "Rosa", age = 69,
        origin = "San Diego, Estados Unidos",
        bio = "Emigró de México con su familia durante la adolescencia. Trabajó en el sistema escolar y "
            .. "comenzó a frecuentar una sala de cartas tras jubilarse.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { call_down = 0.1, vpip = 0.06, aggression = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_029", name = "Peter Novak", nickname = "Pete", age = 62,
        origin = "Bratislava, Eslovaquia",
        bio = "Técnico de telecomunicaciones retirado. Jugaba a distintas variantes de póker mucho "
            .. "antes de abrir su primera cuenta online.",
        profile_id = "nit", difficulty = "easy", venues = { "westbury_arms", "sunday_deepstack", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.05, aggression = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_030", name = "Giulia Moretti", nickname = "Giulia", age = 38,
        origin = "Bolonia, Italia",
        bio = "Abogada especializada en derecho societario. Vivió seis años en Londres, donde empezó a "
            .. "participar en pequeños torneos. Actualmente compagina el póker con su carrera "
            .. "profesional.",
        profile_id = "tag", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { aggression = 0.06, bluff = 0.07, cbet = 0.07 },
    },
    {
        id = "ch_031", name = "Bruno Salgado", nickname = "Bruno", age = 30,
        origin = "Valparaíso, Chile",
        bio = "Trabaja en una empresa de logística portuaria. Sus horarios cambian cada semana y eso "
            .. "hace difícil mantener una rutina de juego.",
        profile_id = "tilter", difficulty = "normal", venues = { "central_club", "fremont_room" },
        tweaks = { vpip = 0.06, pfr = 0.07, tilt = 0.1 },
    },
    {
        id = "ch_032", name = "Margaret Ellis", nickname = "Maggie", age = 74,
        origin = "Nottingham, Reino Unido",
        bio = "Durante años compitió en bridge a nivel regional. Aprendió hold'em con su nieto y acabó "
            .. "asistiendo por su cuenta a encuentros de aficionados.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { tilt = -0.12, bluff = 0.04, three_bet = 0.04, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_033", name = "Tyler Bennett", nickname = "Ty", age = 26,
        origin = "Columbus, Estados Unidos",
        bio = "Trabaja en soporte informático y comparte vivienda con un amigo de la universidad. Su "
            .. "experiencia se limita principalmente a partidas entre conocidos.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.06, call_down = 0.08, aggression = -0.07 },
    },
    {
        id = "ch_034", name = "Mirta Olivera", nickname = "Mirta", age = 59,
        origin = "Salto, Uruguay",
        bio = "Administrativa en una clínica privada. Se separó hace siete años y desde entonces viaja "
            .. "con un grupo de amigos que también organiza partidas de cartas.",
        profile_id = "nit", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.08, bluff = -0.08 },
    },
    {
        id = "ch_035", name = "Matías Orsi", nickname = "Mati", age = 32,
        origin = "Rosario, Argentina",
        bio = "Vende seguros y anteriormente trabajó en un call center. Tuvo una etapa de juego online "
            .. "bastante intensa durante sus primeros años de independencia.",
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.1, three_bet = 0.06, cbet = 0.06 },
    },
    {
        id = "ch_036", name = "Jung Ha-rin", nickname = "Harin", age = 35,
        origin = "Seúl, Corea del Sur",
        bio = "Diseñadora de producto en una empresa de software. Conoció el póker durante una estancia "
            .. "laboral en Sydney y sigue reuniéndose con aquel grupo cuando viaja.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { cbet = 0.06, tilt = -0.06, fold_to_pressure = -0.03 },
    },
    {
        id = "ch_037", name = "Thomas Berger", nickname = "Tom", age = 55,
        origin = "Colonia, Alemania",
        bio = "Socio de una empresa de alquiler de maquinaria. Comenzó a jugar en viajes de negocios y "
            .. "durante varios años apenas participó en partidas fuera de Alemania.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { aggression = 0.06, three_bet = 0.1, tilt = 0.06 },
    },
    {
        id = "ch_038", name = "Priya Raghunathan", nickname = "Priya", age = 40,
        origin = "Chennai, India",
        bio = "Ingeniera civil radicada en Toronto. Su pareja juega desde hace años y ella empezó a "
            .. "acompañarlo a reuniones con otros aficionados.",
        profile_id = "station", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { call_down = 0.1, vpip = 0.05, bluff = -0.05 },
    },
    {
        id = "ch_039", name = "Ernesto Valdés", nickname = "Ernesto", age = 73,
        origin = "Ushuaia, Argentina",
        bio = "Trabajó en operaciones aeroportuarias y se jubiló a los sesenta y cinco. Ha jugado con "
            .. "el mismo grupo de vecinos durante buena parte de su vida adulta.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { vpip = -0.07, pfr = -0.04, tilt = -0.1 },
    },
    {
        id = "ch_040", name = "Carolina Seabra", nickname = "Carolina", age = 42,
        origin = "Lisboa, Portugal",
        bio = "Dirige el área de reservas de una cadena hotelera. Participa en encuentros de póker "
            .. "cuando su calendario laboral lo permite.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "pacific_room" },
        tweaks = { pfr = 0.04, cbet = 0.1, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_041", name = "David Miller", nickname = "Dave", age = 29,
        origin = "Calgary, Canadá",
        bio = "Geólogo en una empresa de servicios energéticos. Empezó a jugar online mientras "
            .. "trabajaba por temporadas fuera de la ciudad.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.08, three_bet = 0.05, call_down = -0.05 },
    },
    {
        id = "ch_042", name = "Ciro Romano", nickname = "Ciro", age = 54,
        origin = "Palermo, Italia",
        bio = "Tiene una empresa de distribución de bebidas con su hermano. Descubrió el póker a través "
            .. "de clientes que organizaban partidas después del cierre de sus negocios.",
        profile_id = "whale", difficulty = "easy", venues = { "fremont_room", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, call_down = 0.1, tilt = 0.04 },
    },
    {
        id = "ch_043", name = "Camilo Arboleda", nickname = "Cami", age = 27,
        origin = "Medellín, Colombia",
        bio = "Productor de contenido para comercios locales. Sus ingresos varían bastante de un mes a "
            .. "otro y mantiene el póker como una actividad de fin de semana.",
        profile_id = "maniac", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.08, bluff = 0.06, tilt = 0.06 },
    },
    {
        id = "ch_044", name = "Sarah Mitchell", nickname = "Sarah", age = 46,
        origin = "Melbourne, Australia",
        bio = "Exdirectora financiera de una empresa de telecomunicaciones. Redujo su jornada laboral a "
            .. "los cuarenta años y empezó a dedicar más tiempo al póker. Tiene experiencia en circuitos "
            .. "de torneos de Australia y Nueva Zelanda.",
        profile_id = "pro", difficulty = "normal",
        venues = { "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room" },
        tweaks = { call_down = -0.06, bluff = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_045", name = "Felix Hartmann", nickname = "Felix", age = 64,
        origin = "Hamburgo, Alemania",
        bio = "Ingeniero naval retirado. Durante sus últimos años de trabajo vivió en Singapur y "
            .. "conoció allí a varios jugadores habituales de cash.",
        profile_id = "trapper", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { vpip = -0.05, aggression = 0.04, bluff = -0.06, fold_to_pressure = 0.05 },
    },
    {
        id = "ch_046", name = "Julián Cáceres", nickname = "Julián", age = 31,
        origin = "Formosa, Argentina",
        bio = "Trabaja como desarrollador independiente. Durante dos años vivió principalmente del "
            .. "póker online, antes de aceptar un contrato estable de software.",
        profile_id = "pro", difficulty = "hard",
        venues = { "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room" },
        tweaks = { three_bet = 0.08, bluff = 0.07, tilt = -0.08 },
    },
    {
        id = "ch_047", name = "Monique Davis", nickname = "Monique", age = 51,
        origin = "Atlanta, Estados Unidos",
        bio = "Supervisa una sucursal bancaria. Aprendió a jugar con su exmarido y conservó la afición "
            .. "después de separarse.",
        profile_id = "station", difficulty = "normal", venues = { "fremont_room", "pacific_room", "kingsway_casino" },
        tweaks = { call_down = 0.12, vpip = 0.04, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_048", name = "Sergio Belmonte", nickname = "Sergio", age = 50,
        origin = "Valencia, España",
        bio = "Trabaja en planificación de rutas para una aerolínea. Ha participado en torneos de "
            .. "distintas ciudades europeas, generalmente aprovechando días libres.",
        profile_id = "rock", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "european_open" },
        tweaks = { cbet = -0.05, vpip = -0.03, tilt = -0.08 },
    },
    {
        id = "ch_049", name = "Daiana Peralta", nickname = "Dai", age = 33,
        origin = "Comodoro Rivadavia, Argentina",
        bio = "Trabaja por rotaciones en una empresa de servicios petroleros. Conoció el juego en los "
            .. "alojamientos del personal y empezó a asistir a torneos durante sus descansos.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_050", name = "Arthur Lim", nickname = "Arthur", age = 48,
        origin = "Auckland, Nueva Zelanda",
        bio = "Director de una empresa de instalaciones eléctricas. Jugaba en reuniones universitarias "
            .. "antes de que el póker se convirtiera en una afición habitual.",
        profile_id = "trapper", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { vpip = -0.04, aggression = 0.05, call_down = -0.06, tilt = -0.06 },
    },
    {
        id = "ch_051", name = "Gisela Funes", nickname = "Gise", age = 37,
        origin = "Santa Rosa, Argentina",
        bio = "Produce programas de radio y realiza trabajos de locución. Conoció a su actual grupo de "
            .. "jugadores mientras cubría un evento deportivo.",
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { bluff = 0.1, aggression = 0.04, call_down = 0.04 },
    },
    {
        id = "ch_052", name = "James Walker", nickname = "Jim", age = 57,
        origin = "Pittsburgh, Estados Unidos",
        bio = "Operario de una acería durante treinta años. Empezó a visitar salas de póker con un "
            .. "compañero que se jubiló antes que él.",
        profile_id = "station", difficulty = "easy", venues = { "central_club", "fremont_room" },
        tweaks = { call_down = 0.1, vpip = 0.04, aggression = -0.04 },
    },
    {
        id = "ch_053", name = "Octavio Lamas", nickname = "Octavio", age = 44,
        origin = "Bilbao, España",
        bio = "Socio de una asesoría laboral. Participa desde hace años en torneos locales y reserva "
            .. "parte de sus vacaciones para encuentros de mayor duración.",
        profile_id = "rock", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { cbet = 0.05, bluff = -0.05, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_054", name = "Ingrid Solheim", nickname = "Ingrid", age = 52,
        origin = "Bergen, Noruega",
        bio = "Trabaja en gestión de flotas para una naviera. Vivió varios años en Rotterdam y fue allí "
            .. "donde empezó a jugar presencialmente con regularidad.",
        profile_id = "rock", difficulty = "normal", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = -0.04, fold_to_pressure = 0.06, aggression = 0.04 },
    },
    {
        id = "ch_055", name = "Bautista Mena", nickname = "Bauti", age = 26,
        origin = "Guadalajara, México",
        bio = "Analista de operaciones en una empresa de comercio electrónico. Jugó durante la "
            .. "universidad y desde que empezó a trabajar participa en encuentros regionales.",
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { pfr = 0.05, bluff = 0.07, tilt = 0.06 },
    },
    {
        id = "ch_056", name = "Aníbal Roldán", nickname = "Aníbal", age = 60,
        origin = "Gualeguaychú, Argentina",
        bio = "Gestiona una estación de servicio familiar. Sus hijos ya se ocupan de buena parte de la "
            .. "operación y él dispone de más tiempo para viajar y jugar.",
        profile_id = "whale", difficulty = "easy", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { call_down = 0.08, vpip = 0.04, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_057", name = "Seo Tae-gyu", nickname = "Tae", age = 28,
        origin = "Busan, Corea del Sur",
        bio = "Trabajó como analista para una organización de esports antes de dedicarse al desarrollo "
            .. "de software. Lleva tres años jugando al póker online y empezó a competir presencialmente "
            .. "durante sus viajes a Filipinas.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { aggression = 0.05, three_bet = 0.07, tilt = 0.04 },
    },
    {
        id = "ch_058", name = "Matteo Ricci", nickname = "Matteo", age = 39,
        origin = "Turín, Italia",
        bio = "Exjugador profesional online. Dejó de depender del póker tras el nacimiento de su "
            .. "segundo hijo y ahora trabaja en el negocio familiar de repuestos.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room",
            "montecarlo_high_roller", "meridian_room",
        },
        tweaks = { three_bet = 0.05, cbet = 0.04, tilt = -0.1, bluff = 0.04 },
    },
    {
        id = "ch_059", name = "Hernando Villegas", nickname = "Hernando", age = 61,
        origin = "Bogotá, Colombia",
        bio = "Consultor de seguridad bancaria. Empezó a jugar en reuniones privadas durante sus años "
            .. "como empleado de una entidad financiera.",
        profile_id = "trapper", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = -0.07, fold_to_pressure = 0.06, bluff = -0.07 },
    },
    {
        id = "ch_060", name = "Soledad Ferreira", nickname = "Sole", age = 35,
        origin = "Salto, Uruguay",
        bio = "Gestiona una empresa de confección con dieciséis empleados. Lleva más de diez años "
            .. "jugando y aprovecha sus viajes a Montevideo para participar en torneos.",
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.03, bluff = 0.06, call_down = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_061", name = "Dmitri Vasiliev", nickname = "Dima", age = 47,
        origin = "Tallin, Estonia",
        bio = "Comercial de maquinaria agrícola para el mercado báltico. Conoció a otros jugadores "
            .. "durante ferias profesionales y mantiene contacto con ellos desde entonces.",
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, call_down = 0.09, tilt = -0.06 },
    },
    {
        id = "ch_062", name = "Aurelio Fuentes", nickname = "Aurelio", age = 46,
        origin = "Ciudad de México, México",
        bio = "Trabajó en ventas de publicidad hasta que empezó a dedicarse al póker a tiempo completo. "
            .. "Actualmente alterna períodos de juego con proyectos comerciales.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club",
        },
        tweaks = { vpip = -0.05, bluff = 0.04, tilt = -0.12, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_063", name = "Claudia Weiss", nickname = "Claudia", age = 49,
        origin = "Zúrich, Suiza",
        bio = "Veterinaria y socia de una clínica. Durante una excedencia de seis meses recorrió varias "
            .. "salas de cartas europeas; desde entonces juega con mayor regularidad.",
        profile_id = "tag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { call_down = -0.05, cbet = 0.06, tilt = -0.08 },
    },
    {
        id = "ch_064", name = "Tsubasa Mori", nickname = "Mori", age = 58,
        origin = "Osaka, Japón",
        bio = "Fue responsable de compras de un fabricante de componentes electrónicos. Vivió en Macao "
            .. "y Singapur durante distintos períodos de su carrera y allí se aficionó al póker.",
        profile_id = "trapper", difficulty = "hard",
        venues = { "kingsway_casino", "european_open", "riviera_club", "westbourne_private", "world_championship" },
        tweaks = { vpip = -0.06, bluff = -0.05, call_down = -0.05 },
    },
    {
        id = "ch_065", name = "Rafael Ocampo", nickname = "Rafa", age = 34,
        origin = "Cartagena, Colombia",
        bio = "Administrador de alojamientos turísticos. Aprendió a jugar durante una temporada de "
            .. "trabajo en Estados Unidos y mantiene amistades en el circuito colombiano.",
        profile_id = "tag", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { bluff = 0.08, three_bet = 0.05, cbet = 0.06 },
    },
    {
        id = "ch_066", name = "Dulce Sandoval", nickname = "Dulce", age = 58,
        origin = "Chihuahua, México",
        bio = "Es propietaria de varios lavaderos de autos. Empezó a jugar cuando sus hermanos la "
            .. "invitaron a un encuentro familiar en El Paso.",
        profile_id = "whale", difficulty = "easy", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.07 },
    },
    {
        id = "ch_067", name = "Daniel Cooper", nickname = "Dan", age = 67,
        origin = "Birmingham, Reino Unido",
        bio = "Profesor de matemáticas jubilado. Durante muchos años organizó torneos recreativos en su "
            .. "club local y ahora prefiere participar sin encargarse de la organización.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "fremont_room", "casino_championship", "pacific_room" },
        tweaks = { pfr = 0.03, fold_to_pressure = 0.05, aggression = -0.04 },
    },
    {
        id = "ch_068", name = "Nadia El Amrani", nickname = "Nadia", age = 36,
        origin = "Casablanca, Marruecos",
        bio = "Consultora independiente de estrategia comercial, radicada en París. Durante sus años de "
            .. "estudiante complementó sus ingresos jugando al póker online. Participa en varios torneos "
            .. "europeos al año.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller",
        },
        tweaks = { three_bet = 0.07, cbet = 0.06, bluff = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_069", name = "Lorenzo Bianchi", nickname = "Lorenzo", age = 70,
        origin = "Florencia, Italia",
        bio = "Vendió su participación en una empresa de suministros industriales. Juega desde los años "
            .. "noventa, aunque nunca ha intentado convertirlo en una profesión.",
        profile_id = "rock", difficulty = "normal",
        venues = { "kingsway_casino", "european_open", "riviera_club", "westbourne_private" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.06, call_down = 0.04 },
    },
    {
        id = "ch_070", name = "Dayana Ríos", nickname = "Dayana", age = 29,
        origin = "Maracaibo, Venezuela",
        bio = "Ingeniera de mantenimiento radicada en Panamá. Conoció el póker durante sus primeros "
            .. "años fuera de Venezuela y suele viajar con amigos a encuentros regionales.",
        profile_id = "tilter", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { aggression = 0.04, tilt = 0.1, three_bet = 0.06 },
    },
    {
        id = "ch_071", name = "Pieter van Dijk", nickname = "Pieter", age = 53,
        origin = "Róterdam, Países Bajos",
        bio = "Es socio de una empresa de intermediación de carga. Lleva años participando en partidas "
            .. "con clientes y conocidos del sector marítimo.",
        profile_id = "station", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, call_down = 0.08, tilt = -0.08 },
    },
    {
        id = "ch_072", name = "Isabel Montenegro", nickname = "Isa", age = 51,
        origin = "Valladolid, España",
        bio = "Abogada que dejó el sector público para abrir un estudio propio. Durante varios años "
            .. "compaginó su trabajo con torneos de póker de fin de semana.",
        profile_id = "tag", difficulty = "normal",
        venues = {
            "european_open", "riviera_club", "westbourne_private", "world_championship", "atlantic_room",
            "meridian_room",
        },
        tweaks = { bluff = 0.04, three_bet = 0.04, tilt = -0.1, cbet = 0.05 },
    },
    {
        id = "ch_073", name = "Gonzalo Pittaluga", nickname = "Gonza", age = 36,
        origin = "Punta del Este, Uruguay",
        bio = "Administra propiedades de alquiler turístico. Tiene bastante tiempo libre fuera de "
            .. "temporada y conoce a jugadores que regresan cada verano.",
        profile_id = "lag", difficulty = "normal", venues = { "kingsway_casino", "european_open", "riviera_club" },
        tweaks = { vpip = 0.05, pfr = 0.04, bluff = 0.07 },
    },
    {
        id = "ch_074", name = "Noemí Aguirre", nickname = "Noemí", age = 63,
        origin = "Cuenca, Ecuador",
        bio = "Fue gerente de una cooperativa de crédito. Empezó a jugar durante visitas a su hermana "
            .. "en Miami y continuó al regresar a Ecuador.",
        profile_id = "nit", difficulty = "normal", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = -0.05, call_down = -0.06, aggression = 0.03 },
    },
    {
        id = "ch_075", name = "Axel Lindqvist", nickname = "Axel", age = 41,
        origin = "Gotemburgo, Suecia",
        bio = "Ingeniero de automatización. Durante sus veinte años jugó online con frecuencia y hoy "
            .. "combina encuentros presenciales con su trabajo y su familia.",
        profile_id = "rock", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { tilt = -0.1, bluff = -0.03, three_bet = 0.04 },
    },
    {
        id = "ch_076", name = "Facundo Ledesma", nickname = "Facu", age = 40,
        origin = "Lincoln, Argentina",
        bio = "Administra una explotación agrícola junto con sus hermanos. Se incorporó a un grupo de "
            .. "jugadores durante un viaje a Punta del Este y sigue reuniéndose con ellos.",
        profile_id = "whale", difficulty = "easy",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.08, call_down = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_077", name = "Valeria Cortés", nickname = "Vale", age = 32,
        origin = "La Habana, Cuba",
        bio = "Fisioterapeuta radicada en Madrid. Aprendió a jugar con compañeros de piso y después se "
            .. "incorporó al circuito local de torneos.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "casino_championship", "pacific_room", "kingsway_casino" },
        tweaks = { vpip = 0.05, bluff = 0.07, tilt = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_078", name = "Cheng Wei-lin", nickname = "Wei", age = 43,
        origin = "Taipéi, Taiwán",
        bio = "Trabajó en desarrollo de hardware antes de abrir una consultora. Compitió online durante "
            .. "varios años y hoy participa en encuentros presenciales cuando viaja por Asia.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
            "pacific_super_high_roller",
        },
        tweaks = { three_bet = 0.06, cbet = 0.06, bluff = 0.04, tilt = -0.06 },
    },
    {
        id = "ch_079", name = "Leandro Almada", nickname = "Leandro", age = 54,
        origin = "Buenos Aires, Argentina",
        bio = "Vendió una constructora de la que había sido socio fundador. Lleva veinte años jugando "
            .. "al póker y tiene un grupo estable de conocidos con quienes comparte partidas privadas.",
        profile_id = "tag", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { three_bet = 0.04, bluff = -0.03, fold_to_pressure = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_080", name = "Chua Mei-ling", nickname = "Mei", age = 37,
        origin = "Singapur",
        bio = "Operó derivados financieros durante once años. Actualmente trabaja por cuenta propia y "
            .. "participa en partidas privadas durante sus viajes a Australia y Europa.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private",
        },
        tweaks = { cbet = 0.05, bluff = 0.04, tilt = -0.1 },
    },
    {
        id = "ch_081", name = "Esteban Carrasco", nickname = "Esteban", age = 66,
        origin = "Santiago, Chile",
        bio = "Exgerente de una compañía de seguros. Compitió durante décadas en bridge antes de "
            .. "dedicarse con mayor frecuencia al póker tras su retiro.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { call_down = -0.04, bluff = 0.03, tilt = -0.12 },
    },
    {
        id = "ch_082", name = "Camille Laurent", nickname = "Camille", age = 45,
        origin = "Lyon, Francia",
        bio = "Epidemióloga en un centro de investigación clínica. Se sostuvo parcialmente con el póker "
            .. "durante el doctorado y conserva amistades de aquella etapa.",
        profile_id = "tag", difficulty = "normal",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
            "pacific_high_limit", "mayfair_private",
        },
        tweaks = { pfr = 0.03, tilt = -0.1, cbet = -0.04 },
    },
    {
        id = "ch_083", name = "Robert Callahan", nickname = "Bobby C", age = 61,
        origin = "Las Vegas, Estados Unidos",
        bio = "Jugador profesional desde mediados de los noventa. Vivió el auge del póker televisado y "
            .. "la expansión del juego online. Durante buena parte de su carrera se especializó en "
            .. "partidas de cash. Actualmente juega menos horas y evita viajar.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { bluff = 0.05, call_down = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_084", name = "Gaspar Iturralde", nickname = "Gaspar", age = 58,
        origin = "Tandil, Argentina",
        bio = "Socio de una empresa de insumos agropecuarios. Entró en el círculo de partidas privadas "
            .. "a través de otros empresarios de la región.",
        profile_id = "whale", difficulty = "normal",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit" },
        tweaks = { vpip = 0.04, bluff = -0.04, tilt = 0.06 },
    },
    {
        id = "ch_085", name = "Aiko Tsuchiya", nickname = "Aiko", age = 29,
        origin = "Sapporo, Japón",
        bio = "Ilustradora independiente que vivió cuatro años en Melbourne. Durante esa etapa pasó de "
            .. "las partidas universitarias a competir regularmente en torneos presenciales.",
        profile_id = "tag", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
        },
        tweaks = { cbet = 0.06, bluff = 0.03, tilt = -0.07, pfr = 0.03 },
    },
    {
        id = "ch_086", name = "Joaquín Cifuentes", nickname = "Joaquín", age = 48,
        origin = "Viña del Mar, Chile",
        bio = "Trabajó en la gestión de salas de casino hasta los treinta y ocho años. Posteriormente "
            .. "abrió un negocio de hostelería y empezó a jugar con mayor frecuencia.",
        profile_id = "lag", difficulty = "normal",
        venues = {
            "westbourne_private", "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room",
        },
        tweaks = { bluff = 0.06, three_bet = 0.05, tilt = -0.08 },
    },
    {
        id = "ch_087", name = "Sofía Ballesteros", nickname = "Sofía", age = 34,
        origin = "Vitoria, España",
        bio = "Dejó un empleo en análisis de datos para dedicarse al póker durante tres años. Ahora "
            .. "trabaja a tiempo parcial y sigue jugando en varios circuitos europeos.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller", "mayfair_private", "peninsula_club",
        },
        tweaks = { bluff = 0.08, cbet = 0.05, tilt = -0.06 },
    },
    {
        id = "ch_088", name = "Viktor Szalai", nickname = "Viktor", age = 52,
        origin = "Budapest, Hungría",
        bio = "Fue propietario de dos restaurantes y vendió ambos negocios. Conoció el póker durante "
            .. "una estancia en Austria y dedica varios meses al año a viajar.",
        profile_id = "lag", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "pacific_super_high_roller",
        },
        tweaks = { aggression = 0.05, bluff = 0.06, call_down = 0.03 },
    },
    {
        id = "ch_089", name = "Rocío Altamirano", nickname = "Rocío", age = 27,
        origin = "Tres Arroyos, Argentina",
        bio = "Estudió veterinaria y trabaja en la empresa agropecuaria de su familia. Empezó a "
            .. "competir online a los veinte años y recientemente se incorporó a partidas presenciales "
            .. "de mayor nivel.",
        profile_id = "lag", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { three_bet = 0.07, bluff = 0.07, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_090", name = "Felipe Arriagada", nickname = "Felipe", age = 50,
        origin = "Concepción, Chile",
        bio = "Representa a fabricantes de equipamiento industrial en varios países. Empezó a jugar "
            .. "durante una residencia laboral en México y desde entonces conserva un grupo "
            .. "internacional de conocidos.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { bluff = 0.07, tilt = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_091", name = "Mauro Castelli", nickname = "Mauro", age = 44,
        origin = "Rafaela, Argentina",
        bio = "Dirige una fábrica de alimentos que fundó su padre. Juega principalmente con amigos del "
            .. "ámbito empresarial y rara vez participa en torneos públicos.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit" },
        tweaks = { vpip = 0.07, tilt = 0.12, three_bet = -0.04 },
    },
    {
        id = "ch_092", name = "Amara Okafor", nickname = "Amara", age = 35,
        origin = "Lagos, Nigeria",
        bio = "Cofundadora de una empresa de infraestructura de pagos con operaciones en África "
            .. "occidental. Reparte su tiempo entre Lagos y Londres. Juega al póker de forma recreativa "
            .. "desde hace ocho años y participa habitualmente en partidas privadas.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.06, tilt = -0.1, three_bet = 0.05 },
    },
    {
        id = "ch_093", name = "Ivan Petrović", nickname = "Ivan", age = 41,
        origin = "Belgrado, Serbia",
        bio = "Tiene una empresa de servicios para flotas comerciales. Empezó a jugar en un club de "
            .. "Budapest durante una expansión de su negocio a Hungría.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "meridian_room", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.05, bluff = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_094", name = "Candela Fassi", nickname = "Cande", age = 25,
        origin = "Posadas, Argentina",
        bio = "Forma parte de la segunda generación de una empresa familiar de distribución. Aprendió a "
            .. "jugar mientras estudiaba administración y frecuenta partidas organizadas por conocidos "
            .. "de la familia.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller", "mayfair_private",
            "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.04, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_095", name = "Santiago Valdivieso", nickname = "Santi", age = 38,
        origin = "Lima, Perú",
        bio = "Vendió su participación en una cadena de restaurantes. Durante los dos años siguientes "
            .. "se dedicó casi exclusivamente al póker y hoy invierte en pequeños negocios de "
            .. "hostelería.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { bluff = 0.04, vpip = -0.05, tilt = -0.06, three_bet = 0.06 },
    },
    {
        id = "ch_096", name = "Gunnar Berg", nickname = "Gunnar", age = 69,
        origin = "Reikiavik, Islandia",
        bio = "Fue socio de una firma de ingeniería geotécnica. Comenzó a jugar durante estancias "
            .. "prolongadas en Estados Unidos y sigue visitando allí a antiguos colegas.",
        profile_id = "nit", difficulty = "hard",
        venues = {
            "world_championship", "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller",
            "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.06, bluff = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_097", name = "Luz Aramburu", nickname = "Luz", age = 78,
        origin = "San Sebastián, España",
        bio = "Administró una empresa familiar de transporte durante treinta años. Tras venderla, "
            .. "empezó a viajar con su hermana y retomó una afición a las cartas que había abandonado de "
            .. "joven.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = -0.04, call_down = -0.05, fold_to_pressure = 0.06 },
    },
    {
        id = "ch_098", name = "Karim Haddad", nickname = "Karim", age = 55,
        origin = "Beirut, Líbano",
        bio = "Comerciante de equipamiento médico radicado en Londres. Juega desde sus años "
            .. "universitarios y frecuenta reuniones privadas con un grupo de amigos de distintas "
            .. "profesiones.",
        profile_id = "trapper", difficulty = "hard",
        venues = {
            "world_championship", "atlantic_room", "montecarlo_high_roller", "meridian_room", "pacific_high_limit",
            "mayfair_private",
        },
        tweaks = { vpip = -0.05, bluff = -0.05, tilt = -0.1 },
    },
    {
        id = "ch_099", name = "Pablo Andrade", nickname = "Pablo", age = 47,
        origin = "São Paulo, Brasil",
        bio = "Abogado laboralista y socio de un estudio mediano. Durante años jugó torneos de fin de "
            .. "semana, pero hoy prefiere encuentros privados que puede compatibilizar con sus "
            .. "obligaciones.",
        profile_id = "rock", difficulty = "normal",
        venues = { "european_open", "westbourne_private", "world_championship", "atlantic_room", "meridian_room" },
        tweaks = { fold_to_pressure = 0.06, call_down = -0.06, aggression = 0.04 },
    },
    {
        id = "ch_100", name = "Beltrán Aguinaga", nickname = "Beltrán", age = 62,
        origin = "Pamplona, España",
        bio = "Se retiró de la gestión diaria de una empresa de embalajes. Conoció el póker a través de "
            .. "un amigo de la universidad y suele jugar durante sus estancias en Madrid y Londres.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "montecarlo_high_roller", "pacific_high_limit", "pacific_super_high_roller", "mayfair_private",
            "peninsula_club", "harbour_room",
        },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.05 },
    },
}

return characters
