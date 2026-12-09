local characters = {
    {
        id = "ch_001", name = "Hugo Pereyra", nickname = "El Contador", age = 71, origin = "Rosario, Argentina",
        bio = "Fue contador de una cooperativa agraria y todavía anota cada gasto, hasta el café, en hojas "
            .. "cuadriculadas. "
            .. "Camina por la costanera de Rosario con el diario bajo el brazo.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { vpip = -0.02, bluff = -0.05, fold_to_pressure = 0.08 },
    },
    {
        id = "ch_002", name = "Marcelo Ibáñez", nickname = "Camión", age = 52, origin = "Resistencia, Argentina",
        bio = "Maneja un camión de verduras entre Resistencia y Rosario y duerme en la cabina, con el termo al "
            .. "lado. "
            .. "En el tablero pegó las fotos de los exámenes aprobados de su hija.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { call_down = 0.1, vpip = 0.05, aggression = -0.05 },
    },
    {
        id = "ch_003", name = "Brenda Salvatierra", nickname = "La Pastelera", age = 34, origin = "Salta, Argentina",
        bio = "Tiene una pastelería en Salta y llega al bar después de cerrar, con una caja de alfajores todavía "
            .. "tibios. "
            .. "Reparte todos menos el de dulce de cayote, que es suyo.",
        profile_id = "station", difficulty = "easy",
        venues = { "home_game", "westbury_arms", "central_club", "sunday_deepstack" },
        tweaks = { vpip = 0.08, call_down = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_004", name = "Tomás Linares", nickname = "Cripto", age = 19, origin = "Córdoba, Argentina",
        bio = "Cursa el primer año de ingeniería en Córdoba y tiene un tatuaje de bitcoin que se hizo a los "
            .. "dieciocho. "
            .. "Le explica la blockchain a cualquiera que se quede quieto dos minutos.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms", "sunday_deepstack" },
        tweaks = { bluff = 0.1, tilt = 0.1, vpip = 0.05, aggression = 0.05 },
    },
    {
        id = "ch_005", name = "Gustavo Piñeiro", nickname = "El Gallego", age = 58, origin = "Vigo, España",
        bio = "Pescaba merluza en Vigo y ahora arma barcos dentro de botellas los domingos. "
            .. "Tiene cuarenta y siete en una vitrina, y cada uno lleva el nombre de un compañero de cubierta.",
        profile_id = "rock", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = -0.04, aggression = -0.08, bluff = -0.05 },
    },
    {
        id = "ch_006", name = "Olga Kowalczyk", nickname = "La Polaca", age = 66, origin = "Gdansk, Polonia",
        bio = "Llegó en un barco de carga en 1989 y trabajó veinte años en una lavandería industrial. "
            .. "Todavía cuenta el vuelto en polaco y en voz baja, para no perder la costumbre.",
        profile_id = "nit", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { fold_to_pressure = 0.1, bluff = -0.1, call_down = -0.08 },
    },
    {
        id = "ch_007", name = "Martín Bustos", nickname = "Turbo", age = 27, origin = "Mar del Plata, Argentina",
        bio = "Entrega pedidos en moto por Mar del Plata y usa el casco para guardar las llaves, el celular y un "
            .. "sándwich. "
            .. "El apodo viene de una moto que ya vendió y todavía extraña.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.07, pfr = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_008", name = "Marina Ledesma", nickname = "Tijeras", age = 41, origin = "Neuquén, Argentina",
        bio = "Tiene una peluquería en Neuquén desde hace diez años y se sabe la vida de medio barrio. "
            .. "Lleva las tijeras en la cartera, por si a alguien se le nota el flequillo largo.",
        profile_id = "lag", difficulty = "easy",
        venues = { "home_game", "westbury_arms", "central_club", "sunday_deepstack" },
        tweaks = { bluff = 0.05, cbet = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_009", name = "Eusebio Choque", nickname = "Don Chebo", age = 63, origin = "Humahuaca, Argentina",
        bio = "Pasó media vida en una cantera de Jujuy y ahora cría llamas en las afueras de Humahuaca. "
            .. "Baja a la ciudad una vez por mes a vender lana y vuelve con una radio nueva.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, aggression = -0.06, tilt = -0.05 },
    },
    {
        id = "ch_010", name = "Patricio Lobos", nickname = "El Profe", age = 45, origin = "Valdivia, Chile",
        bio = "Da clases de literatura en un liceo de Valdivia y corrige las pruebas con lapicera verde. "
            .. "Sus alumnos le regalaron una tiza dorada que lleva colgada del llavero.",
        profile_id = "tag", difficulty = "easy",
        venues = { "home_game", "westbury_arms", "central_club", "sunday_deepstack" },
        tweaks = { vpip = -0.03, aggression = -0.05, bluff = -0.05 },
    },
    {
        id = "ch_011", name = "Ximena Tapia", nickname = "Chicle", age = 29, origin = "Temuco, Chile",
        bio = "Es community manager de una radio de Temuco y mastica chicle de menta desde los quince. "
            .. "Pega los envoltorios en un cuaderno que ya pasa de los trescientos.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, call_down = 0.1, aggression = -0.05 },
    },
    {
        id = "ch_012", name = "Damián Rojas", nickname = "La Mecha", age = 36, origin = "Quilmes, Argentina",
        bio = "Es electricista en Quilmes y tiene el carnet del club desde los cuatro años. "
            .. "Siempre lleva un cable de repuesto en el bolsillo, por si a alguien se le apaga el celular.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "westbury_arms", "central_club", "fremont_room", "sunday_deepstack" },
        tweaks = { tilt = 0.15, three_bet = 0.08, aggression = 0.05 },
    },
    {
        id = "ch_013", name = "Alberto Fontana", nickname = "Don Beto", age = 77, origin = "Montevideo, Uruguay",
        bio = "Fue relojero en la Ciudad Vieja de Montevideo y lleva el reloj de bolsillo que heredó de su padre. "
            .. "A las seis de la mañana ya está tomando mate en la rambla.",
        profile_id = "rock", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { vpip = -0.05, pfr = -0.04, aggression = -0.05, tilt = -0.05 },
    },
    {
        id = "ch_014", name = "Camila Arce", nickname = "Cometa", age = 25, origin = "Bahía Blanca, Argentina",
        bio = "Estudia diseño gráfico en Bahía Blanca y paga el alquiler con trabajos de ilustración. "
            .. "El apodo viene de un cometa que dibujó en primer año y que ya está en tres remeras.",
        profile_id = "lag", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { pfr = 0.05, bluff = 0.08, tilt = 0.1 },
    },
    {
        id = "ch_015", name = "Raúl Maidana", nickname = "Anzuelo", age = 49, origin = "Corrientes, Argentina",
        bio = "Pesca dorados en el Paraná y los vende los sábados en un puesto de Corrientes. "
            .. "Fabrica sus propios anzuelos con alambre y un martillito, y los regala a los chicos del muelle.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { call_down = 0.1, fold_to_pressure = -0.08, vpip = 0.04 },
    },
    {
        id = "ch_016", name = "Flavia Giménez", nickname = "Tormenta", age = 31, origin = "Paraná, Argentina",
        bio = "Es enfermera de guardia en un hospital de Paraná y sale a las seis de la mañana. "
            .. "Vino al bar con el uniforme porque no llegó a cambiarse, y ya se volvió costumbre.",
        profile_id = "tilter", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.06, tilt = 0.08, bluff = 0.06 },
    },
    {
        id = "ch_017", name = "Lucas Brandão", nickname = "El Gaúcho", age = 38, origin = "Porto Alegre, Brasil",
        bio = "Creció en una estancia del sur de Rio Grande do Sul y hoy vende carne en un mercado de Porto Alegre. "
            .. "Prepara el chimarrão a las seis y lo comparte con quien pase.",
        profile_id = "tag", difficulty = "easy", venues = { "westbury_arms", "central_club", "sunday_deepstack" },
        tweaks = { fold_to_pressure = 0.08, three_bet = -0.04, cbet = 0.05 },
    },
    {
        id = "ch_018", name = "Beatriz Oyarzún", nickname = "Tía Bea", age = 61, origin = "Punta Arenas, Chile",
        bio = "Vino de Punta Arenas a visitar a su hijo, se quedó, y ahora hace empanadas de centolla para toda la "
            .. "cuadra. "
            .. "Le dicen Tía Bea hasta el cartero y el hijo del cartero.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.07, fold_to_pressure = -0.1, aggression = -0.04 },
    },
    {
        id = "ch_019", name = "Joaquín Villalba", nickname = "Spoiler", age = 28,
        origin = "San Miguel de Tucumán, Argentina",
        bio = "Es guionista en una productora de Tucumán y no puede ver una serie sin contar el final en voz alta. "
            .. "Tres amigos dejaron de hablarle por una temporada final.",
        profile_id = "lag", difficulty = "normal",
        venues = { "westbury_arms", "central_club", "fremont_room", "sunday_deepstack" },
        tweaks = { bluff = 0.08, three_bet = 0.06, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_020", name = "Néstor Cabrera", nickname = "El Botones", age = 68, origin = "Madrid, España",
        bio = "Fue botones de un hotel de la Gran Vía durante cuarenta años y guarda el gorro rojo en un cajón. "
            .. "Conoce el nombre de cada taxista de Madrid y también el de sus perros.",
        profile_id = "rock", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = -0.05, bluff = -0.07, tilt = -0.08 },
    },
    {
        id = "ch_021", name = "Cristian Maldonado", nickname = "Remís", age = 44, origin = "Villa Mercedes, Argentina",
        bio = "Maneja un remís por la ruta de San Luis y lleva la radio puesta aunque nadie la escuche. "
            .. "Sabe quién se casó, quién se mudó y quién se peleó en cada pueblo del camino.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms", "central_club" },
        tweaks = { call_down = 0.12, fold_to_pressure = -0.1 },
    },
    {
        id = "ch_022", name = "Yamila Sosa", nickname = "La Bengala", age = 23, origin = "La Plata, Argentina",
        bio = "Estudia periodismo en La Plata y escribe los titulares del diario de la facultad, siempre en "
            .. "mayúsculas. "
            .. "Va a la cancha de Estudiantes con una bengala de utilería en la mochila.",
        profile_id = "maniac", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { aggression = 0.06, vpip = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_023", name = "Felipe Aranda", nickname = "Metrónomo", age = 33, origin = "Santiago, Chile",
        bio = "Es arquitecto en Santiago y lleva la regla de su estudio en el bolsillo desde la facultad. "
            .. "Toca el piano los domingos, con un metrónomo de madera sobre la tapa.",
        profile_id = "tag", difficulty = "normal",
        venues = { "westbury_arms", "central_club", "fremont_room", "sunday_deepstack", "casino_championship" },
        tweaks = { cbet = 0.08, bluff = -0.04, aggression = -0.03 },
    },
    {
        id = "ch_024", name = "Dante Moyano", nickname = "El Cantante", age = 39, origin = "Mendoza, Argentina",
        bio = "Canta tangos en casamientos de Mendoza y tiene un traje brillante que ya vio doscientas pistas de "
            .. "baile. "
            .. "Antes de cada bolero le pregunta a la novia cómo se llamó su primer amor.",
        profile_id = "tilter", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.04, bluff = 0.05, tilt = 0.1 },
    },
    {
        id = "ch_025", name = "Silvia Carrizo", nickname = "La Directora", age = 56, origin = "San Juan, Argentina",
        bio = "Fue directora de una escuela primaria de San Juan durante treinta años y todavía reconoce la letra "
            .. "de sus exalumnos. "
            .. "Se jubiló con una campana de bronce que tiene en el living.",
        profile_id = "nit", difficulty = "normal", venues = { "westbury_arms", "central_club", "sunday_deepstack" },
        tweaks = { vpip = -0.02, call_down = -0.05, fold_to_pressure = 0.1 },
    },
    {
        id = "ch_026", name = "Kevin Dunleavy", nickname = "Kev", age = 35, origin = "Cleveland, Estados Unidos",
        bio = "Mecánico de Cleveland que se mudó detrás de una novia que ya no está. "
            .. "Le quedó un perro llamado Dawg, que viaja con él en la camioneta y espera en la puerta.",
        profile_id = "station", difficulty = "easy", venues = { "home_game", "westbury_arms" },
        tweaks = { vpip = 0.07, call_down = 0.08, tilt = 0.06 },
    },
    {
        id = "ch_027", name = "Ignacio Salcedo", nickname = "El Notario", age = 47, origin = "Córdoba, Argentina",
        bio = "Es escribano en Córdoba y firma con la lapicera de su abuelo, también escribano. "
            .. "Colecciona sellos de lacre y tiene uno con la inicial de cada nieto.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "central_club", "fremont_room", "sunday_deepstack", "casino_championship" },
        tweaks = { aggression = -0.06, cbet = -0.05, call_down = 0.05 },
    },
    {
        id = "ch_028", name = "Rosa Delgado", nickname = "Tamal", age = 69, origin = "Oaxaca, México",
        bio = "Vende tamales de mole en un mercado de Oaxaca desde los quince años. "
            .. "Trae uno envuelto en su hoja, todavía caliente, para algún compañero de mesa.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { call_down = 0.1, vpip = 0.06, aggression = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_029", name = "Anselmo Rivarola", nickname = "Sargento", age = 62, origin = "Asunción, Paraguay",
        bio = "Pasó treinta años en un cuartel de Asunción y todavía se levanta a las cinco, aunque no tenga a "
            .. "quién despertar. "
            .. "Cultiva tomates en el patio y les habla como a reclutas.",
        profile_id = "rock", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.05, aggression = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_030", name = "Lucía Capuano", nickname = "La Fiscal", age = 38, origin = "Nápoles, Italia",
        bio = "Es fiscal en Nápoles y tiene la costumbre de hacer preguntas que nadie le pidió. "
            .. "Los domingos cocina para once personas, y siempre sobra un plato para el vecino.",
        profile_id = "lag", difficulty = "normal",
        venues = { "central_club", "fremont_room", "pacific_room", "sunday_deepstack", "casino_championship" },
        tweaks = { aggression = 0.06, bluff = 0.07, cbet = 0.07 },
    },
    {
        id = "ch_031", name = "Bruno Salgado", nickname = "Tsunami", age = 30, origin = "Valparaíso, Chile",
        bio = "Da clases de surf en Valparaíso y llega con el pelo mojado y la tabla todavía en el auto. "
            .. "El apodo viene de la única ola grande que dice haber tomado, en Pichilemu.",
        profile_id = "maniac", difficulty = "normal", venues = { "central_club", "fremont_room", "sunday_deepstack" },
        tweaks = { vpip = 0.06, pfr = 0.07, tilt = 0.1 },
    },
    {
        id = "ch_032", name = "Ramona Quiroga", nickname = "Doña Ramona", age = 74,
        origin = "Tafí del Valle, Argentina",
        bio = "Teje ponchos en un telar de Tafí del Valle y tiene once nietos, cada uno con el suyo en un color "
            .. "distinto. "
            .. "Lleva las agujas a la partida, por si el rato se alarga.",
        profile_id = "trapper", difficulty = "hard",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { aggression = -0.05, call_down = 0.04, tilt = -0.12 },
    },
    {
        id = "ch_033", name = "Ezequiel Zalazar", nickname = "Siesta", age = 26,
        origin = "Santiago del Estero, Argentina",
        bio = "Trabaja de sereno en una fábrica de Santiago del Estero y duerme por tramos de tres horas. "
            .. "Su abuela dice que se perdió media vida, y él contesta que la otra mitad la soñó.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.06, call_down = 0.08, aggression = -0.07 },
    },
    {
        id = "ch_034", name = "Mirta Olivera", nickname = "La Bibliotecaria", age = 59, origin = "Salto, Uruguay",
        bio = "Trabaja en la biblioteca municipal de Salto desde hace treinta años y sabe cada estante de memoria. "
            .. "Lee policiales en el ómnibus y presta los libros con una ficha a mano.",
        profile_id = "rock", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.08, bluff = -0.08 },
    },
    {
        id = "ch_035", name = "Matías Orsi", nickname = "Torre", age = 32, origin = "Rosario, Argentina",
        bio = "Dejó el ajedrez a los diecisiete y hoy vende seguros de auto en Rosario. "
            .. "Todavía lleva en la mochila el tablero magnético de su abuelo, al que le falta una torre.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "central_club", "fremont_room", "sunday_deepstack", "casino_championship" },
        tweaks = { cbet = 0.05, fold_to_pressure = -0.04, tilt = 0.12 },
    },
    {
        id = "ch_036", name = "Jung Ha-rin", nickname = "Compilador", age = 35, origin = "Seúl, Corea del Sur",
        bio = "Llegó por un contrato de dos años en una empresa de software y se quedó. "
            .. "Los viernes prepara kimchi en una olla enorme y se lo reparte a los compañeros de oficina.",
        profile_id = "tag", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "casino_championship", "european_open" },
        tweaks = { cbet = 0.06, tilt = -0.06, fold_to_pressure = -0.03 },
    },
    {
        id = "ch_037", name = "Walter Ferrandis", nickname = "El Remate", age = 55, origin = "Azul, Argentina",
        bio = "Es rematador de hacienda en Azul y tiene la voz ronca de tanto cantar precios. "
            .. "El martillo de madera lo heredó de su padre, y no se lo presta ni a los amigos.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "central_club", "fremont_room", "casino_championship" },
        tweaks = { aggression = 0.06, three_bet = 0.1, tilt = 0.06 },
    },
    {
        id = "ch_038", name = "Priya Raghunathan", nickname = "Libreta", age = 40, origin = "Chennai, India",
        bio = "Llegó de Chennai hace tres años como ingeniera de puentes y anota en una libreta cada palabra nueva "
            .. "en español. "
            .. "Pregunta qué significa, y la respuesta también va a la libreta.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { bluff = -0.05, cbet = 0.05, call_down = 0.05 },
    },
    {
        id = "ch_039", name = "Ernesto Valdés", nickname = "El Farero", age = 73, origin = "Ushuaia, Argentina",
        bio = "Fue farero en el canal de Beagle durante veinte años y todavía se despierta a medianoche a mirar el "
            .. "mar. "
            .. "Colecciona mapas de naufragios y tiene el de Ushuaia enmarcado en el baño.",
        profile_id = "nit", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = -0.02, pfr = -0.03, tilt = -0.1 },
    },
    {
        id = "ch_040", name = "Carolina Seabra", nickname = "Sal Gruesa", age = 42, origin = "Lisboa, Portugal",
        bio = "Tiene un restaurante de pescado en Lisboa y trae la sal gruesa de las salinas de Alcochete. "
            .. "Su abuela le enseñó a asar sardinas, y todavía le corrige la sal por teléfono.",
        profile_id = "tag", difficulty = "easy", venues = { "central_club", "fremont_room" },
        tweaks = { pfr = 0.04, cbet = 0.1, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_041", name = "Andrés Ferreyra", nickname = "Zorro", age = 29, origin = "Catamarca, Argentina",
        bio = "Vende vinos de altura en Catamarca y corre maratones de montaña los domingos. "
            .. "El apodo viene de una zorra que lo siguió dos kilómetros en una carrera.",
        profile_id = "lag", difficulty = "normal",
        venues = { "central_club", "fremont_room", "pacific_room", "sunday_deepstack", "casino_championship" },
        tweaks = { bluff = 0.08, three_bet = 0.05, call_down = -0.05 },
    },
    {
        id = "ch_042", name = "Ciro Romano", nickname = "El Panadero", age = 54, origin = "Palermo, Italia",
        bio = "Amasa desde las tres de la mañana en su panadería de Palermo y llega al bar con harina en las cejas. "
            .. "Reparte pan de sésamo entre los vecinos de la cuadra.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.05, call_down = 0.1, tilt = 0.04 },
    },
    {
        id = "ch_043", name = "Camilo Arboleda", nickname = "Salsero", age = 27, origin = "Medellín, Colombia",
        bio = "Da clases de salsa en una academia de Medellín y llega con camisa floreada y los zapatos de baile en "
            .. "la mochila. "
            .. "Dice que baila hasta con la escoba, y ya lo vieron.",
        profile_id = "maniac", difficulty = "easy", venues = { "westbury_arms", "central_club" },
        tweaks = { vpip = 0.08, bluff = 0.06, tilt = 0.06 },
    },
    {
        id = "ch_044", name = "Anabela Costa", nickname = "La Auditora", age = 46, origin = "Buenos Aires, Argentina",
        bio = "Revisa balances de empresas medianas en Buenos Aires y colecciona facturas viejas de bares porteños. "
            .. "Las tiene enmarcadas en el pasillo, ordenadas por año.",
        profile_id = "tag", difficulty = "hard",
        venues = { "fremont_room", "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { call_down = -0.06, bluff = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_045", name = "Felix Hartmann", nickname = "Herr Felix", age = 64, origin = "Hamburgo, Alemania",
        bio = "Fue ingeniero naval en un astillero de Hamburgo hasta jubilarse. "
            .. "Toca el órgano en una iglesia de su barrio los domingos y reconoce cada grúa del puerto por el "
            .. "ruido.",
        profile_id = "rock", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { vpip = -0.05, aggression = 0.04, bluff = -0.06, fold_to_pressure = 0.05 },
    },
    {
        id = "ch_046", name = "Julián Cáceres", nickname = "El Mudo", age = 31, origin = "Formosa, Argentina",
        bio = "Es guardaparque en un humedal de Formosa y reconoce unas ochenta aves por el canto. "
            .. "Baja al pueblo cada quince días, a cargar víveres y escuchar cumbia.",
        profile_id = "lag", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { three_bet = 0.08, bluff = 0.07, tilt = -0.08 },
    },
    {
        id = "ch_047", name = "Marlene Duarte", nickname = "La Verdulera", age = 51, origin = "Goya, Argentina",
        bio = "Atiende una verdulería en Goya desde hace veintidós años y sabe de memoria quién compra qué. "
            .. "Siempre pone una naranja de regalo en la bolsa, aunque lo niegue.",
        profile_id = "station", difficulty = "normal", venues = { "westbury_arms", "central_club", "fremont_room" },
        tweaks = { call_down = 0.12, vpip = 0.04, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_048", name = "Sergio Belmonte", nickname = "Radar", age = 50, origin = "Valencia, España",
        bio = "Es controlador aéreo en el aeropuerto de Valencia y adivina de dónde viene cada piloto por el "
            .. "acento. "
            .. "Los domingos prepara la paella de la familia, con leña de naranjo.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { cbet = -0.05, vpip = -0.03, tilt = -0.08 },
    },
    {
        id = "ch_049", name = "Daiana Peralta", nickname = "Turno", age = 33,
        origin = "Comodoro Rivadavia, Argentina",
        bio = "Alterna catorce días en una plataforma petrolera con catorce de descanso en Comodoro Rivadavia. "
            .. "En los descansos restaura una Gilera de 1972 en el garaje de su padre.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { vpip = 0.05, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_050", name = "Wilfredo Ccama", nickname = "Altura", age = 48, origin = "Cusco, Perú",
        bio = "Es guía de montaña en Cusco y subió el Ausangate más de cuarenta veces. "
            .. "Cada noviembre baja al valle a ayudar con la cosecha de maíz en el pueblo de su madre.",
        profile_id = "rock", difficulty = "normal", venues = { "central_club", "fremont_room" },
        tweaks = { vpip = -0.04, aggression = 0.05, call_down = -0.06, tilt = -0.06 },
    },
    {
        id = "ch_051", name = "Gisela Funes", nickname = "La Locutora", age = 37, origin = "Santa Rosa, Argentina",
        bio = "Conduce el noticiero de la mañana en una radio de Santa Rosa y tiene la voz más conocida de La "
            .. "Pampa. "
            .. "En el supermercado le piden el pronóstico mientras pesa las naranjas.",
        profile_id = "lag", difficulty = "normal", venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { bluff = 0.1, aggression = 0.04, call_down = 0.04 },
    },
    {
        id = "ch_052", name = "Ariel Chávez", nickname = "Guarda", age = 57, origin = "Moreno, Argentina",
        bio = "Es guarda en la línea Sarmiento desde 1992 y sabe el nombre de cada estación, incluidas las que "
            .. "cerraron. "
            .. "Lleva un silbato que ya no suena y no piensa cambiarlo.",
        profile_id = "station", difficulty = "easy", venues = { "westbury_arms", "central_club", "fremont_room" },
        tweaks = { call_down = 0.1, vpip = 0.04, aggression = -0.04 },
    },
    {
        id = "ch_053", name = "Octavio Lamas", nickname = "Candado", age = 44, origin = "Bilbao, España",
        bio = "Tiene una ferretería en Bilbao y cierra a las ocho en punto, con un candado de bronce que nunca "
            .. "presta. "
            .. "Colecciona llaves sin cerradura, cada una con su historia en una etiqueta.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { three_bet = -0.03, cbet = -0.04, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_054", name = "Ingrid Solheim", nickname = "La Capitana", age = 52, origin = "Bergen, Noruega",
        bio = "Capitanea el ferry que cruza el fiordo cuatro veces por día y baja al sur dos veces por año a ver a "
            .. "viejos amigos. "
            .. "Siempre trae pan de cardamomo de una panadería de Bergen.",
        profile_id = "rock", difficulty = "normal", venues = { "pacific_room", "kingsway_casino" },
        tweaks = { vpip = -0.04, fold_to_pressure = 0.06, aggression = 0.04 },
    },
    {
        id = "ch_055", name = "Bautista Mena", nickname = "Relámpago", age = 26, origin = "Guadalajara, México",
        bio = "Estudió economía en Guadalajara y dejó la tesis a medias para abrir un puesto de tacos de birria. "
            .. "Su madre todavía le pregunta cuándo piensa entregarla.",
        profile_id = "lag", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { pfr = 0.05, bluff = 0.07, tilt = 0.06 },
    },
    {
        id = "ch_056", name = "Aníbal Roldán", nickname = "Surtidor", age = 60, origin = "Gualeguaychú, Argentina",
        bio = "Tiene una estación de servicio en Gualeguaychú y guarda la caja chica en una lata de aceite más "
            .. "vieja que su hijo. "
            .. "En carnaval convierte el playón en un puesto de choripanes.",
        profile_id = "whale", difficulty = "easy",
        venues = { "fremont_room", "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { vpip = 0.04, aggression = -0.04, call_down = 0.08 },
    },
    {
        id = "ch_057", name = "Seo Tae-gyu", nickname = "Reflejos", age = 28, origin = "Busan, Corea del Sur",
        bio = "Compitió en videojuegos hasta los veintisiete y hoy trabaja en una tienda de bicicletas de Busan. "
            .. "Guarda en una vitrina del living el teclado con el que se retiró.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { aggression = 0.05, three_bet = 0.07, tilt = 0.04 },
    },
    {
        id = "ch_058", name = "Mateo Gianotti", nickname = "Copiloto", age = 39, origin = "Turín, Italia",
        bio = "Fue copiloto de rally en el Piamonte y todavía dicta las curvas en voz alta cuando viaja de "
            .. "acompañante. "
            .. "Vende repuestos de autos antiguos, y su perro va siempre atrás.",
        profile_id = "pro", difficulty = "normal",
        venues = {
            "riviera_club", "westbourne_private", "atlantic_room", "european_open", "world_championship",
            "montecarlo_high_roller",
        },
        tweaks = { three_bet = 0.05, cbet = 0.04, tilt = -0.1, bluff = 0.04 },
    },
    {
        id = "ch_059", name = "Hernando Villegas", nickname = "Cerrojo", age = 61, origin = "Bogotá, Colombia",
        bio = "Fue guardia de la bóveda de un banco de Bogotá treinta años y colecciona cerraduras antiguas. "
            .. "Su nieta de seis ya abrió la mitad con una horquilla, y él finge no saberlo.",
        profile_id = "nit", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { vpip = -0.02, bluff = -0.07, fold_to_pressure = 0.06 },
    },
    {
        id = "ch_060", name = "Soledad Ferreira", nickname = "Truco", age = 35, origin = "Salto, Uruguay",
        bio = "Tiene un taller de costura en Salto y arregla los trajes de medio pueblo. "
            .. "Los jueves las vecinas vienen a su casa a jugar al truco, y ella las espera con tortas fritas.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { bluff = 0.06, cbet = -0.04, tilt = -0.08 },
    },
    {
        id = "ch_061", name = "Dimitri Vasiliev", nickname = "Cosechadora", age = 47, origin = "Tallin, Estonia",
        bio = "Vende cosechadoras en campos de todo el Báltico y viaja con un catálogo de precios que ya perdió las "
            .. "tapas. "
            .. "Cada noche su hija de ocho años lo llama por video desde la cocina.",
        profile_id = "whale", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "european_open", "world_championship" },
        tweaks = { vpip = 0.05, call_down = 0.09, tilt = -0.06 },
    },
    {
        id = "ch_062", name = "Aurelio Fuentes", nickname = "Pirotecnia", age = 46, origin = "Tultepec, México",
        bio = "Fabrica cohetes en un taller de Tultepec, igual que su padre y su abuelo. "
            .. "Los domingos mira los castillos de las fiestas patronales y le pone nota a cada uno.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "european_open", "world_championship" },
        tweaks = { vpip = -0.05, bluff = 0.04, tilt = -0.12, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_063", name = "Claudia Weiss", nickname = "Herradura", age = 49, origin = "Zúrich, Suiza",
        bio = "Es veterinaria de caballos en las afueras de Zúrich y llega con botas que todavía huelen a establo. "
            .. "Guarda en el baúl una herradura de cada caballo que atendió.",
        profile_id = "tag", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { call_down = -0.05, cbet = 0.06, tilt = -0.08 },
    },
    {
        id = "ch_064", name = "Tsubasa Mori", nickname = "Garza", age = 58, origin = "Osaka, Japón",
        bio = "Enseña ikebana en Osaka y usa la misma tijera desde hace treinta años. "
            .. "Llega siempre con una rama distinta en el bolsillo del saco, y se la deja a quien la mire.",
        profile_id = "nit", difficulty = "normal", venues = { "kingsway_casino", "riviera_club", "european_open" },
        tweaks = { vpip = -0.02, bluff = -0.05, call_down = -0.05 },
    },
    {
        id = "ch_065", name = "Rafael Ocampo", nickname = "Bandera", age = 34, origin = "Cartagena, Colombia",
        bio = "Es guía turístico en Cartagena de Indias y conoce la historia de cada piedra de la muralla. "
            .. "Los viernes toca las maracas en un grupo de champeta.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { three_bet = 0.04, bluff = 0.05, tilt = 0.1 },
    },
    {
        id = "ch_066", name = "Dulce Sandoval", nickname = "Espuma", age = 58, origin = "Chihuahua, México",
        bio = "Tiene cuatro lavaderos de autos en Chihuahua y empezó con un balde y una esponja. "
            .. "Todavía lava ella misma el coche de su madre cada sábado, con jabón de coco.",
        profile_id = "whale", difficulty = "easy",
        venues = { "pacific_room", "kingsway_casino", "riviera_club", "casino_championship", "european_open" },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.07 },
    },
    {
        id = "ch_067", name = "Teodoro Vidal", nickname = "Don Teo", age = 67, origin = "Sevilla, España",
        bio = "Fue camarero en una taberna de Triana toda la vida y ahora cuida los geranios del patio. "
            .. "Su ritual es la misma silla y el mismo vaso de vino, cinco noches por semana.",
        profile_id = "tag", difficulty = "normal", venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { pfr = 0.03, fold_to_pressure = 0.05, aggression = -0.04 },
    },
    {
        id = "ch_068", name = "Nadia El Amrani", nickname = "Políglota", age = 36, origin = "Casablanca, Marruecos",
        bio = "Traduce contratos entre cuatro idiomas y una vez soñó en un quinto que no identifica. "
            .. "Su abuela le habla en amazigh por teléfono desde Casablanca, y ella contesta como puede.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "riviera_club", "westbourne_private", "atlantic_room", "meridian_room", "european_open",
            "world_championship", "montecarlo_high_roller",
        },
        tweaks = { three_bet = 0.07, cbet = 0.06, bluff = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_069", name = "Lorenzo Quintana", nickname = "Mármol", age = 70, origin = "Carrara, Italia",
        bio = "Sacó bloques de las canteras de Carrara durante cuarenta años, hasta que el polvo lo bajó de la "
            .. "montaña. "
            .. "Hoy talla una cabeza de mármol por mes y se la regala a un vecino.",
        profile_id = "rock", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.06, call_down = 0.04 },
    },
    {
        id = "ch_070", name = "Dayana Ríos", nickname = "Gavilán", age = 29, origin = "Maracaibo, Venezuela",
        bio = "Creció en una casa sobre pilotes del lago de Maracaibo y hoy es mecánica de lanchas. "
            .. "Los rayos del Catatumbo le parecen tan normales como la lluvia a cualquiera.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { aggression = 0.04, tilt = 0.1, three_bet = 0.06 },
    },
    {
        id = "ch_071", name = "Pieter van Dijk", nickname = "Queso", age = 53, origin = "Róterdam, Países Bajos",
        bio = "Vende quesos en un puesto del puerto de Róterdam que no tiene cartel, y aun así la cola llega a la "
            .. "esquina. "
            .. "Corta cada porción con un alambre que fue de su abuelo.",
        profile_id = "station", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { vpip = 0.05, call_down = 0.08, tilt = -0.08 },
    },
    {
        id = "ch_072", name = "Isabel Montenegro", nickname = "La Concejal", age = 51, origin = "Valladolid, España",
        bio = "Fue concejal de urbanismo en Valladolid y todavía la paran en la calle para hablarle de baches. "
            .. "Hoy da clases de oratoria, y su hermano la sigue llamando señora concejal.",
        profile_id = "tag", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { bluff = 0.04, three_bet = 0.04, tilt = -0.1, cbet = 0.05 },
    },
    {
        id = "ch_073", name = "Gonzalo Pittaluga", nickname = "Guardavidas", age = 36,
        origin = "Punta del Este, Uruguay",
        bio = "Pasa el verano mirando el mar desde una torre y el invierno sirviendo tragos en el puerto de Punta "
            .. "del Este. "
            .. "Colecciona lo que el mar devuelve, y tiene una pecera llena de llaves.",
        profile_id = "lag", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship" },
        tweaks = { vpip = 0.05, pfr = 0.04, bluff = 0.07 },
    },
    {
        id = "ch_074", name = "Noemí Aguirre", nickname = "Lupa", age = 63, origin = "Cuenca, Ecuador",
        bio = "Fue joyera en Cuenca durante treinta y cinco años y todavía lleva una lupa colgada del cuello. "
            .. "Teje sombreros de paja toquilla para sus nietos, uno por cumpleaños.",
        profile_id = "rock", difficulty = "normal",
        venues = { "fremont_room", "pacific_room", "casino_championship" },
        tweaks = { vpip = -0.05, call_down = -0.06, aggression = 0.03 },
    },
    {
        id = "ch_075", name = "Axel Lindqvist", nickname = "Ascensor", age = 41, origin = "Gotemburgo, Suecia",
        bio = "Instala y repara ascensores en Gotemburgo y se sabe los pozos de todos los edificios de su calle. "
            .. "Cada primavera pinta su bote de remos, aunque lo usa solo dos veces.",
        profile_id = "tag", difficulty = "normal", venues = { "pacific_room", "kingsway_casino", "european_open" },
        tweaks = { tilt = -0.1, bluff = -0.03, three_bet = 0.04 },
    },
    {
        id = "ch_076", name = "Facundo Ledesma", nickname = "Estanciero", age = 40, origin = "Lincoln, Argentina",
        bio = "Recorre su estancia de mil hectáreas en Lincoln en una camioneta sin una puerta. "
            .. "Cría caballos criollos y bautiza a cada potrillo con el nombre de un cantante de folklore.",
        profile_id = "whale", difficulty = "easy",
        venues = { "kingsway_casino", "riviera_club", "casino_championship", "european_open" },
        tweaks = { vpip = 0.08, call_down = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_077", name = "Valeria Cortés", nickname = "Trapecio", age = 32, origin = "La Habana, Cuba",
        bio = "Fue trapecista en un circo de La Habana hasta que una lesión de hombro la bajó de la carpa. "
            .. "Ahora enseña acrobacia a chicos del Vedado y se cuelga de las barras del parque.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "pacific_room", "kingsway_casino", "casino_championship", "european_open" },
        tweaks = { vpip = 0.05, bluff = 0.07, tilt = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_078", name = "Cheng Wei-lin", nickname = "Cadena", age = 43, origin = "Taipéi, Taiwán",
        bio = "Arregla bicicletas en un taller de Taipéi y cuelga en la pared la cadena de cada una que no pudo "
            .. "salvar. "
            .. "Los domingos pedalea hasta la montaña con su hijo.",
        profile_id = "lag", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { three_bet = 0.06, cbet = 0.06, bluff = 0.04, tilt = -0.06 },
    },
    {
        id = "ch_079", name = "Leandro Almada", nickname = "El Constructor", age = 54,
        origin = "Buenos Aires, Argentina",
        bio = "Dirigió una constructora hasta que la vendió, y ahora levanta en el fondo de su casa una pared de "
            .. "ladrillos que nunca termina. "
            .. "Dice que el día que la termine se jubila de verdad.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "riviera_club", "westbourne_private", "atlantic_room", "meridian_room", "european_open",
            "world_championship", "montecarlo_high_roller",
        },
        tweaks = { three_bet = 0.04, bluff = -0.03, fold_to_pressure = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_080", name = "Chua Mei-ling", nickname = "Futuros", age = 37, origin = "Singapur",
        bio = "Fue operadora de futuros en Singapur durante once años y se mudó para estar cerca de su hermana. "
            .. "Tiene un bonsái por cada empresa que le tocó seguir, todos con nombre propio.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship",
            "montecarlo_high_roller", "pacific_super_high_roller",
        },
        tweaks = { cbet = 0.05, bluff = 0.04, tilt = -0.1 },
    },
    {
        id = "ch_081", name = "Esteban Carrasco", nickname = "Bridge", age = 66, origin = "Santiago, Chile",
        bio = "Fue profesor de historia en un colegio de Santiago y recita de memoria las fechas de la Guerra del "
            .. "Pacífico. "
            .. "Su apodo viene del club de bridge donde pasó los jueves de media vida.",
        profile_id = "trapper", difficulty = "hard",
        venues = { "riviera_club", "westbourne_private", "atlantic_room", "european_open", "world_championship" },
        tweaks = { aggression = -0.05, bluff = 0.03, tilt = -0.12 },
    },
    {
        id = "ch_082", name = "Camille Laurent", nickname = "Varianza", age = 45, origin = "Lyon, Francia",
        bio = "Es epidemióloga en Lyon y la televisión regional la llama cada vez que hay un brote de gripe. "
            .. "Los domingos cocina quenelles para sus cuatro hermanos.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "riviera_club", "westbourne_private", "atlantic_room", "meridian_room", "world_championship",
            "montecarlo_high_roller",
        },
        tweaks = { pfr = 0.03, tilt = -0.1, cbet = -0.04 },
    },
    {
        id = "ch_083", name = "Marcos Lobo", nickname = "Viejo Lobo", age = 61, origin = "Las Vegas, Estados Unidos",
        bio = "Manejó un taxi en Las Vegas durante veinte años y conoce cada atajo de Fremont Street. "
            .. "Guarda llaveros de hoteles que ya fueron demolidos, y los cuelga en el espejo.",
        profile_id = "pro", difficulty = "hard",
        venues = { "riviera_club", "westbourne_private", "atlantic_room", "european_open", "world_championship" },
        tweaks = { bluff = 0.05, call_down = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_084", name = "Gaspar Iturralde", nickname = "El Intendente", age = 58, origin = "Tandil, Argentina",
        bio = "Fue intendente de un pueblo bonaerense durante ocho años y todavía lo saludan con apretones de manos "
            .. "larguísimos. "
            .. "Hoy tiene un campo de soja y una colección de tractores.",
        profile_id = "tag", difficulty = "normal",
        venues = { "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship" },
        tweaks = { vpip = 0.04, bluff = -0.04, tilt = 0.06 },
    },
    {
        id = "ch_085", name = "Aiko Tsuchiya", nickname = "Shogi", age = 29, origin = "Sapporo, Japón",
        bio = "Es ilustradora en una editorial de Sapporo y dibuja en el tren con un lápiz de punta fina. "
            .. "Su gato se llama Rey, por un tablero de shogi que heredó de su abuelo.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship",
            "montecarlo_high_roller", "pacific_super_high_roller",
        },
        tweaks = { cbet = 0.06, bluff = 0.03, tilt = -0.07, pfr = 0.03 },
    },
    {
        id = "ch_086", name = "Joaquín Cifuentes", nickname = "Crupier", age = 48, origin = "Viña del Mar, Chile",
        bio = "Fue crupier veinte años en el casino de Viña del Mar y ahora sirve el desayuno en un hotel frente a "
            .. "la playa. "
            .. "Todavía reparte las servilletas con un giro de muñeca.",
        profile_id = "trapper", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { three_bet = 0.03, cbet = -0.05, tilt = -0.08 },
    },
    {
        id = "ch_087", name = "Sofía Ballesteros", nickname = "Envido", age = 34, origin = "Vitoria, España",
        bio = "Trabaja en una quesería de Vitoria y los domingos va a la sociedad gastronómica donde su abuelo le "
            .. "enseñó el mus. "
            .. "Es la única mujer de la mesa larga, y ya nadie lo comenta.",
        profile_id = "lag", difficulty = "normal",
        venues = { "kingsway_casino", "riviera_club", "westbourne_private", "european_open" },
        tweaks = { bluff = 0.08, cbet = 0.05, tilt = -0.06 },
    },
    {
        id = "ch_088", name = "Viktor Szalai", nickname = "Acordeón", age = 52, origin = "Budapest, Hungría",
        bio = "Toca el acordeón en un restaurante de Budapest y cierra cada noche con la misma polca. "
            .. "Su auto es tan viejo que los vecinos lo reconocen por el ruido del escape.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { aggression = 0.05, call_down = 0.03, tilt = 0.1 },
    },
    {
        id = "ch_089", name = "Rocío Altamirano", nickname = "Feria", age = 27, origin = "Tres Arroyos, Argentina",
        bio = "Hija de ganaderos de Tres Arroyos, estudia veterinaria y acompaña a su padre a las ferias de "
            .. "hacienda. "
            .. "Conoce a cada vaca del campo por el nombre y les canta al ordeñarlas.",
        profile_id = "lag", difficulty = "normal",
        venues = { "riviera_club", "westbourne_private", "atlantic_room", "world_championship" },
        tweaks = { three_bet = 0.07, bluff = 0.07, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_090", name = "Felipe Arriagada", nickname = "El Cónsul", age = 50, origin = "Concepción, Chile",
        bio = "Fue cónsul adjunto en tres países y volvió a Concepción con un baúl lleno de platos de cada uno. "
            .. "Usa uno por semana en la mesa y cuenta de dónde vino.",
        profile_id = "whale", difficulty = "normal",
        venues = { "riviera_club", "westbourne_private", "european_open", "world_championship" },
        tweaks = { vpip = 0.04, bluff = -0.04, call_down = 0.05 },
    },
    {
        id = "ch_091", name = "Mauro Castelli", nickname = "Golosina", age = 44, origin = "Rafaela, Argentina",
        bio = "Es dueño de una fábrica de caramelos en Rafaela y pasó la infancia en el depósito, entre bolsas de "
            .. "azúcar. "
            .. "Lleva siempre un puñado de caramelos de anís en el bolsillo.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "world_championship", "montecarlo_high_roller",
        },
        tweaks = { vpip = 0.07, call_down = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_092", name = "Amara Okafor", nickname = "Torbellino", age = 35, origin = "Lagos, Nigeria",
        bio = "Fundó una empresa de pagos digitales en Lagos y duerme cuatro horas por noche desde entonces. "
            .. "Su madre le manda un audio todos los días para recordarle que coma.",
        profile_id = "maniac", difficulty = "hard",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship",
            "montecarlo_high_roller", "pacific_super_high_roller",
        },
        tweaks = { vpip = -0.06, tilt = -0.1, three_bet = 0.05 },
    },
    {
        id = "ch_093", name = "Iván Petrović", nickname = "Fortuna", age = 41, origin = "Belgrado, Serbia",
        bio = "Tiene tres talleres mecánicos en Belgrado y toma un café turco en cada uno antes del mediodía. "
            .. "En la pared del primero cuelga la foto de un Zastava que reparó su padre en 1983.",
        profile_id = "maniac", difficulty = "normal",
        venues = { "riviera_club", "westbourne_private", "european_open" },
        tweaks = { vpip = 0.05, bluff = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_094", name = "Candela Fassi", nickname = "Yerba", age = 25, origin = "Posadas, Argentina",
        bio = "Heredó de su abuelo una pequeña yerbatera cerca de Posadas y la maneja con tres primos. "
            .. "Los fines de semana sale a remar en el Paraná con un termo y una radio.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "world_championship", "montecarlo_high_roller",
        },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = 0.06 },
    },
    {
        id = "ch_095", name = "Santiago Valdivieso", nickname = "Limón", age = 38, origin = "Lima, Perú",
        bio = "Fue dueño de un restaurante de ceviche en Lima diez años y hoy da clases de cocina a turistas en la "
            .. "casa de su madre. "
            .. "Jura que el secreto es el limón y no acepta cambiarlo.",
        profile_id = "tilter", difficulty = "normal",
        venues = { "westbourne_private", "atlantic_room", "world_championship", "montecarlo_high_roller" },
        tweaks = { vpip = -0.04, three_bet = 0.05, tilt = 0.06 },
    },
    {
        id = "ch_096", name = "Gunnar Berg", nickname = "Granito", age = 69, origin = "Reikiavik, Islandia",
        bio = "Midió volcanes en Islandia durante cuarenta años y ahora cuida ovejas cerca de Reikiavik. "
            .. "Guarda en la ventana un granito que encontró en un glaciar y que le dio el apodo.",
        profile_id = "nit", difficulty = "hard",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "world_championship" },
        tweaks = { vpip = -0.02, bluff = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_097", name = "Luz Aramburu", nickname = "La Viuda", age = 78, origin = "San Sebastián, España",
        bio = "Heredó de su marido una flota de pesqueros y la costumbre de saludar a cada barco que entra al "
            .. "puerto. "
            .. "Los domingos cocina marmitako para los jubilados del muelle.",
        profile_id = "rock", difficulty = "normal",
        venues = { "atlantic_room", "meridian_room", "world_championship" },
        tweaks = { vpip = -0.04, call_down = -0.05, fold_to_pressure = 0.06 },
    },
    {
        id = "ch_098", name = "Karim Haddad", nickname = "Tasador", age = 55, origin = "Beirut, Líbano",
        bio = "Es tasador de antigüedades en Beirut y reconoce una falsificación a tres metros. "
            .. "Su mujer dice que nunca le regaló nada que él no hubiera tasado antes.",
        profile_id = "nit", difficulty = "hard",
        venues = {
            "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship", "montecarlo_high_roller",
        },
        tweaks = { vpip = -0.02, bluff = -0.05, tilt = -0.1 },
    },
    {
        id = "ch_099", name = "Pablo Andrade", nickname = "Honorarios", age = 47, origin = "São Paulo, Brasil",
        bio = "Es abogado laboralista en São Paulo y factura por hora, incluso el rato que pasa mirando el reloj. "
            .. "En su oficina cuelga la foto de su primer pago, una gallina.",
        profile_id = "tag", difficulty = "normal",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "european_open", "world_championship" },
        tweaks = { fold_to_pressure = 0.06, call_down = -0.06, aggression = 0.04 },
    },
    {
        id = "ch_100", name = "Beltrán Aguinaga", nickname = "Mecenas", age = 62, origin = "Pamplona, España",
        bio = "Es coleccionista de arte en Pamplona y financia becas para pintores jóvenes. "
            .. "Tiene tantos cuadros que cuelga uno en la cocina y otro en el baño.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship",
            "montecarlo_high_roller",
        },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.05 },
    },
    {
        id = "ch_101", name = "Ravi Menon", nickname = "Actuario", age = 34, origin = "Bangalore, India",
        bio = "Dejó una carrera de actuario en Bangalore y hoy viaja con un solo bolso y tres pasaportes. "
            .. "Colecciona tazas de té de cada ciudad y se las manda a su madre por correo.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "meridian_room", "pacific_high_limit", "mayfair_private", "peninsula_club", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { three_bet = 0.04, cbet = -0.03, tilt = -0.1 },
    },
    {
        id = "ch_102", name = "Sunniva Haugland", nickname = "Aurora", age = 26, origin = "Tromsø, Noruega",
        bio = "Fue guía de auroras boreales en Tromsø hasta los veinticuatro y todavía duerme con las cortinas "
            .. "abiertas. Lleva un termo de aluminio abollado que era de su abuelo.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { bluff = 0.05, call_down = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_103", name = "Kenta Morioka", nickname = "Fieltro", age = 41, origin = "Nagoya, Japón",
        bio = "Restaura pianos de cola en un taller de Nagoya y afina el suyo cada lunes. En un estante guarda un "
            .. "martillo de fieltro de cada instrumento que salvó.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "atlantic_room", "meridian_room", "pacific_high_limit", "mayfair_private", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { pfr = 0.03, cbet = 0.05, tilt = -0.08 },
    },
    {
        id = "ch_104", name = "Zodwa Ndlovu", nickname = "Cartógrafa",
        age = 44, origin = "Johannesburgo, Sudáfrica",
        bio = "Dibuja mapas de minas abandonadas para una consultora de Johannesburgo y los firma con el nombre de "
            .. "su abuelo. En su oficina hay una pared de rocas con etiqueta.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "meridian_room", "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room",
            "montecarlo_high_roller", "pacific_super_high_roller", "world_championship",
        },
        tweaks = { three_bet = 0.05, fold_to_pressure = -0.03, tilt = -0.1 },
    },
    {
        id = "ch_105", name = "Giorgi Beridze", nickname = "Vasija", age = 52, origin = "Tiflis, Georgia",
        bio = "Hace vino en vasijas de barro enterradas, como su bisabuelo, en una bodega a las afueras de Tiflis. "
            .. "Brinda con un cuerno de cabra y no deja que nadie le sirva.",
        profile_id = "pro", difficulty = "hard",
        venues = {
            "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { aggression = 0.04, bluff = 0.04, tilt = -0.06 },
    },
    {
        id = "ch_106", name = "Bao Tran", nickname = "Unicornio", age = 27, origin = "Ciudad Ho Chi Minh, Vietnam",
        bio = "Vendió su aplicación de reparto a los veintiséis y desayuna todos los días en el puesto de "
            .. "fideos donde la ideó. Su departamento tiene tres cocinas y ninguna se usa.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { vpip = 0.07, call_down = 0.07, tilt = 0.05 },
    },
    {
        id = "ch_107", name = "Tarek Basma", nickname = "Alfombras", age = 39, origin = "Ammán, Jordania",
        bio = "Desarrolla oficinas en Ammán y firma los planos con una estilográfica que no cambió en veinte "
            .. "años. Colecciona alfombras de seda y no deja que nadie las pise con zapatos.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller",
        },
        tweaks = { vpip = 0.05, aggression = -0.05, call_down = 0.09 },
    },
    {
        id = "ch_108", name = "Hanna Reinholt", nickname = "Heredera", age = 22, origin = "Múnich, Alemania",
        bio = "Heredó una cervecería de Múnich y estudia cerámica en un taller sin calefacción. Va a la "
            .. "facultad en un tractor de 1958 que su abuelo le dejó en el testamento.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller",
        },
        tweaks = { vpip = 0.08, pfr = 0.03, tilt = 0.08 },
    },
    {
        id = "ch_109", name = "Kwabena Mensah", nickname = "Cacao", age = 58, origin = "Acra, Ghana",
        bio = "Exporta cacao desde Acra y regala a cada visita una barra envuelta a mano. Cada diciembre paga la "
            .. "fiesta de todo el barrio, con parrillas sobre la vereda.",
        profile_id = "whale", difficulty = "normal",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { vpip = 0.04, call_down = 0.1, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_110", name = "Thibault Marchessault", nickname = "Anfitrión",
        age = 63, origin = "Montreal, Canadá",
        bio = "Alquila el último piso de un edificio de ladrillo en Montreal y solo abre la puerta a los de su "
            .. "lista. Toca el violonchelo para los vecinos todos los martes.",
        profile_id = "trapper", difficulty = "hard",
        venues = {
            "westbourne_private", "atlantic_room", "meridian_room", "pacific_high_limit", "montecarlo_high_roller",
            "world_championship",
        },
        tweaks = { aggression = -0.05, call_down = 0.05, tilt = -0.1 },
    },
    {
        id = "ch_111", name = "Anahit Sargsyan", nickname = "Duduk", age = 57, origin = "Ereván, Armenia",
        bio = "Dirige un conservatorio en Ereván y recibe a ocho invitados cada viernes en su casa. Su gato duerme "
            .. "sobre la partitura del primer violín.",
        profile_id = "trapper", difficulty = "normal",
        venues = {
            "atlantic_room", "meridian_room", "pacific_high_limit", "montecarlo_high_roller", "world_championship",
        },
        tweaks = { three_bet = -0.03, bluff = 0.04, cbet = -0.06 },
    },
    {
        id = "ch_112", name = "Ngaio Parata", nickname = "Amarra", age = 49, origin = "Auckland, Nueva Zelanda",
        bio = "Tiene una flota de veleros de alquiler en Auckland y vive en el más viejo, amarrado al fondo del "
            .. "puerto. Hornea pan con una masa madre de nueve años que tiene nombre propio.",
        profile_id = "trapper", difficulty = "hard",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller", "world_championship",
        },
        tweaks = { aggression = -0.07, fold_to_pressure = -0.04, tilt = -0.1 },
    },
    {
        id = "ch_113", name = "Cosmin Dragomir", nickname = "Biblioteca", age = 71, origin = "Sinaia, Rumania",
        bio = "Vive en un palacete de Sinaia con veinte mil libros que cataloga a mano, uno por tarde. Lee en una "
            .. "silla de mimbre que restauró él mismo.",
        profile_id = "trapper", difficulty = "hard",
        venues = {
            "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller",
        },
        tweaks = { bluff = -0.04, cbet = -0.05, call_down = 0.06 },
    },
    {
        id = "ch_114", name = "Arlo Prendergast", nickname = "Ostra", age = 67, origin = "Hobart, Australia",
        bio = "Cría ostras en una bahía de Tasmania y las despacha en cajas de telgopor atadas con hilo. Cada "
            .. "invierno sube al techo a pintar la chimenea, aunque ya no hace falta.",
        profile_id = "nit", difficulty = "hard",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "world_championship" },
        tweaks = { vpip = -0.02, fold_to_pressure = 0.06, tilt = -0.1 },
    },
    {
        id = "ch_115", name = "Dorota Wieczorek", nickname = "Vitral", age = 73, origin = "Cracovia, Polonia",
        bio = "Restauró vitrales de iglesias en Cracovia durante cuarenta años y ahora pinta cristales de colores "
            .. "para su balcón. Guarda un vidrio roto de cada obra en un cajón con llave.",
        profile_id = "nit", difficulty = "normal",
        venues = {
            "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship", "montecarlo_high_roller",
        },
        tweaks = { pfr = -0.03, bluff = -0.06, call_down = -0.04 },
    },
    {
        id = "ch_116", name = "Ibrahim Konaté", nickname = "Farmacia", age = 64, origin = "Dakar, Senegal",
        bio = "Fundó una cadena de farmacias en Dakar y todavía atiende el mostrador del primer local los "
            .. "sábados. Usa los mismos anteojos desde 1998 y le da vergüenza cambiarlos.",
        profile_id = "nit", difficulty = "hard",
        venues = {
            "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "pacific_super_high_roller",
        },
        tweaks = { vpip = -0.02, three_bet = -0.02, fold_to_pressure = 0.07 },
    },
    {
        id = "ch_117", name = "Declan Fairweather", nickname = "Turbina", age = 45, origin = "Vancouver, Canadá",
        bio = "Diseña turbinas hidroeléctricas y camina cuarenta cuadras al trabajo aunque llueva. Su casa de "
            .. "madera tiene una sauna que armó con las puertas de un granero viejo.",
        profile_id = "nit", difficulty = "hard",
        venues = {
            "atlantic_room", "meridian_room", "pacific_high_limit", "world_championship", "montecarlo_high_roller",
        },
        tweaks = { vpip = -0.02, cbet = 0.05, tilt = -0.08 },
    },
    {
        id = "ch_118", name = "Selin Aksoy", nickname = "Mosaico", age = 37, origin = "Estambul, Turquía",
        bio = "Es arquitecta restauradora en Estambul y camina sobre andamios con zapatos de suela fina. Guarda "
            .. "azulejos rotos de cada obra para armar un mosaico en la azotea.",
        profile_id = "tag", difficulty = "hard",
        venues = {
            "pacific_high_limit", "mayfair_private", "peninsula_club", "harbour_room", "montecarlo_high_roller",
            "world_championship",
        },
        tweaks = { three_bet = 0.03, cbet = 0.06, tilt = -0.08 },
    },
    {
        id = "ch_119", name = "Wanjiru Kamau", nickname = "Aloe", age = 33, origin = "Nairobi, Kenia",
        bio = "Pilota avionetas de safari desde Nairobi y aterriza en pistas de tierra con vacas al costado. Lleva "
            .. "en la cabina una planta de aloe que riega con el agua del termo.",
        profile_id = "tag", difficulty = "hard",
        venues = {
            "meridian_room", "pacific_high_limit", "mayfair_private", "peninsula_club", "montecarlo_high_roller",
            "world_championship",
        },
        tweaks = { pfr = 0.03, bluff = 0.05, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_120", name = "Silas Whitcombe", nickname = "Alambique", age = 75, origin = "Edimburgo, Escocia",
        bio = "Fue maestro de una destilería escocesa durante cincuenta años y todavía huele cada vaso antes de "
            .. "beber. Vive en una casa de piedra con goteras que se niega a arreglar.",
        profile_id = "rock", difficulty = "normal",
        venues = { "westbourne_private", "atlantic_room", "meridian_room", "world_championship" },
        tweaks = { vpip = -0.04, aggression = -0.05, tilt = -0.1 },
    },
}

return characters
