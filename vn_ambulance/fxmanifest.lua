fx_version 'cerulean'
game 'gta5'
lua54 'yes'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/boss.css',
    'html/app.js',
    'html/boss.js',
    'html/macboss.css',
    'html/macboss.js',
    'html/jobmenu.css',
    'html/jobmenu.js',
    'html/swipecard.css',
    'html/swipecard.js',
    'html/jobmanager.css',
    'html/jobmanager.js',
    'html/ui.css',
    'html/img/card.png',
    'html/img/card-reader.png',
    'html/img/medikit.svg',
    'html/img/bandage.svg',
    'html/img/pill.svg',
}

shared_scripts {
    '@es_extended/imports.lua',
    '@ox_lib/init.lua',
    'shared/config.lua',
    'locales/*.lua',
}

client_scripts {
    'client/main.lua',
    'client/death.lua',
    'client/boss.lua',
    'client/revive.lua',
    -- PLT-style F6 job menu (must load last: it wraps OpenEMSJobMenu)
    'client/jobmenu.lua',
    -- admin job manager (/ambulance)
    'client/jobmanager.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/commands.lua',
    'server/main.lua',
    'server/death.lua',
    -- admin job manager callbacks (/ambulance)
    'server/jobmanager.lua',
}

dependencies {
    'es_extended',
    'ox_lib',
    'ox_inventory',
    'oxmysql',
}
