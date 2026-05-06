-- King: protótipo State.io-like em Love2D. main.lua só roteia eventos pra
-- scene atual; toda lógica vive em scenes/, systems/, render/.

local audio     = require("src.managers.audio")
local indicator = require("src.render.indicator")
local map       = require("src.data.map_loader")
local blur      = require("src.render.blur")
local scene     = require("src.managers.scene")
local i18n      = require("src.managers.i18n")
local run       = require("src.managers.run")
local main_menu = require("src.scenes.main_menu")

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    audio.load()
    indicator.init()
    map.load_data()
    blur.init()
    -- Bootstrap i18n (default pt-br); load_from_disk sobrescreve com idioma salvo.
    i18n.set_locale("pt-br")
    run.load_from_disk()
    scene.set(main_menu)
end

function love.update(dt)            scene.update(dt) end
function love.draw()                scene.draw() end
function love.mousepressed(x, y, b) scene.mousepressed(x, y, b) end
function love.mousemoved(x, y)      scene.mousemoved(x, y) end
function love.mousereleased(x, y, b) scene.mousereleased(x, y, b) end

function love.keypressed(key)
    -- A scene pode "consumir" o evento (ex.: ESC fechando modal) retornando truthy.
    local consumed = scene.keypressed(key)
    if not consumed and key == "escape" then love.event.quit() end
end
