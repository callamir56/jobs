--[[
    ADMIN JOB MANAGER (client side)   /ambulance
    ------------------------------------------------------------------
    Opens the macOS-style "Job Library" panel for the same staff that can
    use the police pack's /managedepts. Access is verified again on the
    server for every single action.
]]

local managerOpen = false
local hasAccess   = false

local function Cfg()
    return Config.JobManager or {}
end

local function CloseManager()
    if not managerOpen then return end
    managerOpen = false
    LocalPlayer.state:set('emsJobManagerOpen', false, false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeJobManager' })
end

local function OpenManager()
    if managerOpen then CloseManager() return end

    -- never sit on top of the F6 field menu (both want NUI focus)
    if LocalPlayer.state.emsFieldMenuOpen then return end

    -- quick client guard (server re-checks everything anyway)
    if not hasAccess then
        hasAccess = lib.callback.await('vn_ambulance:server:jmAccess', false) == true
    end
    if not hasAccess then
        if Cfg().showDeniedMessage and ESX and ESX.ShowNotification then
            ESX.ShowNotification(Cfg().denyMessage or 'You are not allowed to open the job manager.')
        end
        if Cfg().debug then print('[vn_ambulance] job manager denied — run /amdebug for details') end
        return
    end

    managerOpen = true
    LocalPlayer.state:set('emsJobManagerOpen', true, false)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'openJobManager', myName = (PlayerData and PlayerData.name) or 'Staff' })
end

local function RegisterManagerCommand(name)
    if not name or name == '' then return end
    RegisterCommand(name, function()
        OpenManager()
    end, false)
end

-- Primary command (Config.JobManager.command, default /ambulance) plus
-- the /managedepts-style aliases: /manageambulance and /vn_ambulance
-- (plt_departments' equivalent command is /managedepts).
RegisterManagerCommand(Cfg().command or 'ambulance')
for _, alias in ipairs(Cfg().commands or {}) do
    if alias ~= (Cfg().command or 'ambulance') then
        RegisterManagerCommand(alias)
    end
end

RegisterNUICallback('jmClose', function(_, cb)
    CloseManager()
    cb({ ok = true })
end)

RegisterNUICallback('jmJobs', function(_, cb)
    local result = lib.callback.await('vn_ambulance:server:jmJobs', false) or { jobs = {} }
    cb(result)
end)

RegisterNUICallback('jmPlayers', function(_, cb)
    cb({ players = lib.callback.await('vn_ambulance:server:jmPlayers', false) or {} })
end)

RegisterNUICallback('jmCreate', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmCreateJob', false, data or {})
    cb({ success = ok == true, message = message })
end)

RegisterNUICallback('jmUpdate', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmUpdateJob', false,
        data and data.name, data and data.label)
    cb({ success = ok == true, message = message })
end)

RegisterNUICallback('jmDelete', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmDeleteJob', false, data and data.name)
    cb({ success = ok == true, message = message })
end)

RegisterNUICallback('jmSaveGrade', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmSaveGrade', false,
        data and data.name, data and data.grade, data and data.label, data and data.salary)
    cb({ success = ok == true, message = message })
end)

RegisterNUICallback('jmDeleteGrade', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmDeleteGrade', false,
        data and data.name, data and data.grade)
    cb({ success = ok == true, message = message })
end)

RegisterNUICallback('jmSetJob', function(data, cb)
    local ok, message = lib.callback.await('vn_ambulance:server:jmSetJob', false,
        data and data.playerId, data and data.job, data and data.grade)
    cb({ success = ok == true, message = message })
end)

-- refresh the cached permission when the player's group changes / on load
AddEventHandler('esx:playerLoaded', function()
    hasAccess = false
end)

AddEventHandler('esx:setGroup', function()
    hasAccess = false
end)

CreateThread(function()
    Wait(3000)
    hasAccess = lib.callback.await('vn_ambulance:server:jmAccess', false) == true
end)

CreateThread(function()
    while true do
        Wait(1000)
        if managerOpen and IsEntityDead(PlayerPedId()) then CloseManager() end
    end
end)

-- One command that explains everything: job, group, access.
RegisterCommand('amdebug', function()
    local info = lib.callback.await('vn_ambulance:server:jmWhoAmI', false) or {}
    local job  = (PlayerData and PlayerData.job) or (ESX and ESX.PlayerData and ESX.PlayerData.job) or {}

    print('================ vn_ambulance diagnostics ================')
    print(('  your job       : %s (grade %s)'):format(tostring(job.name), tostring(job.grade)))
    print(('  EMS job names  : %s'):format(table.concat(Config.JobNames or { tostring(Config.JobName) }, ', ')))
    print(('  ESX group      : %s'):format(tostring(info.group)))
    print(('  manager access : %s'):format(tostring(info.allowed)))
    print(('  allowed groups : %s'):format(table.concat(info.allowedGroups or {}, ', ')))
    print(('  F6 menu open   : %s'):format(tostring(IsEmsFieldMenuOpen and IsEmsFieldMenuOpen() or false)))
    print('  -> F6 only works when your job is one of the EMS names above.')
    print('  -> /ambulance needs an ESX group from "allowed groups" or the ACE command.ambulance.')
    print('==========================================================')
    if ESX and ESX.ShowNotification then
        ESX.ShowNotification('Diagnostics printed to the F8 console')
    end
end, false)

exports('HasJobManagerAccess', function() return hasAccess == true end)
exports('OpenJobManager', OpenManager)
exports('CloseJobManager', CloseManager)
