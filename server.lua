local Tunnel = module("vrp","lib/Tunnel")
local Proxy = module("vrp","lib/Proxy")
vRP = Proxy.getInterface("vRP")
vRPclient = Tunnel.getInterface("vRP")

-- Prepares
vRP._prepare("sjr/addGarage", "INSERT INTO sjr_garages(x,y,z,spawn,permission,type,vehicles) VALUES(@x,@y,@z,@spawn,@permission,@type,@vehicles)")
vRP._prepare("sjr/get_garage", "SELECT * FROM sjr_garages")

RegisterCommand("criargaragem", function(source, args, rawCommand)
    local user_id = vRP.getUserId(source)
    if vRP.hasPermission(user_id, "admin.permissao") then
        local prompt_blip = vRP.request(source, "Deseja marcar o local da <b>ENTRADA</b> na sua posição atual?", 30)
        if prompt_blip then
            local x, y, z = vRPclient.getPosition(source)
            local spawns = {}
            local adicionando = true
            
            while adicionando do
                local prompt_spawn = vRP.request(source, "Deseja configurar este local como um <b>PONTO DE SPAWN</b>?", 60)
                if prompt_spawn then
                    local sx, sy, sz = vRPclient.getPosition(source)
                    local sh = vRPclient.getHeading(source)
                    table.insert(spawns, { x = sx, y = sy, z = sz, h = sh })
                    local outro = vRP.request(source, "Deseja adicionar <b>OUTRO</b>?", 30)
                    if not outro then adicionando = false end
                else adicionando = false end
            end

            if #spawns > 0 then
                local perm = vRP.prompt(source, "Permissão (Vazio = Pública):", "")
                local gtype = vRP.prompt(source, "Tipo (public / service):", "public")
                local vehicles = (gtype ~= "public") and vRP.prompt(source, "Veículos:", "") or ""

                vRP.execute("sjr/addGarage", { x = x, y = y, z = z, spawn = json.encode(spawns), permission = (perm == "" and "publica" or perm), type = gtype, vehicles = vehicles })

                -- AVISO PARA APARECER NA HORA
                TriggerClientEvent("sjr_criargaragem:atualizar", -1)
                TriggerClientEvent("Notify", source, "sucesso", "<b>Garagem Ativada!</b> O Blip aparecerá em instantes.", 5000)
            end
        end
    end
end)

-- Export para a Skips ler

function GetDynamicGarages()
    local query = vRP.query("sjr/get_garage", {})
    local formatted = {}
    for k, v in ipairs(query) do
        local spawnsData = json.decode(v.spawn)
        local positions = {}
        for _, s in pairs(spawnsData) do 
            table.insert(positions, { ['x'] = s.x, ['y'] = s.y, ['z'] = s.z, ['h'] = s.h }) 
        end
        
        -- O ID deve ser uma string para a tabela da Skips
        local garageId = "dinamica_"..v.id
        
        formatted[garageId] = { 
            ['x'] = v.x, 
            ['y'] = v.y, 
            ['z'] = v.z, 
            ['name'] = "publica", -- Nome de um interior válido na Skips
            ['type'] = v.type or "public",
            ['vehiclePositions'] = positions,
            ['payment'] = true
        }
    end
    return formatted
end
exports('GetDynamicGarages', GetDynamicGarages)