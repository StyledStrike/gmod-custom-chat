-- Restore the "hands on the ear"
-- behaviour from the default chat.
local PLAYER = FindMetaTable( "Player" )
local ENTITY = FindMetaTable( "Entity" )

PLAYER.DefaultIsTyping = PLAYER.DefaultIsTyping or PLAYER.IsTyping

local PLAYER_DefaultIsTyping = PLAYER.DefaultIsTyping
local ENTITY_GetNWBool = ENTITY.GetNWBool

function PLAYER:IsTyping()
    return ENTITY_GetNWBool( self, "IsTyping", false ) or PLAYER_DefaultIsTyping( self )
end

if SERVER then
    util.AddNetworkString( "customchat.is_typing" )

    net.Receive( "customchat.is_typing", function( _, ply )
        ply:SetNWBool( "IsTyping", net.ReadBool() )
    end )
end

if CLIENT then
    function CustomChat.SetTyping( isTyping )
        local ply = LocalPlayer()

        if ply:GetNWBool( "IsTyping" ) == isTyping then
            return
        end

        net.Start( "customchat.is_typing", false )
        net.WriteBool( isTyping )
        net.SendToServer()

        ply:SetNWBool( "IsTyping", isTyping )
    end
end
