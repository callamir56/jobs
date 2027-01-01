--[[
    vn_ambulance  ·  F6 JOB MENU (PLT-Departments "officer menu" design)
    ------------------------------------------------------------------
    Rules:
      * Members only. If the player is not in the ambulance job absolutely
        nothing happens — no panel, no notification, no sound.
      * No duty toggle and no vehicle spawning inside the menu. Duty is only
        possible at the hospital Shift Clock (with the swipe-card minigame).
      * Dispatch tab = live medical request queue with a status flow.
]]

local jobMenuOpen    = false
local placedObjects  = {}

local function JM()
    return Config.JobMenu or {}
end

local function JobTabs()
    local tabs = (JM().tabs) or {}
    return {
        interaction = tabs.interaction ~= false,
        dispatch    = tabs.dispatch    ~= false,
        objects     = tabs.objects     ~= false,
        poses       = tabs.poses       ~= false,
        radio       = tabs.radio       == true,
    }
end

---------------------------------------------------------------------------
-- Job helpers
---------------------------------------------------------------------------
local function GetJob()
    if PlayerData and PlayerData.job then return PlayerData.job end

    if ESX then
        if ESX.PlayerData and ESX.PlayerData.job then return ESX.PlayerData.job end
        if type(ESX.GetPlayerData) == 'function' then
            local ok, data = pcall(ESX.GetPlayerData)
            if ok and data and data.job then return data.job end
        end
    end

    return nil
end

local function IsAmbulanceMember()
    local job = GetJob()
    return job ~= nil and IsEMSJobName(job.name)
end

local function JobGrade()
    local job = GetJob()
    return tonumber(job and job.grade) or 0
end

local function NearestPlayer(maxDistance)
    local ped   = cache and cache.ped or PlayerPedId()
    local pos   = GetEntityCoords(ped)
    local best, bestDist = nil, maxDistance or 3.0

    for _, idx in ipairs(GetActivePlayers()) do
        local serverId = GetPlayerServerId(idx)
        if serverId ~= GetPlayerServerId(PlayerId()) then
            local tPed = GetPlayerPed(idx)
            if tPed ~= 0 and DoesEntityExist(tPed) then
                local dist = #(pos - GetEntityCoords(tPed))
                if dist < bestDist then best, bestDist = serverId, dist end
            end
        end
    end
    return best, bestDist
end

---------------------------------------------------------------------------
-- NUI plumbing
---------------------------------------------------------------------------
local function CloseJobMenu()
    if not jobMenuOpen then return end
    jobMenuOpen = false
    LocalPlayer.state:set('emsFieldMenuOpen', false, false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeJobMenu' })
end

local function OpenJobMenu()
    if jobMenuOpen then CloseJobMenu() return end

    -- HARD GATE: not a member -> nothing happens at all (silent for the player)
    if not IsAmbulanceMember() then
        if Config.Debug then
            local job = GetJob()
            print(('[vn_ambulance] F6 ignored: your job is "%s" (grade %s) but the EMS jobs are: %s ' ..
                   '— add your job name to Config.JobNames if this is wrong.')
                :format(tostring(job and job.name), tostring(job and job.grade),
                        table.concat(Config.JobNames or { tostring(Config.JobName) }, ', ')))
        end
        return
    end

    if LocalPlayer.state.emsJobManagerOpen then return end   -- admin panel has focus

    jobMenuOpen = true
    LocalPlayer.state:set('emsFieldMenuOpen', true, false)
    SetNuiFocus(true, true)

    local job = GetJob() or {}
    SendNUIMessage({
        action     = 'openJobMenu',
        tabs       = JobTabs(),
        poses      = (JM().poses) or {},
        objects    = (JM().objects) or {},
        playerName = (PlayerData and PlayerData.name) or 'Doctor',
        rankLabel  = job.grade_label or job.gradeLabel or job.label or 'EMS',
        myId       = GetPlayerServerId(PlayerId()),
    })
end

-- keep the previous keymapping/commands pointing at the new panel
function OpenEMSJobMenu()
    OpenJobMenu()
end

for _, cmd in ipairs(JM().commands or { 'ems', 'emsjobmenu' }) do
    RegisterCommand(cmd, function() OpenJobMenu() end, false)
end
-- single, stable key mapping name so players keep their saved F6 binding
RegisterCommand('f6', function() OpenJobMenu() end, false)
RegisterKeyMapping('emsmenu', 'Open EMS Job Menu (F6)', 'keyboard', JM().key or 'F6')

RegisterNUICallback('jobClose', function(_, cb)
    CloseJobMenu()
    cb({ ok = true })
end)

---------------------------------------------------------------------------
-- Field actions
---------------------------------------------------------------------------
local function DoRevive()
    local target = NearestPlayer(JM().reviveDistance or 3.0)
    if not target then
        ESX.ShowNotification(_U('no_patient_nearby') or 'No patient nearby')
        return
    end
    TriggerServerEvent('ambulance:server:revivePatient', target)
end

local function DoHeal()
    local target = NearestPlayer(JM().reviveDistance or 3.0)
    if not target then
        ESX.ShowNotification(_U('no_patient_nearby') or 'No patient nearby')
        return
    end
    TriggerServerEvent('ambulance:server:healPatient', target)
end

local function DoVitals()
    local target = NearestPlayer(5.0)
    if not target then
        ESX.ShowNotification(_U('no_patient_nearby') or 'No patient nearby')
        return
    end

    local ped    = GetPlayerPed(GetPlayerFromServerId(target))
    local health = GetEntityHealth(ped) - 100
    local armour = GetPedArmour(ped)
    local state  = Player(target).state

    local condition = 'STABLE'
    if state and state.isFinished then condition = 'CRITICAL'
    elseif state and state.isDowned then condition = 'DOWNED' end

    ESX.ShowNotification(('Patient #%s | %s | HP %d%% | Armour %d%%'):format(
        tostring(target), condition, math.max(0, health), armour))
end

local function DoMedbag()
    local objects = JM().objects or {}
    local chosen  = nil
    for _, obj in ipairs(objects) do
        if obj.action == 'medbag' then chosen = obj break end
    end
    chosen = chosen or objects[1]
    if not chosen then
        ESX.ShowNotification('No medical object configured')
        return
    end
    TriggerEvent('vn_ambulance:client:spawnObject', chosen)
end

RegisterNUICallback('jobAction', function(data, cb)
    local t = data and data.type

    if t == 'revive' then DoRevive()
    elseif t == 'heal' then DoHeal()
    elseif t == 'vitals' then DoVitals()
    elseif t == 'medbag' then DoMedbag()
    elseif t == 'spawn_object' then
        TriggerEvent('vn_ambulance:client:spawnObject', (JM().objects or {})[tonumber(data.index) + 1])
    elseif t == 'clear_objects' then
        TriggerEvent('vn_ambulance:client:clearObjects')
    elseif t == 'play_pose' then
        TriggerEvent('vn_ambulance:client:playPose', (JM().poses or {})[tonumber(data.index) + 1])
    end

    cb({ ok = true })
end)

---------------------------------------------------------------------------
-- Dispatch / medical requests
---------------------------------------------------------------------------
local function BuildCallList(calls, withDistance)
    local ped    = cache and cache.ped or PlayerPedId()
    local pos    = GetEntityCoords(ped)
    local now    = os.time()
    local out    = {}

    for _, call in pairs(calls or {}) do
        local distance = nil
        if withDistance and call.coords and call.coords.x then
            distance = #(pos - vector3(call.coords.x, call.coords.y, call.coords.z))
        end

        out[#out + 1] = {
            src            = call.src,
            name           = call.name,
            coords         = call.coords,
            status         = call.status or 'pending',
            acceptedBy     = call.acceptedBy,
            acceptedByName = call.acceptedByName,
            distance       = distance,
            waitSeconds    = math.max(0, now - (tonumber(call.time) or now)),
        }
    end

    if withDistance then
        table.sort(out, function(a, b) return (a.distance or 99999) < (b.distance or 99999) end)
    end
    return out
end

RegisterNUICallback('jobDispatch', function(_, cb)
    local calls = lib.callback.await('ambulance:server:getDistressCalls', false)
    cb({ calls = BuildCallList(calls, true) })
end)

RegisterNUICallback('jobAccept', function(data, cb)
    local src = tonumber(data and data.src)
    if src then TriggerServerEvent('ambulance:server:acceptDistressCall', src) end
    cb({ ok = true })
end)

RegisterNUICallback('jobMark', function(data, cb)
    local src   = tonumber(data and data.src)
    local state = (data and data.state) or 'onscene'
    if src then TriggerServerEvent('ambulance:server:markDistressCall', src, state) end
    cb({ ok = true })
end)

RegisterNUICallback('jobComplete', function(data, cb)
    local src = tonumber(data and data.src)
    if src then TriggerServerEvent('ambulance:server:completeDistressCall', src) end
    cb({ ok = true })
end)

RegisterNUICallback('jobCancel', function(data, cb)
    local src = tonumber(data and data.src)
    if src then TriggerServerEvent('ambulance:server:cancelDistressCall', src) end
    cb({ ok = true })
end)

-- live push from the server (accept / mark / cancel by other medics)
RegisterNetEvent('ambulance:client:updateDispatchCalls', function(calls)
    if jobMenuOpen then
        SendNUIMessage({ action = 'jobDispatchCalls', calls = BuildCallList(calls, true) })
    end
end)

---------------------------------------------------------------------------
-- Scene objects
---------------------------------------------------------------------------
AddEventHandler('vn_ambulance:client:spawnObject', function(obj)
    if not obj or not obj.model then return end
    if not IsAmbulanceMember() then return end

    local ped   = cache and cache.ped or PlayerPedId()
    local pos   = GetEntityCoords(ped)
    local fwd   = GetEntityForwardVector(ped)
    local spawn = pos + fwd * 1.2

    local model = type(obj.model) == 'string' and GetHashKey(obj.model) or obj.model
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 100 do Wait(10) timeout = timeout + 1 end
    if not HasModelLoaded(model) then return end

    local entity = CreateObject(model, spawn.x, spawn.y, spawn.z - 1.0, true, true, false)
    SetEntityHeading(entity, GetEntityHeading(ped))
    PlaceObjectOnGroundProperly(entity)
    FreezeEntityPosition(entity, true)
    SetEntityAsMissionEntity(entity, true, true)

    placedObjects[#placedObjects + 1] = entity
    ESX.ShowNotification((obj.label or 'Object') .. ' deployed')
end)

AddEventHandler('vn_ambulance:client:clearObjects', function()
    for _, entity in ipairs(placedObjects) do
        if DoesEntityExist(entity) then DeleteEntity(entity) end
    end
    placedObjects = {}
    ESX.ShowNotification('Scene objects removed')
end)

---------------------------------------------------------------------------
-- Poses
---------------------------------------------------------------------------
AddEventHandler('vn_ambulance:client:playPose', function(pose)
    if not pose or not pose.dict or not pose.anim then return end

    local ped = cache and cache.ped or PlayerPedId()
    RequestAnimDict(pose.dict)
    local timeout = 0
    while not HasAnimDictLoaded(pose.dict) and timeout < 100 do Wait(10) timeout = timeout + 1 end
    if not HasAnimDictLoaded(pose.dict) then return end

    TaskPlayAnim(ped, pose.dict, pose.anim, 8.0, -8.0, -1, pose.flag or 1, 0, false, false, false)

    CreateThread(function()
        while true do
            Wait(200)
            if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then break end
            if not IsEntityPlayingAnim(ped, pose.dict, pose.anim, 3) then break end
        end
        ClearPedTasks(ped)
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, entity in ipairs(placedObjects) do
        if DoesEntityExist(entity) then DeleteEntity(entity) end
    end
end)

---------------------------------------------------------------------------
-- SWIPE CARD DUTY (1:1 with plt_departments, own ambulance logic)
-- Only reachable from the hospital Shift Clock — never from the menu.
---------------------------------------------------------------------------
local swipeCallback = nil
local swipeActive   = false

function StartSwipeCard(onSuccess)
    if swipeActive then return end
    swipeActive   = true
    swipeCallback = onSuccess

    SetNuiFocus(true, true)

    local l = JM().swipeLabels or {}
    SendNUIMessage({
        action = 'startSwipeMinigame',
        labels = {
            instructions = l.instructions or 'SWIPE CARD TO LOG IN/OUT',
            waiting      = l.waiting      or 'WAITING...',
            accepted     = l.accepted     or 'ACCEPTED',
            invalid      = l.invalid      or 'INVALID SWIPE',
        }
    })
end

exports('StartSwipeCard', StartSwipeCard)

RegisterNUICallback('swipeSuccess', function(_, cb)
    swipeActive = false
    SetNuiFocus(false, false)

    local done = swipeCallback
    swipeCallback = nil
    if done then done() end

    cb({ ok = true })
end)

RegisterNUICallback('closeSwipe', function(_, cb)
    swipeActive   = false
    swipeCallback = nil
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

local baseToggleDuty = ToggleDuty

function ToggleDuty()
    if not IsAmbulanceMember() then return end
    if not JM().swipeCard then
        if type(baseToggleDuty) == 'function' then baseToggleDuty() end
        return
    end
    StartSwipeCard(function()
        if type(baseToggleDuty) == 'function' then baseToggleDuty() end
    end)
end

---------------------------------------------------------------------------
-- Safety: close the panel when the player dies or changes job
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        Wait(1000)
        if jobMenuOpen and (IsEntityDead(PlayerPedId()) or not IsAmbulanceMember()) then
            CloseJobMenu()
        end
    end
end)

function IsEmsFieldMenuOpen()
    return jobMenuOpen == true
end

exports('OpenJobMenu', OpenJobMenu)
exports('CloseJobMenu', CloseJobMenu)
