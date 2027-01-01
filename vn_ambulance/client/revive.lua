
RegisterNetEvent('ambulance:client:revive', function()
    DoRevive()
    ESX.ShowNotification(_U('revived_by_admin'))
end)

CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/' .. (Config.ReviveCommand or 'revive'),
        'Revive yourself or another player (staff only)',
        { { name = 'id', help = 'Player ID (empty = yourself)' } })
end)
