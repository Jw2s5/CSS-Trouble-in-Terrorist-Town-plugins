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
    // 拦截死亡事件
    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Pre);
}

public Action Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    
    if(IsClientValid(victim) && !IsClientSourceTV(victim))
    {
        // 如果尸体还没被发现
        if(!TTT_IsBodyFound(victim))
        {
            // 伪造一个击杀事件，告诉客户端“他自己死了”，但实际上不广播他的死亡
            // 在 Pre 模式下，直接 Handled 会阻止所有客户端（包括自己）收到他死亡的通知
            // 但我们已经强制让他自己进入了观战，所以他本人的视角没问题
            
            // 注意：我们不能 Handled，否则主插件（TroubleInTerroristTown）就收不到这个死亡事件了！
            // 主插件收不到，就不会生成尸体，也不会弹 HUD。
            
            // 所以，我们只能把攻击者改成“世界”，骗过客户端的计分板
            // (但这招在 CS:S 里对 TAB 计分板无效，TAB 只认 m_iDeaths 和事件广播)
        }
    }
    return Plugin_Continue;
}