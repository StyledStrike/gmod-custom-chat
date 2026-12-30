--[[
    Register channels from a shared file, so both realms run the same checks.
    Checks should only use data the client also has (teams, usergroups, networked vars).

    hook.Add( "CustomChatRegisterChannels", "MyAddon.Channels", function()
        CustomChat.RegisterChannel( "police", {
            name = "Police Radio",
            prefix = "POLICE", -- text shown in the [Police Radio] tag on the "All" tab, defaults to name
            icon = "icon16/shield.png",
            tagColor = Color( 50, 100, 255 ), -- color of the [Police Radio] tag on the "All" tab
            textColor = Color( 200, 220, 255 ), -- default color of the message text
            canSend = function( ply ) return ply:isCP() end,
            canReceive = function( ply, speaker ) return ply:isCP() end -- speaker is nil for tab visibility checks
        } )
    end )

    Return false from "CustomChatShouldRegisterChannel( id, data )" to block a channel.
]]

CustomChat.Channels = CustomChat.Channels or {}

local Channels = CustomChat.Channels

Channels.byId = Channels.byId or {}
Channels.order = Channels.order or {}

local isRunningHook = false

function CustomChat.IsValidChannelId( id )
    if type( id ) ~= "string" or id == "" then return false end
    if id == "global" then return false end
    if id:len() > CustomChat.MAX_CHANNEL_ID_LENGTH then return false end

    -- IDs are interpolated into the chat's JavaScript
    if not id:match( "^[%w_%-:]+$" ) then return false end

    -- SteamIDs are reserved for DMs
    if util.SteamIDTo64( id ) ~= "0" then return false end

    return true
end

--- Returns false if blocked by the "CustomChatShouldRegisterChannel" hook.
function CustomChat.RegisterChannel( id, data )
    if not CustomChat.IsValidChannelId( id ) then
        error( "CustomChat.RegisterChannel: invalid or reserved channel ID: " .. tostring( id ), 2 )
    end

    data = data or {}

    if data.canSend ~= nil and type( data.canSend ) ~= "function" then
        error( "CustomChat.RegisterChannel: canSend must be a function", 2 )
    end

    if data.canReceive ~= nil and type( data.canReceive ) ~= "function" then
        error( "CustomChat.RegisterChannel: canReceive must be a function", 2 )
    end

    if data.prefix ~= nil and type( data.prefix ) ~= "string" then
        error( "CustomChat.RegisterChannel: prefix must be a string", 2 )
    end

    for _, colorKey in ipairs( { "tagColor", "textColor" } ) do
        local color = data[colorKey]

        if color ~= nil and not ( istable( color ) and isnumber( color.r ) and isnumber( color.g ) and isnumber( color.b ) ) then
            error( "CustomChat.RegisterChannel: " .. colorKey .. " must be a Color", 2 )
        end
    end

    if hook.Run( "CustomChatShouldRegisterChannel", id, data ) == false then
        return false
    end

    local channel = {}

    for k, v in pairs( data ) do
        channel[k] = v
    end

    channel.id = id
    channel.name = type( data.name ) == "string" and data.name or id
    channel._fromHook = isRunningHook

    if not Channels.byId[id] then
        Channels.order[#Channels.order + 1] = id
    end

    Channels.byId[id] = channel

    hook.Run( "CustomChatChannelRegistered", id, channel )

    return true
end

function CustomChat.UnregisterChannel( id )
    if not Channels.byId[id] then return end

    Channels.byId[id] = nil
    table.RemoveByValue( Channels.order, id )
end

function CustomChat.GetChannel( id )
    return Channels.byId[id]
end

function CustomChat.GetChannels()
    local list = {}

    for _, id in ipairs( Channels.order ) do
        list[#list + 1] = Channels.byId[id]
    end

    return list
end

local function RunCheck( channel, key, ply, speaker )
    local func = channel[key]
    if not func then return true end

    local success, result = pcall( func, ply, speaker )

    if not success then
        ErrorNoHalt( ( "[Custom Chat] %s check for channel '%s' failed: %s\n" ):format( key, channel.id, tostring( result ) ) )
        return false
    end

    return result and true or false
end

function CustomChat.CanSendToChannel( ply, id )
    local channel = Channels.byId[id]
    if not channel then return false end

    return RunCheck( channel, "canSend", ply )
end

--- Without a speaker, this checks if "ply" has access to the channel at all.
function CustomChat.CanReceiveFromChannel( ply, id, speaker )
    local channel = Channels.byId[id]
    if not channel then return false end

    return RunCheck( channel, "canReceive", ply, speaker )
end

--- Channels registered outside of the hook are kept.
function CustomChat.ReloadChannels()
    for i = #Channels.order, 1, -1 do
        local id = Channels.order[i]

        if Channels.byId[id]._fromHook then
            Channels.byId[id] = nil
            table.remove( Channels.order, i )
        end
    end

    isRunningHook = true
    local success, err = pcall( hook.Run, "CustomChatRegisterChannels" )
    isRunningHook = false

    if not success then
        ErrorNoHalt( "[Custom Chat] Error while registering channels: " .. tostring( err ) .. "\n" )
    end

    Channels.initialized = true
end

hook.Add( "CustomChatRegisterChannels", "CustomChat.BuiltInChannels", function()
    CustomChat.RegisterChannel( "team", {
        name = "custom_chat.channel.team",
        icon = CustomChat.TEAM_CHAT_ICON,
        tagColor = Color( 20, 160, 35 ),

        canReceive = function( ply, speaker )
            return speaker == nil or ply:Team() == speaker:Team()
        end
    } )
end )

-- After the gamemode and all addons have loaded
hook.Add( "Initialize", "CustomChat.RegisterChannels", function()
    CustomChat.ReloadChannels()
end )

-- Lua refresh
if Channels.initialized then
    CustomChat.ReloadChannels()
end
