local characters = {
    {
        id = "ch_001", name = "Hugo Pereyra", nickname = "El Contador", age = 71, origin = "Rosario, Argentina",
        bio = "Contador jubilado que todavía anota cada gasto en una libreta, fichas incluidas. "
            .. "Solo entra con pares altos y tira todo lo demás sin pestañear.",
        profile_id = "rock", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = -0.06, fold_to_pressure = 0.08, bluff = -0.05 },
    },
    {
        id = "ch_002", name = "Marcelo Ibáñez", nickname = "Camión", age = 52, origin = "Resistencia, Argentina",
        bio = "Maneja un camión entre Resistencia y Rosario y juega en las paradas, con el termo al lado. "
            .. "Paga hasta el river porque quiere ver qué tenía el otro.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { call_down = 0.1, vpip = 0.05, aggression = -0.05 },
    },
    {
        id = "ch_003", name = "Brenda Salvatierra", nickname = "La Pastelera", age = 34, origin = "Salta, Argentina",
        bio = "Tiene una pastelería en Salta y llega al bar después de cerrar, con una caja de alfajores. "
            .. "Juega la mano que le gusta, sea cual sea, y celebra cada flop como un regalo.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.08, call_down = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_004", name = "Tomás Linares", nickname = "Cripto", age = 19, origin = "Córdoba, Argentina",
        bio = "Vendió unas monedas digitales en el pico y cree que eso lo convierte en un genio. "
            .. "Va all-in con cualquier cosa y después le echa la culpa al mazo.",
        profile_id = "maniac", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { bluff = 0.1, tilt = 0.1, vpip = 0.05, aggression = 0.05 },
    },
    {
        id = "ch_005", name = "Gustavo Piñeiro", nickname = "El Gallego", age = 58, origin = "Vigo, España",
        bio = "Pescaba merluza en Vigo y ahora arma barcos dentro de botellas los domingos. "
            .. "Espera las cartas como esperaba el viento, y cuando entra apuesta poco para no espantar a nadie.",
        profile_id = "rock", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = -0.04, aggression = -0.08, bluff = -0.05 },
    },
    {
        id = "ch_006", name = "Olga Kowalczyk", nickname = "La Polaca", age = 66, origin = "Gdansk, Polonia",
        bio = "Llegó en un barco de carga en 1989 y todavía cuenta los centavos del vuelto. "
            .. "Nunca blufea y nunca paga una apuesta grande sin tener al menos doble par.",
        profile_id = "rock", difficulty = "easy", venues = { "bar" },
        tweaks = { fold_to_pressure = 0.1, bluff = -0.1, call_down = -0.08 },
    },
    {
        id = "ch_007", name = "Martín Bustos", nickname = "Turbo", age = 27, origin = "Mar del Plata, Argentina",
        bio = "Entrega pedidos en moto y juega entre uno y otro con el casco puesto. "
            .. "Sube todas las manos como si el semáforo ya estuviera en verde.",
        profile_id = "maniac", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.07, pfr = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_008", name = "Marina Ledesma", nickname = "Tijeras", age = 41, origin = "Neuquén, Argentina",
        bio = "Después de diez años escuchando secretos con una toalla al hombro, lee a la mesa mejor que nadie. "
            .. "Sube mucho y farolea con gracia, aunque se le nota cuando se aburre.",
        profile_id = "lag", difficulty = "easy", venues = { "bar" },
        tweaks = { bluff = 0.05, cbet = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_009", name = "Eusebio Choque", nickname = "Don Chebo", age = 63, origin = "Humahuaca, Argentina",
        bio = "Trabajó cuarenta años en una cantera de Jujuy y juega despacio, con la mano sobre el vaso. "
            .. "Paga para ver y casi nunca se arrepiente, aunque haya perdido.",
        profile_id = "station", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { call_down = 0.1, aggression = -0.06, tilt = -0.05 },
    },
    {
        id = "ch_010", name = "Patricio Lobos", nickname = "El Profe", age = 45, origin = "Valdivia, Chile",
        bio = "Calcula las probabilidades en voz alta, con una tiza imaginaria, y a veces se equivoca en la cuenta. "
            .. "Juega pocas manos y las apuesta siempre igual, así que cualquiera lo lee.",
        profile_id = "tag", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = -0.03, aggression = -0.05, bluff = -0.05 },
    },
    {
        id = "ch_011", name = "Ximena Tapia", nickname = "Chicle", age = 29, origin = "Temuco, Chile",
        bio = "Mastica chicle de menta y mira el celular, así que casi nunca sabe cuánto hay en el pozo. "
            .. "Paga todo lo que le tiran y se sorprende cuando pierde.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.06, call_down = 0.1, aggression = -0.05 },
    },
    {
        id = "ch_012", name = "Damián Rojas", nickname = "La Mecha", age = 36, origin = "Quilmes, Argentina",
        bio = "Una vez rompió un vaso contra la barra porque le pagaron un farol. "
            .. "Si le suben vuelve a subir, y después de un pozo grande perdido no se apaga en toda la noche.",
        profile_id = "maniac", difficulty = "normal", venues = { "bar", "club" },
        tweaks = { tilt = 0.15, three_bet = 0.08, aggression = 0.05 },
    },
    {
        id = "ch_013", name = "Alberto Fontana", nickname = "Don Beto", age = 77, origin = "Montevideo, Uruguay",
        bio = "Se acuesta a las diez y se va del bar a las nueve y media, con el reloj de bolsillo en la mano. "
            .. "Apuesta con la lentitud de quien repara un mecanismo, y casi siempre tiene la mano.",
        profile_id = "rock", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { vpip = -0.05, pfr = -0.04, aggression = -0.05, tilt = -0.05 },
    },
    {
        id = "ch_014", name = "Camila Arce", nickname = "Cometa", age = 25, origin = "Bahía Blanca, Argentina",
        bio = "Estudia diseño y paga la facultad con lo que gana jugando, o eso dice. "
            .. "Es rápida y agresiva, pero si alguien le paga un farol juega peor el resto de la noche.",
        profile_id = "lag", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { pfr = 0.05, bluff = 0.08, tilt = 0.1 },
    },
    {
        id = "ch_015", name = "Raúl Maidana", nickname = "Anzuelo", age = 49, origin = "Corrientes, Argentina",
        bio = "Pesca dorados en el Paraná y espera que algo pique, igual que en la mesa. "
            .. "Se queda en cada mano hasta el final, porque nunca se sabe.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { call_down = 0.1, fold_to_pressure = -0.08, vpip = 0.04 },
    },
    {
        id = "ch_016", name = "Flavia Giménez", nickname = "Tormenta", age = 31, origin = "Paraná, Argentina",
        bio = "Sale de la guardia a las seis y viene directo al bar, con el uniforme todavía puesto. "
            .. "Después de doce horas de calma obligada, apuesta fuerte y sin mirar las cartas.",
        profile_id = "maniac", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.06, tilt = 0.08, bluff = 0.06 },
    },
    {
        id = "ch_017", name = "Lucas Brandão", nickname = "El Gaúcho", age = 38, origin = "Porto Alegre, Brasil",
        bio = "Aprendió a jugar en una estancia, con una baraja gastada y sin apuestas grandes. "
            .. "Defiende sus manos, pero se queda sin plan cuando le suben dos veces.",
        profile_id = "tag", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { fold_to_pressure = 0.08, three_bet = -0.04, cbet = 0.05 },
    },
    {
        id = "ch_018", name = "Beatriz Oyarzún", nickname = "Tía Bea", age = 61, origin = "Punta Arenas, Chile",
        bio = "Vino a visitar a su hijo, se quedó, y dice que juega para no pensar en el frío. "
            .. "Paga con cualquier par y cualquier proyecto, y festeja cuando el rival muestra menos.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.07, fold_to_pressure = -0.1, aggression = -0.04 },
    },
    {
        id = "ch_019", name = "Joaquín Villalba", nickname = "Spoiler", age = 28,
        origin = "San Miguel de Tucumán, Argentina",
        bio = "Cuenta el final de las series y también el de las manos, siempre con cara de saberlo todo. "
            .. "Sube con cartas flojas, y la mitad de las veces el rival se asusta de verdad.",
        profile_id = "lag", difficulty = "normal", venues = { "bar", "club" },
        tweaks = { bluff = 0.08, three_bet = 0.06, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_020", name = "Néstor Cabrera", nickname = "El Botones", age = 68, origin = "Madrid, España",
        bio = "Fue botones de un hotel de Madrid durante cuarenta años y aprendió a no decir lo que piensa. "
            .. "Juega callado, con cartas fuertes, y se va a las once menos cinco.",
        profile_id = "rock", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = -0.05, bluff = -0.07, tilt = -0.08 },
    },
    {
        id = "ch_021", name = "Cristian Maldonado", nickname = "Remís", age = 44, origin = "Villa Mercedes, Argentina",
        bio = "Maneja un remís por la ruta de San Luis y juega con la radio puesta. "
            .. "No tira nunca una pareja, ni siquiera cuando el tablero grita escalera.",
        profile_id = "station", difficulty = "easy", venues = { "bar", "club" },
        tweaks = { call_down = 0.12, fold_to_pressure = -0.1 },
    },
    {
        id = "ch_022", name = "Yamila Sosa", nickname = "La Bengala", age = 23, origin = "La Plata, Argentina",
        bio = "Escribe los titulares de la facultad en mayúsculas y juega igual, a todo volumen. "
            .. "Apuesta fuerte con cualquier carta y se ríe cuando alguien le paga.",
        profile_id = "maniac", difficulty = "easy", venues = { "bar" },
        tweaks = { aggression = 0.06, vpip = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_023", name = "Felipe Aranda", nickname = "Metrónomo", age = 33, origin = "Santiago, Chile",
        bio = "Lleva la regla de su estudio en el bolsillo y la apoya sobre la mesa mientras piensa. "
            .. "Apuesta siempre el mismo tamaño con las mismas manos,, y así se lo lee.",
        profile_id = "tag", difficulty = "normal", venues = { "bar", "club" },
        tweaks = { cbet = 0.08, bluff = -0.04, aggression = -0.03 },
    },
    {
        id = "ch_024", name = "Dante Moyano", nickname = "El Cantante", age = 39, origin = "Mendoza, Argentina",
        bio = "Casamientos, tangos y un traje brillante que también usa para jugar. "
            .. "Sube con manos dudosas, suspira mirando al techo y se sorprende cada vez que alguien le paga.",
        profile_id = "lag", difficulty = "easy", venues = { "bar" },
        tweaks = { bluff = 0.06, vpip = 0.04, call_down = 0.05 },
    },
    {
        id = "ch_025", name = "Silvia Carrizo", nickname = "La Directora", age = 56, origin = "San Juan, Argentina",
        bio = "Pasó treinta años pidiendo silencio en un aula, y ahora lo exige en la mesa. "
            .. "Apuesta solo cuando está segura, y si le suben se toma un minuto largo antes de abandonar.",
        profile_id = "rock", difficulty = "normal", venues = { "bar", "club" },
        tweaks = { fold_to_pressure = 0.1, call_down = -0.05, vpip = -0.03 },
    },
    {
        id = "ch_026", name = "Kevin Dunleavy", nickname = "Kev", age = 35, origin = "Cleveland, Estados Unidos",
        bio = "Mecánico de Cleveland que se mudó detrás de una novia que ya no está. "
            .. "Se queda en todas las manos para ver qué pasa y pide la revancha después de perder.",
        profile_id = "station", difficulty = "easy", venues = { "bar" },
        tweaks = { vpip = 0.07, call_down = 0.08, tilt = 0.06 },
    },
    {
        id = "ch_027", name = "Ignacio Salcedo", nickname = "El Notario", age = 47, origin = "Córdoba, Argentina",
        bio = "Anota en un cuaderno de tapa dura cada mano que gana, y también las que pierde. "
            .. "Juega pocas manos desde buena posición y siempre sube primero para tomar la iniciativa.",
        profile_id = "tag", difficulty = "normal", venues = { "club", "casino_1_2" },
        tweaks = { pfr = 0.04, cbet = 0.08, three_bet = -0.03 },
    },
    {
        id = "ch_028", name = "Rosa Delgado", nickname = "Tamal", age = 69, origin = "Oaxaca, México",
        bio = "Vende tamales en Oaxaca y le regala uno a cada rival que le gana una mano. "
            .. "Paga todo lo que le piden, sonriendo, y de vez en cuando le sale una escalera.",
        profile_id = "station", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { call_down = 0.1, vpip = 0.06, aggression = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_029", name = "Anselmo Rivarola", nickname = "Sargento", age = 62, origin = "Asunción, Paraguay",
        bio = "Treinta años de cuartel y todavía se levanta a las cinco y cumple reglas que nadie le pide. "
            .. "Espera su mano en silencio, y cuando apuesta fuerte suele tener justo lo que muestra.",
        profile_id = "rock", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.05, aggression = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_030", name = "Lucía Capuano", nickname = "La Fiscal", age = 38, origin = "Nápoles, Italia",
        bio = "Mira a cada rival como si estuviera declarando, y espera que se contradiga. "
            .. "Presiona con apuestas grandes y cambia de ritmo cuando sospecha que alguien miente.",
        profile_id = "lag", difficulty = "normal", venues = { "club", "casino_1_2", "torneo_casino" },
        tweaks = { aggression = 0.06, bluff = 0.07, cbet = 0.07 },
    },
    {
        id = "ch_031", name = "Bruno Salgado", nickname = "Tsunami", age = 30, origin = "Valparaíso, Chile",
        bio = "Llega con el pelo mojado y la tabla todavía en el auto, los días sin olas. "
            .. "Sube casi todas las manos y no cambia de plan aunque lo corten tres veces seguidas.",
        profile_id = "maniac", difficulty = "normal", venues = { "club", "casino_1_2" },
        tweaks = { vpip = 0.06, pfr = 0.07, tilt = 0.1 },
    },
    {
        id = "ch_032", name = "Ramona Quiroga", nickname = "Doña Ramona", age = 74,
        origin = "Tafí del Valle, Argentina",
        bio = "Abuela tranquila que teje mientras juega y a la que casi nadie considera peligrosa. "
            .. "Gana de a poco desde hace veinte años y recuerda cada mano que le jugaron.",
        profile_id = "tag", difficulty = "hard", venues = { "club", "casino_1_2", "torneo_casino" },
        tweaks = { tilt = -0.12, bluff = 0.04, three_bet = 0.04, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_033", name = "Ezequiel Zalazar", nickname = "Siesta", age = 26,
        origin = "Santiago del Estero, Argentina",
        bio = "Duerme tres horas por día y juega las otras veinte, o eso parece. "
            .. "Paga por inercia y recién se despierta cuando el pozo es grande.",
        profile_id = "station", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { vpip = 0.06, call_down = 0.08, aggression = -0.07 },
    },
    {
        id = "ch_034", name = "Mirta Olivera", nickname = "La Bibliotecaria", age = 59, origin = "Salto, Uruguay",
        bio = "Ordena las manos alfabéticamente en la cabeza, o eso dice. "
            .. "Entra con manos de primera y se retira apenas cambia el ritmo de la mesa.",
        profile_id = "rock", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.08, bluff = -0.08 },
    },
    {
        id = "ch_035", name = "Matías Orsi", nickname = "Torre", age = 32, origin = "Rosario, Argentina",
        bio = "Dejó el club de ajedrez cuando descubrió que los faroles pagan más que los gambitos. "
            .. "Ataca siempre el flanco más débil de la mesa.",
        profile_id = "lag", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { bluff = 0.1, three_bet = 0.06, cbet = 0.06 },
    },
    {
        id = "ch_036", name = "Jung Ha-rin", nickname = "Compilador", age = 35, origin = "Seúl, Corea del Sur",
        bio = "Llegó por un contrato de dos años en una empresa de software y se quedó. "
            .. "Juega manos sólidas desde posición y anota en el celular cada vez que alguien la sorprende.",
        profile_id = "tag", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { cbet = 0.06, tilt = -0.06, fold_to_pressure = -0.03 },
    },
    {
        id = "ch_037", name = "Walter Ferrandis", nickname = "El Remate", age = 55, origin = "Azul, Argentina",
        bio = "Habla rápido, apuesta más rápido y no suelta el martillo de madera ni para repartir. "
            .. "Sube para ver quién se baja primero y disfruta que la mesa discuta con él.",
        profile_id = "maniac", difficulty = "normal", venues = { "club", "casino_1_2", "torneo_casino" },
        tweaks = { aggression = 0.06, three_bet = 0.1, tilt = 0.06 },
    },
    {
        id = "ch_038", name = "Priya Raghunathan", nickname = "Libreta", age = 40, origin = "Chennai, India",
        bio = "Los sábados lleva una libreta con dudas sobre las reglas y las va tachando de a una. "
            .. "Paga cada apuesta para entender qué pasó.",
        profile_id = "station", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { call_down = 0.1, vpip = 0.05, bluff = -0.05 },
    },
    {
        id = "ch_039", name = "Ernesto Valdés", nickname = "El Farero", age = 73, origin = "Ushuaia, Argentina",
        bio = "Fue farero en el canal de Beagle y se acostumbró a esperar. "
            .. "Pasa horas sin entrar a una mano, y cuando entra la anuncia como un barco que se acerca.",
        profile_id = "rock", difficulty = "easy", venues = { "club" },
        tweaks = { vpip = -0.07, pfr = -0.04, tilt = -0.1 },
    },
    {
        id = "ch_040", name = "Carolina Seabra", nickname = "Sal Gruesa", age = 42, origin = "Lisboa, Portugal",
        bio = "Abre con fuerza, planea la apuesta en tres calles y se levanta cuando la mesa se enfría. "
            .. "En su cocina de Lisboa nadie le discute los tiempos.",
        profile_id = "tag", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { pfr = 0.04, cbet = 0.1, fold_to_pressure = -0.04 },
    },
    {
        id = "ch_041", name = "Andrés Ferreyra", nickname = "Zorro", age = 29, origin = "Catamarca, Argentina",
        bio = "Una vez le vendió un paraguas a un jubilado en pleno sol, y todavía lo cuenta en la mesa. "
            .. "A veces logra convencer al rival de que un par de tres es la mejor mano.",
        profile_id = "lag", difficulty = "normal", venues = { "club", "casino_1_2" },
        tweaks = { bluff = 0.08, three_bet = 0.05, call_down = -0.05 },
    },
    {
        id = "ch_042", name = "Ciro Romano", nickname = "El Panadero", age = 54, origin = "Palermo, Italia",
        bio = "Se levanta a las tres de la mañana para amasar y juega a las ocho de la noche, medio dormido. "
            .. "Paga con cualquier cosa, y siempre con una excusa distinta.",
        profile_id = "station", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { vpip = 0.05, call_down = 0.1, tilt = 0.04 },
    },
    {
        id = "ch_043", name = "Camilo Arboleda", nickname = "Salsero", age = 27, origin = "Medellín, Colombia",
        bio = "Llega con camisa floreada y los zapatos de baile en la mochila. "
            .. "Apuesta cada mano con un giro nuevo, sin mirar el paso que sigue.",
        profile_id = "maniac", difficulty = "easy", venues = { "club" },
        tweaks = { vpip = 0.08, bluff = 0.06, tilt = 0.06 },
    },
    {
        id = "ch_044", name = "Anabela Costa", nickname = "La Auditora", age = 46, origin = "Buenos Aires, Argentina",
        bio = "Cuando alguien muestra una mano, ella ya sabe cuánto costó llegar hasta ahí. "
            .. "Estudia a la mesa en silencio, y rara vez se equivoca cuando decide.",
        profile_id = "tag", difficulty = "hard", venues = { "casino_1_2", "torneo_casino", "casino_2_5" },
        tweaks = { call_down = -0.06, bluff = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_045", name = "Felix Hartmann", nickname = "Herr Felix", age = 64, origin = "Hamburgo, Alemania",
        bio = "Revisa cada apuesta como un plano antes de firmarlo, aunque dejó el astillero hace diez años. "
            .. "Solo entra con ventaja clara y no se deja apurar por nadie.",
        profile_id = "rock", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { vpip = -0.05, aggression = 0.04, bluff = -0.06, fold_to_pressure = 0.05 },
    },
    {
        id = "ch_046", name = "Julián Cáceres", nickname = "El Mudo", age = 31, origin = "Formosa, Argentina",
        bio = "Casi no habla en la mesa, y cuando abre la boca es para subir. "
            .. "Lee los gestos mejor que sus dueños y farolea justo cuando el rival ya se resignó.",
        profile_id = "lag", difficulty = "hard", venues = { "casino_1_2", "torneo_casino", "casino_2_5" },
        tweaks = { three_bet = 0.08, bluff = 0.07, tilt = -0.08 },
    },
    {
        id = "ch_047", name = "Marlene Duarte", nickname = "La Verdulera", age = 51, origin = "Goya, Argentina",
        bio = "Mira a cada rival como a una zanahoria que alguien quiere pasarle por fresca. "
            .. "Cree que todos mienten, y paga para comprobarlo aunque pierda.",
        profile_id = "station", difficulty = "normal", venues = { "casino_1_2" },
        tweaks = { call_down = 0.12, vpip = 0.04, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_048", name = "Sergio Belmonte", nickname = "Radar", age = 50, origin = "Valencia, España",
        bio = "Trabaja en el aeropuerto y repite que dos errores ya son demasiados. "
            .. "Apuesta con claridad y evita las manos que le piden demasiados supuestos.",
        profile_id = "tag", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { cbet = -0.05, vpip = -0.03, tilt = -0.08 },
    },
    {
        id = "ch_049", name = "Daiana Peralta", nickname = "Turno", age = 33,
        origin = "Comodoro Rivadavia, Argentina",
        bio = "Vuelve de catorce días en una plataforma petrolera con la plata sin gastar. "
            .. "Apuesta fuerte porque cree que la suerte también se acumula.",
        profile_id = "maniac", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { vpip = 0.05, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_050", name = "Wilfredo Ccama", nickname = "Altura", age = 48, origin = "Cusco, Perú",
        bio = "Subió el Ausangate en una semana de nieve y no se apuró en ningún tramo. "
            .. "Entra poco, pero cuando entra es porque ya midió el terreno.",
        profile_id = "rock", difficulty = "normal", venues = { "club", "casino_1_2" },
        tweaks = { vpip = -0.04, aggression = 0.05, call_down = -0.06, tilt = -0.06 },
    },
    {
        id = "ch_051", name = "Gisela Funes", nickname = "La Locutora", age = 37, origin = "Santa Rosa, Argentina",
        bio = "Habla sin parar y deja pistas falsas a propósito, como quien lee un cuento con errores. "
            .. "Sube fuerte con manos que ni ella entiende, y la mesa se queda pensando en su historia.",
        profile_id = "lag", difficulty = "normal", venues = { "casino_1_2", "torneo_casino" },
        tweaks = { bluff = 0.1, aggression = 0.04, call_down = 0.04 },
    },
    {
        id = "ch_052", name = "Ariel Chávez", nickname = "Guarda", age = 57, origin = "Moreno, Argentina",
        bio = "En la línea Sarmiento aprendió que los trenes llegan tarde pero llegan, y piensa igual de las cartas. "
            .. "Por eso paga hasta el river.",
        profile_id = "station", difficulty = "easy", venues = { "club", "casino_1_2" },
        tweaks = { call_down = 0.1, vpip = 0.04, aggression = -0.04 },
    },
    {
        id = "ch_053", name = "Octavio Lamas", nickname = "Candado", age = 44, origin = "Bilbao, España",
        bio = "Cierra la ferretería a las ocho y abre la partida a las nueve, con un candado que nunca presta. "
            .. "Abre con manos fuertes, protege su pozo y casi no da información.",
        profile_id = "tag", difficulty = "normal", venues = { "casino_1_2", "torneo_casino", "casino_2_5" },
        tweaks = { cbet = 0.05, bluff = -0.05, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_054", name = "Ingrid Solheim", nickname = "La Capitana", age = 52, origin = "Bergen, Noruega",
        bio = "Cruza el fiordo cuatro veces por día y baja al sur dos veces por año a jugar con amigos. "
            .. "Paciente como una marea, apuesta con manos fuertes y cobra cada pago bien caro.",
        profile_id = "rock", difficulty = "normal", venues = { "casino_2_5" },
        tweaks = { vpip = -0.04, fold_to_pressure = 0.06, aggression = 0.04 },
    },
    {
        id = "ch_055", name = "Bautista Mena", nickname = "Relámpago", age = 26, origin = "Guadalajara, México",
        bio = "Estudió economía y abandonó la tesis por el póker. "
            .. "Presiona con apuestas grandes sobre cualquier tablero y se pregunta después si tenía algo.",
        profile_id = "lag", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { pfr = 0.05, bluff = 0.07, tilt = 0.06 },
    },
    {
        id = "ch_056", name = "Aníbal Roldán", nickname = "Surtidor", age = 60, origin = "Gualeguaychú, Argentina",
        bio = "Cuenta billetes más rápido que cartas, y los guarda en una lata de aceite. "
            .. "Paga cualquier apuesta que no lo comprometa del todo, y suele equivocarse por poco.",
        profile_id = "station", difficulty = "normal", venues = { "casino_1_2", "casino_2_5" },
        tweaks = { call_down = 0.08, vpip = 0.04, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_057", name = "Seo Tae-gyu", nickname = "Reflejos", age = 28, origin = "Busan, Corea del Sur",
        bio = "Se retiró de los videojuegos competitivos a los veintisiete y extraña la adrenalina. "
            .. "Apuesta rápido y sin pausa, buscando que el rival se equivoque antes que él.",
        profile_id = "maniac", difficulty = "normal", venues = { "torneo_casino", "casino_2_5" },
        tweaks = { aggression = 0.05, three_bet = 0.07, tilt = 0.04 },
    },
    {
        id = "ch_058", name = "Mateo Gianotti", nickname = "Copiloto", age = 39, origin = "Turín, Italia",
        bio = "Fue copiloto de rally y aprendió a leer el camino antes de pisarlo. "
            .. "Juega cada calle con un plan escrito en la cabeza y lo cambia solo cuando el tablero lo obliga.",
        profile_id = "tag", difficulty = "hard", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { three_bet = 0.05, cbet = 0.04, tilt = -0.1, bluff = 0.04 },
    },
    {
        id = "ch_059", name = "Hernando Villegas", nickname = "Cerrojo", age = 61, origin = "Bogotá, Colombia",
        bio = "Treinta años mirando la puerta de una bóveda le dejaron la costumbre de no abrir nada que no deba. "
            .. "Casi nadie logra entrar a su pozo.",
        profile_id = "rock", difficulty = "normal", venues = { "torneo_casino", "casino_2_5" },
        tweaks = { vpip = -0.07, fold_to_pressure = 0.06, bluff = -0.07 },
    },
    {
        id = "ch_060", name = "Soledad Ferreira", nickname = "Truco", age = 35, origin = "Salto, Uruguay",
        bio = "Se hizo famosa en las ligas de truco hasta que le prohibieron jugar por plata. "
            .. "Roba ciegas con descaro y sabe exactamente cuándo parar.",
        profile_id = "lag", difficulty = "hard", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = 0.03, bluff = 0.06, call_down = -0.06, tilt = -0.08 },
    },
    {
        id = "ch_061", name = "Dimitri Vasiliev", nickname = "Cosechadora", age = 47, origin = "Tallin, Estonia",
        bio = "Viaja con la carpeta de precios abierta sobre la mesa y la consulta antes de pagar. "
            .. "Paga cada apuesta pensando que la carta que falta le va a cambiar la tarde.",
        profile_id = "station", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = 0.05, call_down = 0.09, tilt = -0.06 },
    },
    {
        id = "ch_062", name = "Aurelio Fuentes", nickname = "Pirotecnia", age = 46, origin = "Tultepec, México",
        bio = "Fabrica cohetes en un taller de Tultepec y no le tiene miedo a nada que explote. "
            .. "Apuesta como si cada mano fuera una mecha, y casi siempre sabe cuándo apagarla.",
        profile_id = "maniac", difficulty = "hard", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = -0.05, bluff = 0.04, tilt = -0.12, fold_to_pressure = 0.04 },
    },
    {
        id = "ch_063", name = "Claudia Weiss", nickname = "Herradura", age = 49, origin = "Zúrich, Suiza",
        bio = "Detecta la cojera de un caballo antes de que se note, y a los rivales les hace lo mismo. "
            .. "Sube con ventaja, paga con ventaja y suelta la mano cuando el tablero cambia.",
        profile_id = "tag", difficulty = "hard", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { call_down = -0.05, cbet = 0.06, tilt = -0.08 },
    },
    {
        id = "ch_064", name = "Tsubasa Mori", nickname = "Garza", age = 58, origin = "Osaka, Japón",
        bio = "Corta lo que sobra antes de mostrar el arreglo, también en la mesa. "
            .. "Entra con muy pocas manos, y cada una llega al final con la forma correcta.",
        profile_id = "rock", difficulty = "hard", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = -0.06, bluff = -0.05, call_down = -0.05 },
    },
    {
        id = "ch_065", name = "Rafael Ocampo", nickname = "Bandera", age = 34, origin = "Cartagena, Colombia",
        bio = "Años de contarles cuentos a turistas le dejaron una voz que convence sola. "
            .. "Sube con historias creíbles y casi nunca muestra las cartas.",
        profile_id = "lag", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { bluff = 0.08, three_bet = 0.05, cbet = 0.06 },
    },
    {
        id = "ch_066", name = "Dulce Sandoval", nickname = "Espuma", age = 58, origin = "Chihuahua, México",
        bio = "Tiene cuatro lavaderos de autos y no sabe cuánto gana en ninguno. "
            .. "Juega por diversión, paga casi todo y se ríe más fuerte cuando pierde.",
        profile_id = "station", difficulty = "easy", venues = { "casino_2_5" },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.07 },
    },
    {
        id = "ch_067", name = "Teodoro Vidal", nickname = "Don Teo", age = 67, origin = "Sevilla, España",
        bio = "Cinco noches por semana en la misma silla, con el mismo vaso de vino. "
            .. "Abre fuerte con pocas manos y las defiende con paciencia de oficio.",
        profile_id = "tag", difficulty = "normal", venues = { "torneo_casino", "casino_2_5" },
        tweaks = { pfr = 0.03, fold_to_pressure = 0.05, aggression = -0.04 },
    },
    {
        id = "ch_068", name = "Nadia El Amrani", nickname = "Políglota", age = 36, origin = "Casablanca, Marruecos",
        bio = "Habla cuatro idiomas y lee la mesa como un texto con errores. "
            .. "Ataca el punto débil de cada rival y cambia de estilo cada media hora.",
        profile_id = "lag", difficulty = "hard", venues = { "casino_2_5", "torneo_regional", "privada" },
        tweaks = { three_bet = 0.07, cbet = 0.06, bluff = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_069", name = "Lorenzo Quintana", nickname = "Mármol", age = 70, origin = "Carrara, Italia",
        bio = "Pasó la vida cortando bloques de Carrara hasta que el polvo lo mandó a descansar. "
            .. "Solo apuesta con la mano hecha y la sostiene hasta el final.",
        profile_id = "rock", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = -0.05, fold_to_pressure = 0.06, call_down = 0.04 },
    },
    {
        id = "ch_070", name = "Dayana Ríos", nickname = "Gavilán", age = 29, origin = "Maracaibo, Venezuela",
        bio = "En el lago de Maracaibo aprendió que quien duda se hunde. "
            .. "Apuesta fuerte y sin pausa, y le cuesta aceptar que alguien la haya superado.",
        profile_id = "maniac", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { aggression = 0.04, tilt = 0.1, three_bet = 0.06 },
    },
    {
        id = "ch_071", name = "Pieter van Dijk", nickname = "Queso", age = 53, origin = "Róterdam, Países Bajos",
        bio = "Su puesto del puerto no tiene cartel y aun así la cola llega a la esquina. "
            .. "Paga cualquier apuesta con tranquilidad, porque dice que el mal humor arruina más que las cartas.",
        profile_id = "station", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = 0.05, call_down = 0.08, tilt = -0.08 },
    },
    {
        id = "ch_072", name = "Isabel Montenegro", nickname = "La Concejal", age = 51, origin = "Valladolid, España",
        bio = "Pasó cuatro años negociando presupuestos sin mostrar los dientes. "
            .. "Apuesta lo justo para que los demás se equivoquen, y sonríe antes de pegar.",
        profile_id = "tag", difficulty = "hard", venues = { "torneo_regional", "casino_2_5", "privada" },
        tweaks = { bluff = 0.04, three_bet = 0.04, tilt = -0.1, cbet = 0.05 },
    },
    {
        id = "ch_073", name = "Gonzalo Pittaluga", nickname = "Guardavidas", age = 36,
        origin = "Punta del Este, Uruguay",
        bio = "Pasa el verano mirando el mar desde una torre y el invierno sirviendo tragos. "
            .. "Entra en muchas manos y sube cuando huele miedo, que es casi siempre.",
        profile_id = "lag", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = 0.05, pfr = 0.04, bluff = 0.07 },
    },
    {
        id = "ch_074", name = "Noemí Aguirre", nickname = "Lupa", age = 63, origin = "Cuenca, Ecuador",
        bio = "Revisa cada carta con una lupa mental, una costumbre de sus años de joyería. "
            .. "Juega pocas manos, todas limpias, y no se deja arrastrar por apuestas que no entiende.",
        profile_id = "rock", difficulty = "normal", venues = { "torneo_casino", "casino_2_5" },
        tweaks = { vpip = -0.05, call_down = -0.06, aggression = 0.03 },
    },
    {
        id = "ch_075", name = "Axel Lindqvist", nickname = "Ascensor", age = 41, origin = "Gotemburgo, Suecia",
        bio = "Pasa el día en pozos de ascensor, a oscuras, y no se altera por nada. "
            .. "Sube con ventaja, ignora las provocaciones y se lleva el pozo en silencio.",
        profile_id = "tag", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { tilt = -0.1, bluff = -0.03, three_bet = 0.04 },
    },
    {
        id = "ch_076", name = "Facundo Ledesma", nickname = "Estanciero", age = 40, origin = "Lincoln, Argentina",
        bio = "Heredó mil hectáreas y piensa gastarlas en esta mesa. "
            .. "Paga con cualquier mano, convencido de que la plata solo viene a jugar.",
        profile_id = "station", difficulty = "easy", venues = { "torneo_casino", "casino_2_5" },
        tweaks = { vpip = 0.08, call_down = 0.08, tilt = 0.05 },
    },
    {
        id = "ch_077", name = "Valeria Cortés", nickname = "Trapecio", age = 32, origin = "La Habana, Cuba",
        bio = "Fue trapecista de circo y todavía cae de pie después de cada pozo perdido. "
            .. "Apuesta fuerte, sin red, y se divierte cuando la mesa se asusta.",
        profile_id = "maniac", difficulty = "normal", venues = { "casino_2_5", "torneo_regional" },
        tweaks = { vpip = 0.05, bluff = 0.07, tilt = 0.05, fold_to_pressure = -0.05 },
    },
    {
        id = "ch_078", name = "Cheng Wei-lin", nickname = "Cadena", age = 43, origin = "Taipéi, Taiwán",
        bio = "Ajusta su juego como una cadena de bicicleta, un eslabón por vez. "
            .. "Presiona con dureza controlada y cambia de ritmo cada vez que la mesa lo entiende.",
        profile_id = "lag", difficulty = "hard", venues = { "torneo_regional", "privada", "casino_2_5" },
        tweaks = { three_bet = 0.06, cbet = 0.06, bluff = 0.04, tilt = -0.06 },
    },
    {
        id = "ch_079", name = "Leandro Almada", nickname = "El Constructor", age = 54,
        origin = "Buenos Aires, Argentina",
        bio = "Dirigió una constructora hasta que la vendió, y ahora juega para que el tiempo valga algo. "
            .. "Elige sus manos con rigor y castiga al que no lo hace.",
        profile_id = "tag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { three_bet = 0.04, bluff = -0.03, fold_to_pressure = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_080", name = "Chua Mei-ling", nickname = "Futuros", age = 37, origin = "Singapur",
        bio = "Se mudó cuando el mercado de futuros le pareció demasiado simple. "
            .. "Mide cada apuesta como una posición y acepta perder tres si cierra una grande.",
        profile_id = "tag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { cbet = 0.05, bluff = 0.04, tilt = -0.1 },
    },
    {
        id = "ch_081", name = "Esteban Carrasco", nickname = "Bridge", age = 66, origin = "Santiago, Chile",
        bio = "Campeón regional de bridge que descubrió que el póker paga mejor. "
            .. "Cuenta las cartas jugadas y deduce manos con una calma que irrita.",
        profile_id = "tag", difficulty = "hard", venues = { "torneo_regional", "privada", "mesa_alta" },
        tweaks = { call_down = -0.04, bluff = 0.03, tilt = -0.12 },
    },
    {
        id = "ch_082", name = "Camille Laurent", nickname = "Varianza", age = 45, origin = "Lyon, Francia",
        bio = "De día modela epidemias y de noche prueba sus fórmulas con plata real. "
            .. "Apuesta según los números y no le importan los gestos de nadie.",
        profile_id = "tag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { pfr = 0.03, tilt = -0.1, cbet = -0.04 },
    },
    {
        id = "ch_083", name = "Marcos Lobo", nickname = "Viejo Lobo", age = 61, origin = "Las Vegas, Estados Unidos",
        bio = "Veinte años de torneos en Las Vegas, dos quiebras y tres regresos. "
            .. "Lee el tamaño de una apuesta como otros leen una cara, y nunca da explicaciones.",
        profile_id = "tag", difficulty = "hard", venues = { "casino_2_5", "torneo_regional", "privada", "mesa_alta" },
        tweaks = { bluff = 0.05, call_down = 0.04, tilt = -0.1, three_bet = 0.04 },
    },
    {
        id = "ch_084", name = "Gaspar Iturralde", nickname = "El Intendente", age = 58, origin = "Tandil, Argentina",
        bio = "Fue intendente de un pueblo bonaerense y hoy tiene negocios en la soja. "
            .. "Juega bien las manos fuertes, pero se aburre cuando pasa una hora sin acción.",
        profile_id = "tag", difficulty = "normal", venues = { "privada" },
        tweaks = { vpip = 0.04, bluff = -0.04, tilt = 0.06 },
    },
    {
        id = "ch_085", name = "Aiko Tsuchiya", nickname = "Shogi", age = 29, origin = "Sapporo, Japón",
        bio = "Campeona nacional de shogi que llegó al póker por curiosidad y se quedó por la plata. "
            .. "Cada decisión tiene un plan para dos manos más adelante, y apenas habla.",
        profile_id = "tag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { cbet = 0.06, bluff = 0.03, tilt = -0.07, pfr = 0.03 },
    },
    {
        id = "ch_086", name = "Joaquín Cifuentes", nickname = "Crupier", age = 48, origin = "Viña del Mar, Chile",
        bio = "Fue crupier veinte años en un casino y vio pasar todos los faroles posibles. "
            .. "Sube con elegancia y sabe cuándo la mesa le tiene respeto.",
        profile_id = "lag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { bluff = 0.06, three_bet = 0.05, tilt = -0.08 },
    },
    {
        id = "ch_087", name = "Sofía Ballesteros", nickname = "Envido", age = 34, origin = "Vitoria, España",
        bio = "Se coronó campeona de mus a los veinte, a fuerza de decir envido sin parpadear. "
            .. "Nunca mira a quien le habla, solo a quien le paga.",
        profile_id = "lag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { bluff = 0.08, cbet = 0.05, tilt = -0.06 },
    },
    {
        id = "ch_088", name = "Viktor Szalai", nickname = "Acordeón", age = 52, origin = "Budapest, Hungría",
        bio = "Toca el acordeón en un restaurante y se dice pobre, aunque llegó en un auto que nadie mira. "
            .. "Presiona con apuestas largas y le ofrece un trago al que lo paga.",
        profile_id = "lag", difficulty = "hard", venues = { "torneo_regional", "privada", "mesa_alta" },
        tweaks = { aggression = 0.05, bluff = 0.06, call_down = 0.03 },
    },
    {
        id = "ch_089", name = "Rocío Altamirano", nickname = "Feria", age = 27, origin = "Tres Arroyos, Argentina",
        bio = "Hija de ganaderos, aprendió a mentir en las ferias de hacienda. "
            .. "A los veintisiete ya ganó más que su padre y no piensa decírselo.",
        profile_id = "lag", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { three_bet = 0.07, bluff = 0.07, fold_to_pressure = -0.06 },
    },
    {
        id = "ch_090", name = "Felipe Arriagada", nickname = "El Cónsul", age = 50, origin = "Concepción, Chile",
        bio = "Treinta años de cocteles diplomáticos le enseñaron a hablar con cuidado y a jugar con riesgo. "
            .. "A veces sube con cartas flojas solo para saber qué piensa el otro.",
        profile_id = "lag", difficulty = "normal", venues = { "privada" },
        tweaks = { bluff = 0.07, tilt = 0.04, call_down = -0.04 },
    },
    {
        id = "ch_091", name = "Mauro Castelli", nickname = "Golosina", age = 44, origin = "Rafaela, Argentina",
        bio = "Su fábrica de caramelos factura más de lo que él entiende, y se divierte con la diferencia. "
            .. "Apuesta grande en cada mano y se enoja si lo miran.",
        profile_id = "maniac", difficulty = "normal", venues = { "privada" },
        tweaks = { vpip = 0.07, tilt = 0.12, three_bet = -0.04 },
    },
    {
        id = "ch_092", name = "Amara Okafor", nickname = "Torbellino", age = 35, origin = "Lagos, Nigeria",
        bio = "Fundó una empresa de pagos en Lagos y duerme cuatro horas desde entonces. "
            .. "Sube sin pausa y sabe parar cuando la mesa por fin se organiza.",
        profile_id = "maniac", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { vpip = -0.06, tilt = -0.1, three_bet = 0.05 },
    },
    {
        id = "ch_093", name = "Iván Petrović", nickname = "Fortuna", age = 41, origin = "Belgrado, Serbia",
        bio = "Tiene tres talleres mecánicos y apuesta a todo, desde partidos hasta el clima. "
            .. "En la mesa sube sin descanso y celebra cada pozo como una victoria contra el universo.",
        profile_id = "maniac", difficulty = "normal", venues = { "privada", "mesa_alta" },
        tweaks = { vpip = 0.05, bluff = 0.06, tilt = 0.08 },
    },
    {
        id = "ch_094", name = "Candela Fassi", nickname = "Yerba", age = 25, origin = "Posadas, Argentina",
        bio = "Heredó de su abuelo una yerbatera y una racha de suerte que todavía no entiende. "
            .. "Apuesta alto en cada mano y se ofende si alguien le pide que baje el ritmo.",
        profile_id = "maniac", difficulty = "normal", venues = { "privada" },
        tweaks = { vpip = 0.04, aggression = 0.04, tilt = 0.1 },
    },
    {
        id = "ch_095", name = "Santiago Valdivieso", nickname = "Limón", age = 38, origin = "Lima, Perú",
        bio = "Vendió su restaurante de ceviche y apostó lo que sacó. "
            .. "Juega con furia calculada y castiga al que lo sigue sin plan.",
        profile_id = "maniac", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { bluff = 0.04, vpip = -0.05, tilt = -0.06, three_bet = 0.06 },
    },
    {
        id = "ch_096", name = "Gunnar Berg", nickname = "Granito", age = 69, origin = "Reikiavik, Islandia",
        bio = "Midió volcanes durante cuarenta años y no cree en el azar. "
            .. "Casi no juega manos, pero las que juega suelen estar hechas de granito.",
        profile_id = "rock", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { vpip = -0.06, bluff = -0.04, tilt = -0.12 },
    },
    {
        id = "ch_097", name = "Luz Aramburu", nickname = "La Viuda", age = 78, origin = "San Sebastián, España",
        bio = "Heredó la flota de su marido y también sus costumbres, incluida la de no apurar a nadie. "
            .. "Apuesta poco, observa mucho y paga solo cuando está convencida.",
        profile_id = "rock", difficulty = "normal", venues = { "privada" },
        tweaks = { vpip = -0.04, call_down = -0.05, fold_to_pressure = 0.06 },
    },
    {
        id = "ch_098", name = "Karim Haddad", nickname = "Tasador", age = 55, origin = "Beirut, Líbano",
        bio = "Distingue una falsificación a tres metros de distancia. "
            .. "Juega muy pocas manos y las apuesta como si estuvieran tasadas.",
        profile_id = "rock", difficulty = "hard", venues = { "privada", "mesa_alta" },
        tweaks = { vpip = -0.05, bluff = -0.05, tilt = -0.1 },
    },
    {
        id = "ch_099", name = "Pablo Andrade", nickname = "Honorarios", age = 47, origin = "São Paulo, Brasil",
        bio = "Factura por hora, incluso las que pasa en esta mesa, o eso bromea. "
            .. "Casi siempre tira, y cuando paga ya hizo la cuenta de lo que le debe la mesa.",
        profile_id = "rock", difficulty = "normal", venues = { "privada", "mesa_alta" },
        tweaks = { fold_to_pressure = 0.06, call_down = -0.06, aggression = 0.04 },
    },
    {
        id = "ch_100", name = "Beltrán Aguinaga", nickname = "Mecenas", age = 62, origin = "Pamplona, España",
        bio = "Compra cuadros sin preguntar el precio y paga las apuestas de la misma manera. "
            .. "Pierde con buen humor y suele volver con una obra nueva.",
        profile_id = "station", difficulty = "normal", venues = { "privada", "mesa_alta" },
        tweaks = { vpip = 0.06, call_down = 0.07, tilt = -0.05 },
    },
}

return characters
