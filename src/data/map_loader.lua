-- Carrega GeoJSON, monta as regioes selecionaveis, computa adjacencia
-- (por região, com per-region overrides), e expoe pick_cluster + render.

local json = require("lib.json")
local geom = require("src.utils.geom")
local mathu = require("src.utils.math")
local screen = require("src.screen")

local M = {}

M.W, M.H = screen.W, screen.H
M.MAP_W, M.MAP_H = screen.MAP_W, screen.MAP_H
M.MAP_X = (M.W - M.MAP_W) / 2
M.MAP_Y = (M.H - M.MAP_H) / 2

local MIN_AREA = 0.5
local PICK_ATTEMPTS = 50

M.REGIONS = {
    "Europe", "USA", "Brazil", "South America", "Africa",
    "América Central", "América Latina", "China", "Russia", "Ásia Pacífico",
}

-- Per-region overrides: adjacência, outlier, tiles_max, fully_connected.
-- Defaults: 0.05° / 5x / nil (usa level.tiles_max) / false.
local DEFAULT_OPTS = {
    adjacency_threshold = 0.05,
    outlier_ratio       = 5,
    tiles_max           = nil,    -- nil = usa level.tiles_max
    fully_connected     = false,
}

local REGION_OPTIONS = {
    ["América Central"] = { adjacency_threshold = 2.0, outlier_ratio = 50 },
    ["América Latina"]  = { adjacency_threshold = 0.05, outlier_ratio = 50 },
    ["Ásia Pacífico"]   = { fully_connected = true,  outlier_ratio = math.huge },
    ["USA"]             = { tiles_max = 25 },
    ["Brazil"]          = { tiles_max = 25 },
    ["China"]           = { tiles_max = 25 },
    ["Russia"]          = { tiles_max = 25 },
}

-- País-pai pra regiões com granularidade-estado: o polígono do país inteiro
-- deve ser pulado no world background pra não sobrepor os estados.
local REGION_PARENT_COUNTRY = {
    Brazil          = "Brazil",
    USA             = "United States of America",
    China           = "China",
    Russia          = "Russia",
    ["South America"] = "Brazil",   -- macrorregiões BR cobrem a área do país
}

function M.opts_for(region)
    local o = REGION_OPTIONS[region]
    if not o then return DEFAULT_OPTS end
    return {
        adjacency_threshold = o.adjacency_threshold or DEFAULT_OPTS.adjacency_threshold,
        outlier_ratio       = o.outlier_ratio       or DEFAULT_OPTS.outlier_ratio,
        tiles_max           = o.tiles_max,
        fully_connected     = o.fully_connected or false,
    }
end

-- Pools de paises por região "manual" (não vêm de filtro CONTINENT direto).
local AMERICA_CENTRAL_NAMES = {
    Mexico=true, Belize=true, Guatemala=true, Honduras=true,
    ["El Salvador"]=true, Nicaragua=true, ["Costa Rica"]=true, Panama=true,
    Cuba=true, Haiti=true, ["Dominican Rep."]=true,
}

-- corredor: México + CA + parte norte da América do Sul
local AMERICA_LATINA_NAMES = {
    Mexico=true, Belize=true, Guatemala=true, Honduras=true,
    ["El Salvador"]=true, Nicaragua=true, ["Costa Rica"]=true, Panama=true,
    Colombia=true, Venezuela=true, Ecuador=true,
}

local ASIA_PACIFIC_NAMES = {
    Japan=true, ["South Korea"]=true, ["North Korea"]=true,
    Taiwan=true, Mongolia=true,
    Vietnam=true, Thailand=true, Cambodia=true, Laos=true, Myanmar=true,
    Malaysia=true, Indonesia=true, Philippines=true,
}

-- mapeamento UF -> macrorregiao (DF excluido)
local BR_STATE_TO_REGION = {
    Acre="Norte", Amazonas="Norte", ["Amapá"]="Norte", ["Pará"]="Norte",
    ["Rondônia"]="Norte", Roraima="Norte", Tocantins="Norte",
    Alagoas="Nordeste", Bahia="Nordeste", ["Ceará"]="Nordeste",
    ["Maranhão"]="Nordeste", ["Paraíba"]="Nordeste", Pernambuco="Nordeste",
    ["Piauí"]="Nordeste", ["Rio Grande do Norte"]="Nordeste", Sergipe="Nordeste",
    ["Goiás"]="Centro-Oeste", ["Mato Grosso"]="Centro-Oeste",
    ["Mato Grosso do Sul"]="Centro-Oeste",
    ["Espírito Santo"]="Sudeste", ["Minas Gerais"]="Sudeste",
    ["Rio de Janeiro"]="Sudeste", ["São Paulo"]="Sudeste",
    ["Paraná"]="Sul", ["Rio Grande do Sul"]="Sul", ["Santa Catarina"]="Sul",
}

local features_by_region = {}

-- catálogo flat de TODOS os países do mundo (granularidade país), usado pra
-- desenhar o "fundo do mundo" — vizinhos que não fazem parte da região atual
-- mas caem dentro da viewport projetada.
M.all_world_features = {}

-- catálogo de oceanos/mares/golfos/baías do Natural Earth (110m). Cada entrada:
-- { name, featurecla ("ocean"|"sea"|"gulf"|"bay"), lon, lat, scalerank }.
-- Usado por src/render/ocean.lua pra desenhar rótulos por cima do oceano.
M.marine_features = {}

local function add_to_region(region, feature, name, owner_id)
    local polys = geom.extract_polygons(feature)
    if #polys == 0 then return end
    local area = 0
    for _, p in ipairs(polys) do area = area + geom.poly_area(p) end
    if area < MIN_AREA then return end
    local minx, miny, maxx, maxy = geom.bbox_of(polys)
    features_by_region[region] = features_by_region[region] or {}
    table.insert(features_by_region[region], {
        feat = feature,
        name = name,
        owner_id = owner_id,
        polys = polys,
        area = area,
        bbox = { minx = minx, miny = miny, maxx = maxx, maxy = maxy },
        neighbors = {},
    })
end

function M.region_size(region)
    local list = features_by_region[region]
    return list and #list or 0
end

function M.load_data()
    local t0 = love.timer.getTime()
    local countries = json.decode(love.filesystem.read("data/countries.geojson"))
    local states    = json.decode(love.filesystem.read("data/states.geojson"))
    local marine    = json.decode(love.filesystem.read("data/marine.geojson"))

    for _, f in ipairs(marine.features) do
        local p = f.properties
        local polys = geom.extract_polygons(f)
        if #polys > 0 and p.name then
            local cx, cy = geom.centroid_of_polys(polys)
            M.marine_features[#M.marine_features + 1] = {
                name       = p.name,
                featurecla = p.featurecla or "sea",
                scalerank  = p.scalerank or 99,
                lon        = cx,
                lat        = cy,
            }
        end
    end

    for _, f in ipairs(countries.features) do
        local p = f.properties
        local cont = p.CONTINENT
        local name = p.NAME or p.ADMIN
        if cont == "Europe" then
            add_to_region("Europe", f, name, name)
        elseif cont == "Africa" then
            add_to_region("Africa", f, name, name)
        elseif cont == "South America" and p.ADMIN ~= "Brazil" then
            add_to_region("South America", f, name, name)
        end
        if AMERICA_CENTRAL_NAMES[name] then
            add_to_region("América Central", f, name, name)
        end
        if AMERICA_LATINA_NAMES[name] then
            add_to_region("América Latina", f, name, name)
        end
        if ASIA_PACIFIC_NAMES[name] then
            add_to_region("Ásia Pacífico", f, name, name)
        end

        -- catálogo do mundo (todos os países, independente de região)
        local polys = geom.extract_polygons(f)
        if #polys > 0 then
            local area = 0
            for _, pp in ipairs(polys) do area = area + geom.poly_area(pp) end
            if area >= MIN_AREA then
                local minx, miny, maxx, maxy = geom.bbox_of(polys)
                M.all_world_features[#M.all_world_features + 1] = {
                    name  = name,
                    polys = polys,
                    bbox  = { minx = minx, miny = miny, maxx = maxx, maxy = maxy },
                }
            end
        end
    end

    for _, f in ipairs(states.features) do
        local p = f.properties
        local admin = p.admin
        local name = p.name
        if admin == "United States of America" then
            add_to_region("USA", f, name, name)
        elseif admin == "Brazil" and name ~= "Distrito Federal" then
            add_to_region("Brazil", f, name, name)
            local macro = BR_STATE_TO_REGION[name]
            if macro then
                add_to_region("South America", f, name, macro)
            end
        elseif admin == "China" then
            add_to_region("China", f, name, name)
        elseif admin == "Russia" then
            add_to_region("Russia", f, name, name)
        end
    end

    -- adjacencia por regiao (per-region threshold; fully_connected ignora distância)
    for region, list in pairs(features_by_region) do
        local opts = M.opts_for(region)
        if opts.fully_connected then
            for i = 1, #list do
                for j = i + 1, #list do
                    list[i].neighbors[j] = true
                    list[j].neighbors[i] = true
                end
            end
        else
            local thresh = opts.adjacency_threshold
            for i = 1, #list do
                for j = i + 1, #list do
                    if geom.bbox_overlap(list[i].bbox, list[j].bbox, thresh) then
                        if geom.are_adjacent(list[i].polys, list[j].polys, thresh) then
                            list[i].neighbors[j] = true
                            list[j].neighbors[i] = true
                        end
                    end
                end
            end
        end
    end

    print(string.format("[map.load] %.0fms", (love.timer.getTime() - t0) * 1000))
end

------------------------------------------------------------
-- BFS + cluster compactness
------------------------------------------------------------
local function bfs_from(list, seed_i, target)
    local visited = { [seed_i] = true }
    local order = { seed_i }
    local frontier = { seed_i }
    while #order < target and #frontier > 0 do
        local idx = math.random(#frontier)
        local current = frontier[idx]
        table.remove(frontier, idx)
        local nbrs = {}
        for n_idx in pairs(list[current].neighbors) do
            if not visited[n_idx] then nbrs[#nbrs + 1] = n_idx end
        end
        mathu.shuffle(nbrs)
        for _, n_idx in ipairs(nbrs) do
            if #order >= target then break end
            visited[n_idx] = true
            table.insert(order, n_idx)
            table.insert(frontier, n_idx)
        end
    end
    return order
end

local function cluster_radius(list, order)
    local cx, cy = 0, 0
    for _, idx in ipairs(order) do
        local b = list[idx].bbox
        cx = cx + (b.minx + b.maxx) / 2
        cy = cy + (b.miny + b.maxy) / 2
    end
    cx, cy = cx / #order, cy / #order
    local max_d2 = 0
    for _, idx in ipairs(order) do
        local b = list[idx].bbox
        local mx = (b.minx + b.maxx) / 2 - cx
        local my = (b.miny + b.maxy) / 2 - cy
        local d2 = mx * mx + my * my
        if d2 > max_d2 then max_d2 = d2 end
    end
    return math.sqrt(max_d2)
end

local function has_size_outlier(list, order, ratio)
    if ratio == math.huge then return false end
    local sum = 0
    for _, idx in ipairs(order) do sum = sum + list[idx].area end
    local avg = sum / #order
    for _, idx in ipairs(order) do
        if list[idx].area > avg * ratio then return true end
    end
    return false
end

function M.pick_cluster(region, target)
    local list = features_by_region[region] or {}
    if #list == 0 then return nil end
    local opts = M.opts_for(region)
    local goal = math.min(target, #list)
    local best, best_radius = nil, math.huge
    for _ = 1, PICK_ATTEMPTS do
        local seed_i = math.random(#list)
        local order = bfs_from(list, seed_i, goal)
        if #order == goal and not has_size_outlier(list, order, opts.outlier_ratio) then
            local r = cluster_radius(list, order)
            if r < best_radius then best_radius = r; best = order end
        end
    end
    if not best then return nil end
    local items = {}
    for _, i in ipairs(best) do items[#items + 1] = list[i] end
    return items
end

-- Devolve features do mundo (granularidade país) cujo bbox projetado intersecta
-- a tela. Exclui qualquer feature já usada pela região atual (jogáveis ou
-- cenário fino) e o país-pai de regiões estado (BR/USA/CN/RU).
function M.world_background_for(region, project)
    local exclude = {}
    local region_list = features_by_region[region] or {}
    for _, it in ipairs(region_list) do exclude[it.name] = true end
    local parent = REGION_PARENT_COUNTRY[region]
    if parent then exclude[parent] = true end

    local vx, vy, vw, vh = 0, 0, M.W, M.H
    local out = {}
    for _, it in ipairs(M.all_world_features) do
        if not exclude[it.name] then
            local b = it.bbox
            local x1, y1 = project(b.minx, b.miny)
            local x2, y2 = project(b.maxx, b.miny)
            local x3, y3 = project(b.minx, b.maxy)
            local x4, y4 = project(b.maxx, b.maxy)
            local minx = math.min(x1, x2, x3, x4)
            local maxx = math.max(x1, x2, x3, x4)
            local miny = math.min(y1, y2, y3, y4)
            local maxy = math.max(y1, y2, y3, y4)
            if maxx >= vx and minx <= vx + vw and maxy >= vy and miny <= vy + vh then
                out[#out + 1] = it
            end
        end
    end
    return out
end

-- Devolve todos os items da região que NÃO estão no conjunto `playable_items`.
-- Usado para desenhar o resto do continente como cenário (países não jogáveis).
function M.scenery_for(region, playable_items)
    local list = features_by_region[region] or {}
    local set = {}
    for _, it in ipairs(playable_items or {}) do set[it] = true end
    local out = {}
    for _, it in ipairs(list) do
        if not set[it] then out[#out + 1] = it end
    end
    return out
end

------------------------------------------------------------
-- Projecao lon/lat -> screen, dado bbox global
------------------------------------------------------------
function M.build_projector(items)
    -- usa só o polígono principal (maior área) de cada item pra calcular o bbox.
    -- ilhas remotas (Canárias, Açores, Svalbard...) ainda são projetadas, mas
    -- caem fora da viewport e a Löve clipa — o mapa central usa toda a área.
    local main_polys = {}
    for _, it in ipairs(items) do
        local biggest, biggest_area = nil, -1
        for _, p in ipairs(it.polys) do
            local a = geom.poly_area(p)
            if a > biggest_area then
                biggest_area = a
                biggest = p
            end
        end
        if biggest then main_polys[#main_polys + 1] = biggest end
    end
    local minx, miny, maxx, maxy = geom.bbox_of(main_polys)
    local span_x = maxx - minx
    local span_y = maxy - miny
    local scale = math.min(M.MAP_W / span_x, M.MAP_H / span_y)
    local proj_w = span_x * scale
    local proj_h = span_y * scale
    local off_x = M.MAP_X + (M.MAP_W - proj_w) / 2
    local off_y = M.MAP_Y + (M.MAP_H - proj_h) / 2
    return function(lon, lat)
        return off_x + (lon - minx) * scale, off_y + (maxy - lat) * scale
    end
end

return M
