std = "luajit"
max_line_length = 120
codes = true
exclude_files = { ".luarocks", "lua_modules" }

files["spec"] = { std = "+busted" }
files["poker.koplugin/poker/ui"] = { globals = { "G_reader_settings" } }
files["poker.koplugin/poker/platform"] = { globals = { "G_reader_settings" } }
files["poker.koplugin/main.lua"] = { globals = { "G_reader_settings" } }
files["spec/support/demo/strings.lua"] = { max_line_length = false }
