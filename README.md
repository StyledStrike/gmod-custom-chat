# Custom Chat

A simple and customizable chat box that can format text, display images and emojis.

[![GLuaLint](https://github.com/StyledStrike/gmod-custom-chat/actions/workflows/glualint.yml/badge.svg)](https://github.com/FPtje/GLuaFixer)
[![Workshop Page](https://img.shields.io/endpoint.svg?url=https%3A%2F%2Fshieldsio-steam-workshop.jross.me%2F2799307109%2Fsubscriptions-text)](https://steamcommunity.com/sharedfiles/filedetails/?id=2799307109)

## Table of contents

- [Features](#features)
- [Text formatting](#text-formatting)
- [Fonts](#fonts)
- [Whitelisted sites](#whitelisted-sites)
- [Developer reference](#developer-reference)
    - [Chat channels](#chat-channels)
    - [Hooks (quick links)](#hooks-quick-links)
    - [CustomChatRegisterChannels](#customchatregisterchannels)
    - [CustomChatShouldRegisterChannel](#customchatshouldregisterchannel)
    - [CustomChatChannelRegistered](#customchatchannelregistered)
    - [CanEmbedCustomChat](#canembedcustomchat)
    - [CanFormatCustomChat](#canformatcustomchat)
    - [OverrideCustomChatTags](#overridecustomchattags)
    - [OverrideCustomChatPlayerColor](#overridecustomchatplayercolor)
    - [CustomChatBlockInput](#customchatblockinput)
    - [CustomChatHideJoinMessage](#customchathidejoinmessage)
    - [CustomChatPlayerInitialSpawn](#customchatplayerinitialspawn)
    - [Contributing](#contributing)

## Features

* Customizable
* Has built-in emojis
* Has a direct message/chat channels system
* Supports text formatting (bold, italic, fonts, code blocks, etc.)
* Embed image/audio files (Only loads from trusted websites by default)
* Find text with _Ctrl+F_
* Shows icons for prop models
* Keeps the default "hands on ear when the chat is open" behaviour
* Can be enabled/disabled at any time *(Using the `custom_chat_enable` console variable)*
* _(Admin Only)_ Set a theme to be used on your server
* _(Admin Only)_ Set custom emojis
* _(Admin Only)_ Set custom chat tags
* _(Admin Only)_ Set custom join/leave messages

---

## Text formatting

```
||Spoilers here||
*Italic text here*
**Bold text here**
***Bold & Italic text here***
$$rainbow text here$$
`line of code here`
{{block of code here}}
```block of code here```
[[Marquee-like advert here]]
[Link text Here](https://link-url-here.org)
<255,0,0>Red text here, and <0,0,255>blue text here
$255,0,0,0,100,255$(red-to-blue gradient text here)
```

## Fonts

You can change the font by typing **;fontname;** before the text.
_(A list of fonts can be found on the workshop page.)_

```;comic; This will be displayed as Comic Sans```

## Whitelisted sites

By default, the chat box will only load pictures from trusted websites. You can open a pull request to add more, or send a request [here](https://steamcommunity.com/workshop/filedetails/discussion/2799307109/3272437487156558008/).

## Developer reference

### Chat channels

Besides "All" and direct messages, channels are registered through `CustomChat.RegisterChannel`. Register them on **both server and client** (from a shared file), so both sides run the same checks:

- The server only accepts messages from players who pass `canSend`, and only sends them to players who pass `canReceive`.
- The client shows a channel tab to players who pass either check. Players who can only receive see it as read-only.
- Every message also shows up on the "All" tab, with a `[Channel name]` tag.

Only use data the client also has (teams, usergroups, networked variables) on these checks, otherwise the tabs shown to the player might not match what the server allows.

```lua
hook.Add( "CustomChatRegisterChannels", "police_channel_example", function()
    CustomChat.RegisterChannel( "police", {
        name = "Police Radio", -- Tab tooltip and tag text. Can be a language phrase.
        prefix = "POLICE", -- Text shown in the [tag] on the "All" tab. Can be a language phrase. Defaults to name (optional)
        icon = "icon16/shield.png", -- Tab icon (optional)
        tagColor = Color( 50, 100, 255 ), -- Color of the tag on the "All" tab (optional)
        textColor = Color( 200, 220, 255 ), -- Default color of the message text (optional)
        canSend = function( ply ) -- Who can send messages to this channel (optional, defaults to everyone)
            return ply:isCP()
        end,
        -- Who can see messages from this channel (optional, defaults to everyone).
        -- "speaker" is nil when the client checks if the tab should be visible.
        canReceive = function( ply, speaker )
            return ply:isCP()
        end
    } )
end )
```

Message text without its own color uses the channel's `textColor` (white by default). Custom chat tag message colors and inline `<r,g,b>` colors override it.

Set `prefix` to show a different text in the `[PREFIX]` tag on the "All" tab while keeping a longer channel `name` for the tab tooltip. It defaults to `name`.

Channel IDs can only contain letters, numbers, `_`, `-` and `:`. `global` and SteamIDs are reserved. The built-in `team` channel is registered the same way, so it can be blocked with [CustomChatShouldRegisterChannel](#customchatshouldregisterchannel).

Other functions (shared):

| Function | Description |
| --- | --- |
| `CustomChat.UnregisterChannel( id )` | Removes a channel |
| `CustomChat.GetChannel( id )` | Returns the channel data, or `nil` |
| `CustomChat.GetChannels()` | Returns all channels, in registration order |
| `CustomChat.CanSendToChannel( ply, id )` | Runs the channel's `canSend` check |
| `CustomChat.CanReceiveFromChannel( ply, id, speaker )` | Runs the channel's `canReceive` check |
| `CustomChat.ReloadChannels()` | Runs the `CustomChatRegisterChannels` hook again |

> Tabs created with the client-only `CustomChat:CreateCustomChannel` can still display messages, but the server rejects messages sent to channels that are not registered.

### Hooks (quick links)

- [CustomChatRegisterChannels](#customchatregisterchannels)
- [CustomChatShouldRegisterChannel](#customchatshouldregisterchannel)
- [CustomChatChannelRegistered](#customchatchannelregistered)
- [CanEmbedCustomChat](#canembedcustomchat)
- [CanFormatCustomChat](#canformatcustomchat)
- [OverrideCustomChatTags](#overridecustomchattags)
- [OverrideCustomChatPlayerColor](#overridecustomchatplayercolor)
- [CustomChatBlockInput](#customchatblockinput)
- [CustomChatHideJoinMessage](#customchathidejoinmessage)
- [CustomChatPlayerInitialSpawn](#customchatplayerinitialspawn)
- [PostPlayerSay](#postplayersay)

### CustomChatRegisterChannels

Runs on **both server and client** after the gamemode and all addons have loaded, and again on Lua refresh. Use it to register your channels with `CustomChat.RegisterChannel` (see [Chat channels](#chat-channels)).

Channels registered inside this hook are removed and registered again on reload. Channels registered outside of it are kept.

### CustomChatShouldRegisterChannel

Return `false` to prevent a channel from being registered. Add it on **both server and client**, otherwise the client may show a tab the server does not accept.

```lua
hook.Add( "CustomChatShouldRegisterChannel", "no_team_chat_example", function( id, data )
    -- Example: remove the built-in team chat
    if id == "team" then return false end
end )
```

### CustomChatChannelRegistered

Runs on **both server and client** after a channel was registered, with the channel `id` and its data table.

```lua
hook.Add( "CustomChatChannelRegistered", "channel_log_example", function( id, channel )
    print( "Registered chat channel: " .. channel.name )
end )
```

### CanEmbedCustomChat

You can prevent links from certain players from embedding, by using the `CanEmbedCustomChat` hook on the **client side**:

```lua
hook.Add( "CanEmbedCustomChat", "chat_embed_access_example", function( ply, url, urlType )
    -- return false to block embeds from "url"

    -- "urlType" will be one of these strings:
    -- "image", "audio", and "url" for other things

    -- Example: only allow super admins to use embeds
    if not ply:IsSuperAdmin() then return false end

    -- Example: prevent audio from embedding for everyone
    if urlType == "audio" then return false end
end )
```

### CanFormatCustomChat

You can block specific text formatting types per-player on the client using the `CanFormatCustomChat` hook. Return `false` to prevent that formatting from being applied; the text will be shown as plain text instead.

```lua
hook.Add( "CanFormatCustomChat", "format_access_example", function( ply, formatType, value )
    -- Return false to block this formatting for this player/message

    -- formatType is one of:
    -- "url", "hyperlink", "gradient", "model", "font",
    -- "italic", "bold", "bold_italic", "color", "rainbow",
    -- "advert", "emoji", "spoiler", "code_line", "code"

    -- Example: only allow admins to use gradients
    if formatType == "gradient" and not ply:IsAdmin() then
        return false
    end

    -- Example: block spoilers for everyone
    if formatType == "spoiler" then
        return false
    end

    -- Example: restrict links to super admins
    if (formatType == "url" or formatType == "hyperlink") and not ply:IsSuperAdmin() then
        return false
    end
end )
```

### OverrideCustomChatTags

You can add/override chat tags dynamically via code, using this hook on the **client side**:

```lua
hook.Add( "OverrideCustomChatTags", "custom_tags_example", function( ply )
    -- A sequential table with strings, colors or anything that can be passed to `tostring()`
    local parts = {
        color_black, "(", Color( 0, 0, 255 ), "The " .. team.GetName( ply:Team() ), color_black, ") "
    }

    -- Should we keep the original custom tags that
    -- were added on the "[Admin] Chat Tags" menu?
    -- Set this to false to only use the parts you've added in here.
    local keepOriginalParts = true

    return parts, keepOriginalParts
end )
```

### OverrideCustomChatPlayerColor

You can use this hook on the **client side** to override the colors that will be shown for player names.

```lua
hook.Add( "OverrideCustomChatPlayerColor", "custom_player_color_example", function( ply )
    -- Make the name color for dead players red.
    if not ply:Alive() then
        return Color( 255, 0, 0 )
    end

    -- If you return two colors, the player name will have a gradient/glow effect.
    if ply:IsSuperAdmin() then
        return Color( 255, 0, 0 ), Color( 0, 100, 255 )
    end

    -- Return nothing to keep the default behaviour from Custom Chat.
end )
```

### CustomChatBlockInput

You can return `true` on this hook to block the "open chat" button(s). It runs on the **client side**.

### CustomChatHideJoinMessage

You can return `true` on this hook to dynamically prevent join/leave messages from showing up. It runs on the **client side**, and gives a `data` table as a argument, that contains the same keys given by the [player_connect_client](https://wiki.facepunch.com/gmod/gameevent/player_connect_client#members) hook.

### CustomChatPlayerInitialSpawn

Runs on the **server side** after a player's initial spawn data has been gathered and broadcast to clients. Useful for reacting to join events with full absence/load-time context.

Arguments:
- `ply` — the player entity
- `steamId` — the player's SteamID string
- `color` — the team `Color` assigned to the player at spawn time
- `absenceLength` — seconds since the player was last seen on this server (`0` for first-timers)
- `timeToSpawn` — seconds the player took to load into the server

```lua
hook.Add( "CustomChatPlayerInitialSpawn", "example", function( ply, steamId, color, absenceLength, timeToSpawn )
    -- Example: print load time and absence to server console
    print( ply:Nick() .. " took " .. math.Round( timeToSpawn ) .. "s to load" )

    if absenceLength > 0 then
        print( ply:Nick() .. " was last seen " .. math.Round( absenceLength ) .. "s ago" )
    else
        print( ply:Nick() .. " joined for the first time" )
    end
end )
```

### PostPlayerSay

For getting the final contents of a chat message. Doesn't get ran if a message is blocked/edited away by PlayerSay

## Contributing

Before you open a pull request, please read [this](https://github.com/StyledStrike/gmod-custom-chat/blob/master/.github/pull_request_template.md).
