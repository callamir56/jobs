--Fixed By DevKarimi Team

fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'Your Name'
description 'ESX Job Creator System'
version '2.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/client.lua',
    'client/bossmenu.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/permissions.lua',
    'server/server.lua',
    'server/locations.lua',
    'server/bossmenu.lua'
}

dependencies {
    'es_extended',
    'ox_lib',
    'oxmysql'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

escrow_ignore {
    'config.lua'
}
