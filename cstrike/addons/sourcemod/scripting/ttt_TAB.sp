#include <sourcemod>
#include <sdktools>
#include <cstrike>
#include <morecolors>
#include <TroubleinTerroristTown>

#pragma semicolon 1

public Plugin:myinfo = {
    name = "[TTT] TAB伪装存活",
    author = "Jw2s5",
    description = "未发现的尸体在TAB显示还活着，且不破坏引擎死亡状态",
    version = "4.0",
    url = ""
}

public OnPluginStart()
{
    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Pre);
}

public Action Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    
    if(IsClientValid(victim) && !IsClientSourceTV(victim))
    {
        if(!TTT_IsBodyFound(victim))
        {
            
        }
    }
    return Plugin_Continue;
}
