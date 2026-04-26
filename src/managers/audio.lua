-- Audio manager. Auto-discovery de assets/sounds/.
--
-- Convencao: cada SUBPASTA = 1 grupo. Ex: assets/sounds/bubbles/ vira o grupo
-- "bubbles", contendo todas as variacoes (bubble_1.mp3, bubble_2.mp3, ...).
-- Pra tocar 1 aleatorio: audio.play("bubbles").
--
-- Music goes em assets/sounds/music/*.ogg, carregada como stream e em loop.
-- Silent-fail se grupo nao existir.

local M = {}

local SOUNDS_DIR = "assets/sounds"
local MUSIC_DIR = "assets/sounds/music"

local groups = {}             -- name -> { Source1, Source2, ... }
local musics = {}             -- name -> Source
local current_music = nil

local master_volume = 1.0
local music_volume = 0.6

-- volumes por grupo (multiplicado pelo master). Ajusta por som facilmente aqui.
local GROUP_VOLUMES = {
    bubbles = 0.35,
    troops  = 0.45,
}
local function vol_of(group)
    return (GROUP_VOLUMES[group] or 1.0) * master_volume
end

local function count_keys(t)
    local n = 0; for _ in pairs(t) do n = n + 1 end; return n
end

local function is_audio(name)
    return name:match("%.ogg$") or name:match("%.wav$") or name:match("%.mp3$")
end

function M.load()
    if not love.filesystem.getInfo(SOUNDS_DIR) then
        print("[audio] sem assets/sounds/")
        return
    end
    -- cada subpasta = grupo. Arquivos no root (se houver) ignorados.
    for _, group_name in ipairs(love.filesystem.getDirectoryItems(SOUNDS_DIR)) do
        local subpath = SOUNDS_DIR .. "/" .. group_name
        local info = love.filesystem.getInfo(subpath)
        if info and info.type == "directory" and group_name ~= "music" then
            local files = love.filesystem.getDirectoryItems(subpath)
            local v = vol_of(group_name)
            for _, f in ipairs(files) do
                if is_audio(f) then
                    local src = love.audio.newSource(subpath .. "/" .. f, "static")
                    src:setVolume(v)
                    groups[group_name] = groups[group_name] or {}
                    table.insert(groups[group_name], src)
                end
            end
        end
    end
    -- music
    if love.filesystem.getInfo(MUSIC_DIR) then
        for _, f in ipairs(love.filesystem.getDirectoryItems(MUSIC_DIR)) do
            if is_audio(f) then
                local src = love.audio.newSource(MUSIC_DIR .. "/" .. f, "stream")
                src:setLooping(true)
                src:setVolume(music_volume)
                local name = f:match("^(.+)%..-$") or f
                musics[name] = src
            end
        end
    end
    print(string.format("[audio] %d grupos, %d musicas", count_keys(groups), count_keys(musics)))
end

-- toca 1 som do grupo (sorteia). Silent-fail se nao existir.
function M.play(group)
    local list = groups[group]
    if not list or #list == 0 then return end
    local src = list[math.random(#list)]
    src:clone():play()
end

function M.play_music(name)
    local src = musics[name]
    if not src then return end
    if current_music and current_music ~= src then current_music:stop() end
    current_music = src
    src:setVolume(music_volume)
    if not src:isPlaying() then src:play() end
end

function M.stop_music()
    if current_music then current_music:stop(); current_music = nil end
end

function M.set_master_volume(v)
    master_volume = v
    for _, list in pairs(groups) do
        for _, s in ipairs(list) do s:setVolume(v) end
    end
end

function M.set_music_volume(v)
    music_volume = v
    for _, s in pairs(musics) do s:setVolume(v) end
end

return M
