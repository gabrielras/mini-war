-- Estado central da partida.
-- Cria countries a partir do cluster sorteado, distribui owners (player + IAs + neutros),
-- gerencia batches em transito, detecta vitoria/derrota.

local map     = require("src.map")
local Country = require("src.country")
local mathu   = require("src.utils.math")
local geom    = require("src.utils.geom")
local Batch   = require("src.troop_batch")
local combat  = require("src.combat")
local dying   = require("src.dying")
local colors  = require("src.colors")
local audio   = require("src.managers.audio")
local speech  = require("src.speech")

local World = {}
World.__index = World

local NEUTRAL_INITIAL_TROOPS = 0
local PLAYER_INITIAL_TROOPS = 5
local AI_INITIAL_TROOPS = 2

function World.new()
    local self = setmetatable({}, World)
    self.countries = {}
    self.batches = {}
    self.time = 0
    self.state = "playing"      -- "playing" | "victory" | "defeat"
    self.region = "Europe"
    self.seed = 0
    self.num_paises = 0
    self.num_ais = 0
    return self
end

-- helper: para 1 cluster item da map.lua, ja com polys em lon/lat,
-- calcula polys_screen + bbox_screen + centroid usando o projector
local function build_country_data(item, project, id)
    local polys_screen = {}
    local minx, miny = math.huge, math.huge
    local maxx, maxy = -math.huge, -math.huge
    for _, p in ipairs(item.polys) do
        local scr = {}
        for i = 1, #p, 2 do
            local px, py = project(p[i], p[i + 1])
            scr[#scr + 1] = px
            scr[#scr + 1] = py
            if px < minx then minx = px end
            if px > maxx then maxx = px end
            if py < miny then miny = py end
            if py > maxy then maxy = py end
        end
        polys_screen[#polys_screen + 1] = scr
    end
    local cx, cy = (minx + maxx) / 2, (miny + maxy) / 2
    return {
        id = id,
        name = item.name,
        polys_lonlat = item.polys,
        polys_screen = polys_screen,
        bbox_screen = { minx = minx, miny = miny, maxx = maxx, maxy = maxy },
        centroid = { x = cx, y = cy },
        area = item.area,
        item = item,           -- guarda referencia pra adjacency
    }
end

-- escolhe N indices em farthest-point: 1° aleatorio, depois maximiza distancia
local function farthest_pick(candidates, n, get_xy)
    local picked = {}
    if #candidates == 0 then return picked end
    table.insert(picked, math.random(#candidates))
    while #picked < n do
        local best, best_d = nil, -1
        for i = 1, #candidates do
            local taken = false
            for _, p in ipairs(picked) do
                if p == i then taken = true; break end
            end
            if not taken then
                local x1, y1 = get_xy(candidates[i])
                local min_d = math.huge
                for _, p in ipairs(picked) do
                    local x2, y2 = get_xy(candidates[p])
                    local d = mathu.distance2(x1, y1, x2, y2)
                    if d < min_d then min_d = d end
                end
                if min_d > best_d then best_d = min_d; best = i end
            end
        end
        if not best then break end
        table.insert(picked, best)
    end
    return picked
end

function World:new_match(region)
    self.seed = os.time() + math.floor((love.timer.getTime() * 1e6) % 1e6)
    math.randomseed(self.seed)

    -- se nao passou region, sortea uma diferente da anterior
    if region then
        self.region = region
    else
        local pool = {}
        for _, r in ipairs(map.REGIONS) do
            if r ~= self.region then pool[#pool + 1] = r end
        end
        self.region = pool[math.random(#pool)] or self.region or map.REGIONS[1]
    end

    self.num_paises = math.random(12, 22)
    self.num_ais = math.random(1, 3)

    -- pega cluster
    local items = map.pick_cluster(self.region, self.num_paises)
    if not items or #items == 0 then
        print("[world] sem cluster pra " .. self.region)
        self.countries = {}
        return
    end

    -- projetar pra coords de tela
    local project = map.build_projector(items)

    -- cria Country por item
    self.countries = {}
    for i, it in ipairs(items) do
        local data = build_country_data(it, project, i)
        self.countries[i] = Country.new(data)
    end

    -- adjacencia entre countries (pelos pares de items vizinhos do cluster)
    -- como items vem do mesmo pool, o item tem .neighbors mas com indices do pool antigo;
    -- preciso recomputar baseado nas referencias do cluster
    local item_to_idx = {}
    for i, it in ipairs(items) do item_to_idx[it] = i end
    -- tabela neighbors do item original referencia indices do pool original;
    -- como nao temos acesso aqui, vou recomputar adjacencia geometrica entre os items selecionados
    local ADJ_GEO = 0.05      -- mesma threshold do map
    for i = 1, #items do
        for j = i + 1, #items do
            if geom.bbox_overlap(items[i].bbox, items[j].bbox, ADJ_GEO) then
                if geom.are_adjacent(items[i].polys, items[j].polys, ADJ_GEO) then
                    table.insert(self.countries[i].neighbors, self.countries[j])
                    table.insert(self.countries[j].neighbors, self.countries[i])
                end
            end
        end
    end

    -- escolhe owners via farthest-point: 1 player + N IAs
    local total = self.num_ais + 1
    local indices = {}
    for i = 1, #self.countries do indices[i] = i end
    local picks = farthest_pick(indices, total, function(i)
        local c = self.countries[i]
        return c.centroid.x, c.centroid.y
    end)

    local AI_OWNERS = { "enemy1", "enemy2", "enemy3" }
    if #picks >= 1 then
        local pc = self.countries[picks[1]]
        pc.owner = "player"
        pc.troops = PLAYER_INITIAL_TROOPS
        pc.pool:sync(pc.troops)
    end
    for ai_i = 1, self.num_ais do
        if picks[ai_i + 1] then
            local ac = self.countries[picks[ai_i + 1]]
            ac.owner = AI_OWNERS[ai_i]
            ac.troops = AI_INITIAL_TROOPS
            ac.pool:sync(ac.troops)
        end
    end

    -- restantes neutros comecam com 0 e vao reproduzindo ate cap 15
    for _, c in ipairs(self.countries) do
        if c.owner == "neutral" then
            c.troops = NEUTRAL_INITIAL_TROOPS
            c.pool:sync(c.troops)
        end
    end

    self.batches = {}
    self.state = "playing"
    self.time = 0
    dying.reset()
    speech.reset()

    print(string.format("[match] region=%s paises=%d ias=%d seed=%d",
        self.region, self.num_paises, self.num_ais, self.seed))
end

local COLLISION_DIST = 6                  -- raio de colisao entre meeples em transito
local COLLISION_DIST2 = COLLISION_DIST * COLLISION_DIST

local function resolve_collisions(batches)
    for i = 1, #batches do
        local A = batches[i]
        local color_a = colors.meeple_of(A.owner)
        for j = i + 1, #batches do
            local B = batches[j]
            if A.owner ~= B.owner then
                local color_b = colors.meeple_of(B.owner)
                local mi = 1
                while mi <= #A.meeples do
                    local ma = A.meeples[mi]
                    local hit = false
                    local nj = 1
                    while nj <= #B.meeples do
                        local mb = B.meeples[nj]
                        local dx = (ma.x or ma.sx) - (mb.x or mb.sx)
                        local dy = (ma.y or ma.sy) - (mb.y or mb.sy)
                        if dx * dx + dy * dy < COLLISION_DIST2 then
                            dying.spawn(ma.x or ma.sx, ma.y or ma.sy, color_a)
                            dying.spawn(mb.x or mb.sx, mb.y or mb.sy, color_b)
                            table.remove(B.meeples, nj)
                            table.remove(A.meeples, mi)
                            -- som SO se envolver player vs inimigo
                            if (A.owner == "player") ~= (B.owner == "player") then
                                audio.play("bubbles")
                            end
                            hit = true
                            break
                        end
                        nj = nj + 1
                    end
                    if not hit then mi = mi + 1 end
                end
            end
        end
    end
end

function World:update(dt)
    if self.state ~= "playing" then return end
    self.time = self.time + dt
    for _, c in ipairs(self.countries) do c:update(dt) end

    -- batches
    local i = 1
    while i <= #self.batches do
        local b = self.batches[i]
        if b:update(dt) then
            combat.resolve(b, b.target)
            table.remove(self.batches, i)
        else
            i = i + 1
        end
    end

    -- detecta colisoes 1:1 entre batches de owners diferentes
    resolve_collisions(self.batches)
    -- remove batches que ficaram vazios
    local k = 1
    while k <= #self.batches do
        if #self.batches[k].meeples == 0 then
            table.remove(self.batches, k)
        else
            k = k + 1
        end
    end

    -- dying particles
    dying.update(dt)

    -- check vitoria/derrota
    local player_count, enemy_count = 0, 0
    for _, c in ipairs(self.countries) do
        if c.owner == "player" then player_count = player_count + 1
        elseif c.owner ~= "neutral" then enemy_count = enemy_count + 1 end
    end
    if player_count == 0 then
        if self.state ~= "defeat" then
            -- pega meeple de qualquer pais inimigo pra falar
            for _, c in ipairs(self.countries) do
                if c.owner ~= "player" and c.owner ~= "neutral" then
                    speech.try_say("defeat", c.pool.meeples[1])
                    break
                end
            end
        end
        self.state = "defeat"
    elseif enemy_count == 0 and player_count > 0 then
        if self.state ~= "victory" then
            for _, c in ipairs(self.countries) do
                if c.owner == "player" then
                    speech.try_say("victory", c.pool.meeples[1])
                    break
                end
            end
        end
        self.state = "victory"
    end
end

function World:spawn_batch(origin, target)
    local count = origin:outgoing_count()
    if count <= 0 then return end
    local source_positions = origin:apply_send(count)
    table.insert(self.batches, Batch.new(origin, target, count, origin.owner, source_positions))
end

function World:country_at(x, y)
    for _, c in ipairs(self.countries) do
        if c:point_inside(x, y) then return c end
    end
    return nil
end

return World
