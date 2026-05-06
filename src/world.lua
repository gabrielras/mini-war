-- Estado central da partida.
-- Cria tiles jogáveis + decor (resto do continente), gerencia batches,
-- detecta vitória/derrota.
--
-- Contrato de estado:
--   self.state ∈ {"pre_match" | "playing" | "victory" | "defeat"}
--     é o ciclo de vida INTERNO do mundo e governa update/lógica.
--   * "pre_match"  : prepare_next_match terminou; partida não rolou ainda.
--   * "playing"    : new_match foi chamado; update + IA correm; combate ocorre.
--   * "victory"/"defeat" : terminou; post_match decide o caminho.
--
-- A UI das cenas (pre_match, shop, match, post_match) NÃO deve ramificar em
-- self.state pra decidir o que desenhar — quem desenha é a cena ativa, e ela
-- já sabe o seu próprio contexto. O único ponto que reage a self.state é
-- match.enter: "pre_match" → new_match (inicia); "playing" → retoma sem mexer
-- (preserva tropas/tempo/batches do estado anterior).

local map           = require("src.data.map_loader")
local Tile       = require("src.entities.tile")
local mathu         = require("src.utils.math")
local geom          = require("src.utils.geom")
local Batch         = require("src.entities.batch")
local combat        = require("src.systems.combat")
local config        = require("src.data.config")
local level         = require("src.systems.level")
local powers_data   = require("src.systems.powers.data")
local powers_effects = require("src.systems.powers.effects")

local World = {}
World.__index = World

function World.new()
    local self = setmetatable({}, World)
    self.tiles = {}      -- jogáveis
    self.scenery   = {}      -- países off (só polys_screen)
    self.batches = {}
    self.time = 0
    self.state = "playing"
    self.region = nil
    self.seed = 0
    self.num_tiles = 0
    self.num_ais = 0
    self.match_number = 0
    self.power_stacks = {}   -- {power_id -> int} acumulado entre partidas
    self.power_offer = {}    -- ids dos powers oferecidos no card atual
    self.power_chosen = false
    self.eliminated = {}     -- list of { owner = ..., time = ... } por ordem de eliminação
    self._owners_alive = {}  -- set de owners ainda vivos (player + opponents)
    self.opponent_label = {} -- owner_id → "IA N" (display friendly)
    return self
end

local function project_polys(polys, project)
    local out = {}
    local minx, miny = math.huge, math.huge
    local maxx, maxy = -math.huge, -math.huge
    for _, p in ipairs(polys) do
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
        out[#out + 1] = scr
    end
    return out, minx, miny, maxx, maxy
end

local function build_tile_data(item, project, id)
    local polys_screen, minx, miny, maxx, maxy = project_polys(item.polys, project)
    -- centroide = pole of inaccessibility (centro do maior círculo inscrito).
    -- Garante que o disco do indicator e a origem dos batches fiquem dentro do polígono.
    local cx, cy, max_r = geom.pole_of_inaccessibility(polys_screen)
    return {
        id = id,
        name = item.name,
        polys_lonlat = item.polys,
        polys_screen = polys_screen,
        bbox_screen = { minx = minx, miny = miny, maxx = maxx, maxy = maxy },
        centroid = { x = cx, y = cy },
        disc_max_r = math.max(0, max_r - 3),    -- 5px de padding pra não tocar a borda
        area = item.area,
        item = item,
    }
end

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

local AI_POOL = { "enemy1", "enemy2", "enemy3", "enemy4", "enemy5", "enemy6" }

-- Aplica os parâmetros do level no config global (mutação); facilita o resto
-- do código (country, batch, ai) ler config diretamente sem conhecer o level.
local function apply_level_to_config(lvl)
    config.initial_troops.player  = lvl.player.initial_troops
    config.initial_troops.ai      = lvl.ai.initial_troops
    config.initial_troops.neutral = lvl.neutral.troops
    config.cap.player             = lvl.player.cap
    config.cap.ai                 = lvl.ai.cap
    config.cap.neutral            = lvl.neutral.cap
    config.speed.player           = lvl.player.speed
    config.speed.ai               = lvl.ai.speed
    config.produce.player         = lvl.player.produce
    config.produce.ai             = lvl.ai.produce
    config.produce.neutral        = lvl.neutral.produce
    config.ai.tick_min            = lvl.ai.tick_min
    config.ai.tick_max            = lvl.ai.tick_max
end

-- Sorteia região / nº países / nº IAs / cores das IAs E constrói o mapa
-- (countries + scenery + owners). Estado fica "pre_match" — mapa fica visível
-- atrás do card de briefing, e a partida só começa de fato em new_match().
function World:prepare_next_match(region, seed_override)
    if seed_override then
        self.seed = seed_override
    else
        self.seed = os.time() + math.floor((love.timer.getTime() * 1e6) % 1e6)
    end
    math.randomseed(self.seed)

    local next_match = (self.match_number or 0) + 1
    local next_level = level.for_match(next_match)

    local function pick_target(rgn)
        local opts = map.opts_for(rgn)
        local size = map.region_size(rgn)
        local hi = math.min(opts.tiles_max or next_level.tiles_max, size)
        local lo = math.min(next_level.tiles_min, hi)
        if hi < 1 then return nil end
        return math.random(lo, hi)
    end

    -- Tenta gerar cluster: se a região escolhida falhar, exclui e tenta outra.
    -- match_number só incrementa quando consegue.
    local tried = {}
    local picked_region, items, num_tiles
    local n_attempts = #map.REGIONS + 1

    for _ = 1, n_attempts do
        if region then
            picked_region = region
            region = nil
        else
            local pool = {}
            for _, r in ipairs(map.REGIONS) do
                if r ~= self.region and not tried[r] then pool[#pool + 1] = r end
            end
            if #pool == 0 then
                for _, r in ipairs(map.REGIONS) do
                    if not tried[r] then pool[#pool + 1] = r end
                end
            end
            if #pool == 0 then break end
            picked_region = pool[math.random(#pool)]
        end

        local target = pick_target(picked_region)
        if target then
            items = map.pick_cluster(picked_region, target)
            if items and #items > 0 then
                num_tiles = #items
                break
            end
        end
        print(string.format("[world] cluster falhou pra %s, tentando outra", picked_region))
        tried[picked_region] = true
        items = nil
    end

    if not items then
        print("[world] FATAL: nenhuma região conseguiu gerar cluster")
        self.tiles = {}
        self.scenery = {}
        return
    end

    -- compromete a partida agora que temos um cluster válido
    self.match_number = next_match
    self.level = next_level
    apply_level_to_config(self.level)

    local num_ais = self.level.opponents

    local owner_pool = {}
    for _, o in ipairs(AI_POOL) do owner_pool[#owner_pool + 1] = o end
    mathu.shuffle(owner_pool)
    local ai_owners = {}
    for i = 1, math.min(num_ais, #owner_pool) do ai_owners[i] = owner_pool[i] end

    self.preview = {
        region       = picked_region,
        num_tiles    = num_tiles,
        num_ais      = num_ais,
        ai_owners    = ai_owners,
        match_number = self.match_number,
    }
    self.region = picked_region
    self.num_tiles = num_tiles
    self.num_ais = num_ais

    -- sorteia oferta de powers (offer_size) do pool
    local pool = powers_data.all_ids()
    mathu.shuffle(pool)
    local n_offer = math.min(config.powers.offer_size, #pool)
    self.power_offer = {}
    for i = 1, n_offer do self.power_offer[i] = pool[i] end
    self.power_chosen = false

    self:_build_match(self.preview, items)

    self.batches = {}
    self.state = "pre_match"
    self.time = 0

    print(string.format("[preview] match=%d region=%s tiles=%d ias=%d parallel=%d seed=%d",
        self.match_number, self.region, self.num_tiles, self.num_ais,
        self.level.ai.parallelism, self.seed))
end

-- Inicia a partida preparada por prepare_next_match (libera ai/input).
function World:new_match()
    if not self.preview or #self.tiles == 0 then
        self:prepare_next_match()
    end
    powers_effects.apply(self, self.power_stacks)
    self.state = "playing"
    self.time = 0
    self.batches = {}
end

-- Registra a escolha de um power do offer atual; incrementa o stack.
function World:choose_power(power_id)
    if self.state ~= "pre_match" or self.power_chosen then return end
    -- valida que o id estava na oferta atual
    local valid = false
    for _, oid in ipairs(self.power_offer) do
        if oid == power_id then valid = true break end
    end
    if not valid then return end
    self.power_stacks[power_id] = (self.power_stacks[power_id] or 0) + 1
    self.power_chosen = true
end

function World:_build_match(prev, items)
    if not items or #items == 0 then
        self.tiles = {}
        self.scenery = {}
        return
    end

    -- projetor calculado sobre os items jogáveis (mantém o cluster visível na tela)
    local project = map.build_projector(items)
    self.project = project

    -- jogáveis
    self.tiles = {}
    for i, it in ipairs(items) do
        local data = build_tile_data(it, project, i)
        self.tiles[i] = Tile.new(data)
    end

    -- adjacência geométrica entre jogáveis
    local ADJ_GEO = config.match.adjacency_threshold
    for i = 1, #items do
        for j = i + 1, #items do
            if geom.bbox_overlap(items[i].bbox, items[j].bbox, ADJ_GEO) then
                if geom.are_adjacent(items[i].polys, items[j].polys, ADJ_GEO) then
                    table.insert(self.tiles[i].neighbors, self.tiles[j])
                    table.insert(self.tiles[j].neighbors, self.tiles[i])
                end
            end
        end
    end

    -- scenery: world background (granularidade país) + resto do continente
    -- (granularidade fina). Ambos projetados pelo mesmo projetor — o cluster
    -- jogável fica do mesmo tamanho, e os vizinhos preenchem a viewport.
    self.scenery = {}
    local world_bg = map.world_background_for(self.region, project)
    for _, it in ipairs(world_bg) do
        local polys_screen = project_polys(it.polys, project)
        self.scenery[#self.scenery + 1] = { polys_screen = polys_screen }
    end
    local scenery_items = map.scenery_for(self.region, items)
    for _, it in ipairs(scenery_items) do
        local polys_screen = project_polys(it.polys, project)
        self.scenery[#self.scenery + 1] = { polys_screen = polys_screen }
    end

    -- owners via farthest-point: 1 player + N IAs
    local total = self.num_ais + 1
    local indices = {}
    for i = 1, #self.tiles do indices[i] = i end
    local picks = farthest_pick(indices, total, function(i)
        local c = self.tiles[i]
        return c.centroid.x, c.centroid.y
    end)

    if #picks >= 1 then
        local pc = self.tiles[picks[1]]
        pc:set_owner("player")    -- recalcula cap + produce_rate
        pc.troops = config.initial_troops.player
    end
    self.opponent_label = {}
    self._owners_alive  = { player = true }
    self.eliminated     = {}
    for ai_i = 1, self.num_ais do
        if picks[ai_i + 1] and prev.ai_owners[ai_i] then
            local ac = self.tiles[picks[ai_i + 1]]
            ac:set_owner(prev.ai_owners[ai_i])
            ac.troops = config.initial_troops.ai
            self.opponent_label[prev.ai_owners[ai_i]] = string.format("IA %d", ai_i)
            self._owners_alive[prev.ai_owners[ai_i]] = true
        end
    end

    -- neutrais: valor fixo (do level), sem produção. Estáticos no mapa.
    local n_troops = self.level.neutral.troops
    for _, t in ipairs(self.tiles) do
        if t.owner == "neutral" then
            t.troops = n_troops
        end
    end

    print(string.format("[match] region=%s tiles=%d ias=%d seed=%d",
        self.region, self.num_tiles, self.num_ais, self.seed))
end

function World:update(dt)
    if self.state ~= "playing" then return end
    self.time = self.time + dt
    for _, c in ipairs(self.tiles) do c:update(dt) end
    combat.update_flash_cooldowns(self, dt)

    -- batches: cada unidade é absorvida ao tocar borda do disco destino;
    -- batch some quando todas foram absorvidas
    local i = 1
    while i <= #self.batches do
        local b = self.batches[i]
        if b:update(dt) then
            table.remove(self.batches, i)
        else
            i = i + 1
        end
    end

    -- colisão entre unidades em trânsito de batches com owners diferentes:
    -- quando se cruzam no caminho, ambas morrem (mesmo owner se ignora)
    local collide_r = config.platoon.circle_radius * 2
    local collide_r2 = collide_r * collide_r
    for ai = 1, #self.batches do
        local ba = self.batches[ai]
        for bi2 = ai + 1, #self.batches do
            local bb = self.batches[bi2]
            if ba.owner ~= bb.owner then
                for _, u1 in ipairs(ba.units) do
                    if not u1.absorbed then
                        for _, u2 in ipairs(bb.units) do
                            if not u2.absorbed then
                                local dx = u1.x - u2.x
                                local dy = u1.y - u2.y
                                if dx * dx + dy * dy <= collide_r2 then
                                    u1.absorbed = true
                                    u2.absorbed = true
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- detecta owners eliminados nessa frame (sem tiles)
    local current_owners = {}
    local player_count, enemy_count = 0, 0
    for _, c in ipairs(self.tiles) do
        if c.owner == "player" then
            player_count = player_count + 1
            current_owners.player = true
        elseif c.owner ~= "neutral" then
            enemy_count = enemy_count + 1
            current_owners[c.owner] = true
        end
    end
    for owner in pairs(self._owners_alive) do
        if not current_owners[owner] then
            self.eliminated[#self.eliminated + 1] = { owner = owner, time = self.time }
            self._owners_alive[owner] = nil
        end
    end
    if self.menu_mode then
        -- Background do menu: sem player. Termina quando só sobra 1 owner
        -- não-neutral (ou nenhum), pra main_menu reciclar a partida.
        local n_owners = 0
        for _ in pairs(current_owners) do n_owners = n_owners + 1 end
        if n_owners <= 1 then self.state = "victory" end
    elseif player_count == 0 then
        self.state = "defeat"
    elseif enemy_count == 0 then
        self.state = "victory"
    end
end

function World:spawn_batch(origin, target)
    local count = origin:outgoing_count()
    if count <= 0 then return end
    origin:apply_send(count)
    table.insert(self.batches, Batch.new(origin, target, count, origin.owner))
end

function World:tile_at(x, y)
    for _, c in ipairs(self.tiles) do
        if c:point_inside(x, y) then return c end
    end
    return nil
end

return World
