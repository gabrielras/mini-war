-- King: protótipo State.io-like em Love2D. main.lua só roteia eventos pra
-- scene atual; toda lógica vive em scenes/, systems/, render/.

local audio     = require("src.managers.audio")
local indicator = require("src.render.indicator")
local map       = require("src.data.map_loader")
local blur      = require("src.render.blur")
local scene     = require("src.managers.scene")
local main_menu = require("src.scenes.main_menu")

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    audio.load()
    indicator.init()
    map.load_data()
    blur.init()
    scene.set(main_menu)
end

function love.update(dt)            scene.update(dt) end
function love.draw()                scene.draw() end
function love.mousepressed(x, y, b) scene.mousepressed(x, y, b) end
function love.mousemoved(x, y)      scene.mousemoved(x, y) end
function love.mousereleased(x, y, b) scene.mousereleased(x, y, b) end

function love.keypressed(key)
    if key == "escape" then love.event.quit() end
    scene.keypressed(key)
end
