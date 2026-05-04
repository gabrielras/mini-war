-- Graticule geográfico (linhas de lat/long, equador destacado, degree labels)
-- + rótulos de oceanos/mares/baías a partir do catálogo Natural Earth 110m
-- carregado em map_loader.M.marine_features.
local screen = require("src.screen")
local fontm  = require("src.managers.font")
local map    = require("src.data.map_loader")

local M = {}

local GRID_STEP = 10
local LAT_MIN, LAT_MAX = -80, 80
local LON_MIN, LON_MAX = -180, 170

local COLOR_GRID    = { 0xb3/255, 0xe9/255, 0xed/255, 0.55 }
local COLOR_HILIGHT = { 0xb3/255, 0xe9/255, 0xed/255, 1.00 }
local COLOR_TEXT    = { 0x98/255, 0xd6/255, 0xe4/255, 1.0 }   -- #98d6e4

-- Tamanho de fonte por categoria do Natural Earth.
local FONT_BY_CLASS = {
    ocean = 24,
    sea   = 18,
    gulf  = 14,
    bay   = 14,
}

local function draw_graticule(project)
    love.graphics.setLineStyle("smooth")

    -- paralelos (latitude)
    for lat = LAT_MIN, LAT_MAX, GRID_STEP do
        local x1, y1 = project(LON_MIN, lat)
        local x2, y2 = project(LON_MAX, lat)
        if y1 >= -1 and y1 <= screen.H + 1 then
            if lat == 0 then
                love.graphics.setColor(COLOR_HILIGHT)
                love.graphics.setLineWidth(2)
            else
                love.graphics.setColor(COLOR_GRID)
                love.graphics.setLineWidth(1)
            end
            love.graphics.line(x1, y1, x2, y2)
        end
    end

    -- meridianos (longitude)
    for lon = LON_MIN, LON_MAX, GRID_STEP do
        local x1, y1 = project(lon, -90)
        local x2, y2 = project(lon,  90)
        if x1 >= -1 and x1 <= screen.W + 1 then
            if lon == 0 then
                love.graphics.setColor(COLOR_HILIGHT)
                love.graphics.setLineWidth(2)
            else
                love.graphics.setColor(COLOR_GRID)
                love.graphics.setLineWidth(1)
            end
            love.graphics.line(x1, y1, x2, y2)
        end
    end
end

local function draw_degree_labels(project)
    fontm.set(10)
    local font = fontm.get(10)
    love.graphics.setColor(COLOR_TEXT)

    for lat = LAT_MIN, LAT_MAX, GRID_STEP do
        local _, y = project(0, lat)
        if y >= 10 and y <= screen.H - 10 then
            local hemi = lat > 0 and "N" or (lat < 0 and "S" or "")
            local s = string.format("%d°%s", math.abs(lat), hemi)
            love.graphics.print(s, 6, y - font:getHeight() / 2)
        end
    end
    for lon = LON_MIN, LON_MAX, GRID_STEP do
        local x, _ = project(lon, 0)
        if x >= 18 and x <= screen.W - 18 then
            local hemi = lon > 0 and "E" or (lon < 0 and "W" or "")
            local s = string.format("%d°%s", math.abs(lon), hemi)
            local w = font:getWidth(s)
            love.graphics.print(s, x - w / 2, screen.H - font:getHeight() - 6)
        end
    end
end

local function draw_marine_labels(project)
    love.graphics.setColor(COLOR_TEXT)
    for _, f in ipairs(map.marine_features) do
        local x, y = project(f.lon, f.lat)
        if x > 0 and x < screen.W and y > 0 and y < screen.H then
            local size = FONT_BY_CLASS[f.featurecla] or 14
            fontm.set(size)
            local font = fontm.get(size)
            local w = font:getWidth(f.name)
            love.graphics.print(f.name, x - w / 2, y - font:getHeight() / 2)
        end
    end
end

function M.draw(world)
    local project = world.project
    if not project then return end

    draw_graticule(project)
    draw_degree_labels(project)
    draw_marine_labels(project)
end

return M
