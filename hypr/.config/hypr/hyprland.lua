-- StardustArch Hyprland Configuration (espelhado da estrutura CachyOS)
-- Entry point que carrega todos os módulos de configuração

require("config.variables")
require("config.colors")
require("config.environment")
require("config.monitors")
require("config.inputs")
require("config.decorations")
require("config.animations")
require("config.misc")
require("config.workspaces")
require("config.windowrules")
require("config.autostart")
require("config.binds")

-- For Noctalia Color templates
require("noctalia").apply_theme()
