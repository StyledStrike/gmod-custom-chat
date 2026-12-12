util.AddNetworkString( "customchat.say" )

-- Gets a list of all players who can
-- listen to messages from a "speaker".
local function GetListeners( speaker, text, channel )
    local teamOnly = channel == "team"
    local isGlobal = channel == "global"
    local listeners = {}

    for _, ply in ipairs( player.GetAll() ) do
        -- Include the speaker so send-only channels still echo back
        local canReceive = isGlobal or ply == speaker or CustomChat.CanReceiveFromChannel( ply, channel, speaker )

        if canReceive and hook.Run( "PlayerCanSeePlayersChat", text, teamOnly, ply, speaker, channel ) then
            listeners[#listeners + 1] = ply
        end
    end

    return listeners
end

local IsStringValid = CustomChat.IsStringValid
local sayCooldown = {}

net.Receive( "customchat.say", function( _, speaker )
    local playerId = speaker:SteamID()
    local nextSay = sayCooldown[playerId] or 0

    if RealTime() < nextSay then return end

    sayCooldown[playerId] = RealTime() + 0.5

    local message = net.ReadString()

    message = CustomChat.FromJSON( message )

    local text = message.text
    local channel = message.channel

    if not IsStringValid( text ) then return end
    if not IsStringValid( channel ) then return end
    if channel:len() > CustomChat.MAX_CHANNEL_ID_LENGTH then return end

    -- Channel IDs are interpolated into the client's chat JavaScript,
    -- so only allow a safe charset (alphanumeric, "_", "-", ":" for SteamIDs).
    if not channel:match( "^[%w_%-:]+$" ) then return end

    if text:len() > CustomChat.MAX_MESSAGE_LENGTH then
        text = text:Left( CustomChat.MAX_MESSAGE_LENGTH )
    end

    local teamOnly = channel == "team"
    local dmTarget = nil

    if util.SteamIDTo64( channel ) ~= "0" then
        dmTarget = player.GetBySteamID( channel )
        if not IsValid( dmTarget ) then return end
        if not CustomChat.GetConVarBool( "enable_dms" ) then return end

    elseif channel ~= "global" then
        if not CustomChat.GetChannel( channel ) then return end
        if not CustomChat.CanSendToChannel( speaker, channel ) then return end
    end

    text = CustomChat.CleanupString( text )
    text = hook.Run( "PlayerSay", speaker, text, teamOnly, channel )

    if not IsStringValid( text ) then return end

    hook.Run( "PostPlayerSay", speaker, text, teamOnly, channel, dmTarget )

    if CustomChat.GetConVarBool( "print_chats" ) then
        CustomChat.Print( "%s [%s] {%s}: %s", speaker:Nick(), speaker:SteamID(), channel, text )
    end

    if dmTarget then
        -- Send to the DM target
        message = CustomChat.ToJSON( {
            channel = speaker:SteamID(),
            text = text
        } )

        net.Start( "customchat.say", false )
        net.WriteString( message )
        net.WriteEntity( speaker )
        net.Send( dmTarget )

        -- And also relay it back to the speaker
        message = CustomChat.ToJSON( {
            channel = channel,
            text = text
        } )

        net.Start( "customchat.say", false )
        net.WriteString( message )
        net.WriteEntity( speaker )
        net.Send( speaker )

        return
    end

    hook.Run( "player_say", {
        priority = 1, -- ??
        userid = speaker:UserID(),
        text = text,
        teamonly = teamOnly and 1 or 0,
    } )

    local targets = GetListeners( speaker, text, channel )
    if #targets == 0 then return end

    message = CustomChat.ToJSON( {
        channel = channel,
        text = text
    } )

    net.Start( "customchat.say", false )
    net.WriteString( message )
    net.WriteEntity( speaker )
    net.Send( targets )
end )

hook.Add( "PlayerDisconnected", "CustomChat.SayCooldownCleanup", function( ply )
    sayCooldown[ply:SteamID()] = nil
    CustomChat:SetLastSeen( ply:SteamID(), os.time() )
end )
