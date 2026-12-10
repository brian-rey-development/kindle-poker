local lines = {}

function lines.weekday(t, number)
    return t("ui.weekday." .. number)
end

function lines.day(t, number)
    return t("ui.history.day", { n = number })
end

function lines.full_name(characters, id)
    local character = characters[id]
    return character and character.name or ""
end

return lines
