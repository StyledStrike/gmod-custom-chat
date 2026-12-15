-- Restore the "hands on the ear"
-- behaviour from the default chat.
local PLAYER = FindMetaTable( "Player" )
local ENTITY = FindMetaTable( "Entity" )

local ENTITY_GetNWBool = ENTITY.GetNWBool

function PLAYER:IsTyping()
    return ENTITY_GetNWBool( self, "CustomChat.IsTyping", false )
end

if SERVER then
    util.AddNetworkString( "customchat.is_typing" )

    net.Receive( "customchat.is_typing", function( _, ply )
        ply:SetNWBool( "CustomChat.IsTyping", net.ReadBool() )
    end )
end

if CLIENT then
    function CustomChat.SetTyping( isTyping )
        local ply = LocalPlayer()

        if ply:GetNWBool( "CustomChat.IsTyping" ) == isTyping then
            return
        end

        net.Start( "customchat.is_typing", false )
        net.WriteBool( isTyping )
        net.SendToServer()

        ply:SetNWBool( "CustomChat.IsTyping", isTyping )
    end

    hook.Add( "ChatTextChanged", "CustomChat.ChatTextChanged", function( text )
        CustomChat.SetTyping( #text > 0 )
    end )
end
