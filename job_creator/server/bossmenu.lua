--Fixed By DevKarimi Team

ESX.RegisterServerCallback('jobcreator:isBoss', function(source, cb, jobName)
    local xPlayer = ESX.GetPlayerFromId(source)
    cb(IsPlayerBoss(xPlayer, jobName))
end)
