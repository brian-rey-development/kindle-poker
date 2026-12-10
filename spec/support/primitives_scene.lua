local primitives = {}

local SERIES = { 0, 1200, 900, 2100, 1800, 3400, 2600, 1500, 800, -600, -1400, -900, 300, 1700, 2900, 4100, 3700,
    5200, 4800, 6300 }

local function chart()
    return { kind = "chart", series = SERIES, caption = "Ganancia acumulada", last_text = "+USD 63,00",
        max_text = "+USD 63,00", min_text = "-USD 14,00", empty_text = "Jugá unas manos y acá aparece tu curva." }
end

local function ratio_bars()
    return {
        { kind = "bar", label = "Buy-in usado", value_text = "USD 40,00 de 100,00", ratio = 0.4, before = 12 },
        { kind = "bar", label = "Reputación", value_text = "12 de 50", ratio = 0.24,
            note = "Te faltan 38 puntos para la próxima sala." },
        { kind = "bar", label = "Mesa casi vacía", value_text = "0", ratio = 0 },
    }
end

local function split_bar()
    return { kind = "split_bar", before = 8,
        left = { label = "Para vos", amount_text = "USD 700,00", value = 700 },
        right = { label = "Para Rocío", amount_text = "USD 300,00", value = 300 } }
end

local function tabs()
    return {
        { kind = "tabs", before = 8, items = {
            { id = "tab:all", label = "Todas", selected = true }, { id = "tab:won", label = "Ganadas" },
            { id = "tab:lost", label = "Perdidas" } } },
        { kind = "tabs", items = {
            { id = "tab:a", label = "Hoy" }, { id = "tab:b", label = "Semana", selected = true },
            { id = "tab:c", label = "Mes" }, { id = "tab:d", label = "Todo" } } },
    }
end

local function chevron_rows()
    return {
        { kind = "chevron_row", title = "Mano 24", subtitle = "Club Central, día 7", value = "+USD 12,50",
            id = "open:24", before = 8 },
        { kind = "chevron_row", badge = "BTN", title = "Mano 25", subtitle = "Doble par de reyes y nueves",
            value = "-USD 3,00", id = "open:25" },
        { kind = "chevron_row", title = "Mano 26 con un título bastante largo que baja de renglón",
            subtitle = "Sin detalle de la partida", id = "open:26", dim = true },
    }
end

local function badge_row()
    return { kind = "badges", before = 8, items = {
        { text = "BTN", tone = "solid" }, { text = "SB", tone = "solid" }, { text = "BB", tone = "solid" },
        { text = "UTG", tone = "solid" }, { text = "HJ", tone = "solid" }, { text = "CO", tone = "solid" } } },
        { kind = "badges", items = {
            { text = "All-in", tone = "outline" }, { text = "Retirado", tone = "dim" } } }
end

local function blocks()
    local out = { { kind = "heading", text = "Primitivas", sub = "Gráfico, barras, pestañas, filas y chips" }, chart() }
    local groups = { ratio_bars(), { split_bar() }, tabs(), chevron_rows(), { badge_row() } }
    for _, group in ipairs(groups) do
        for _, block in ipairs(group) do out[#out + 1] = block end
    end
    return out
end

function primitives.scene()
    return { name = "primitives", page = function() return { id = "primitives", back = true, blocks = blocks() } end }
end

return primitives
