#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <morecolors>
#include <cstrike>
#include <TroubleinTerroristTown>

#pragma semicolon 1

public Plugin:myinfo = {
    name = "[TTT] 电击枪",
    author = "Jw2s5, Modified",
    description = "TTT道具 - 电击枪",
    version = "1.8",
    url = ""
}

#define WEAPON_BASE       "weapon_p228"
#define WEAPON_SLOT       CS_SLOT_SECONDARY
#if !defined EF_NODRAW
#define EF_NODRAW         0x020
#endif

int g_ItemID;
Handle g_hFixTimer;
ConVar g_CvarRange;
ConVar g_CvarDebug;

public OnConfigsExecuted()
{
    g_ItemID = TTT_RegisterShopItem("电击枪", ITEMTYPE_WEAPON, "击中目标后立即电死（限定距离内有效）", 1, TTT_ROLE_TRAITOR, -1, 1, 0);
}

public OnPluginEnd()
{
    if(g_ItemID) TTT_RemoveShopItem(g_ItemID);

    if(g_hFixTimer != null)
    {
        delete g_hFixTimer;
        g_hFixTimer = null;
    }
}

public OnPluginStart()
{
    g_CvarRange = CreateConVar("sm_tazer_range", "235.0", "电击枪有效距离（Source 单位，16 单位 = 1 英尺）", FCVAR_NONE, true, 0.0, true, 9999.0);
    g_CvarDebug = CreateConVar("sm_tazer_debug", "0", "1 = 超出距离时在聊天框提示实际距离", FCVAR_NONE, true, 0.0, true, 1.0);

    AutoExecConfig(true, "plugin.ttt_item_tazer");

    g_hFixTimer = CreateTimer(0.25, Timer_FixViewModel, _, TIMER_REPEAT);
}

public Action Timer_FixViewModel(Handle timer)
{
    for(int client = 1; client <= MaxClients; client++)
    {
        if(!IsClientInGame(client) || !IsPlayerAlive(client))
            continue;

        int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
        if(weapon <= 0 || !IsValidEntity(weapon))
            continue;

        char classname[32];
        GetEntityClassname(weapon, classname, sizeof(classname));
        if(!StrEqual(classname, WEAPON_BASE))
            continue;

        // 1) 把玩家自带的（原版）第一人称模型取消隐藏，这就是 p228 本身的枪模
        int vm = GetEntPropEnt(client, Prop_Send, "m_hViewModel");
        if(vm > 0 && IsValidEntity(vm))
        {
            int effects = GetEntProp(vm, Prop_Send, "m_fEffects");
            if(effects & EF_NODRAW)
            {
                effects &= ~EF_NODRAW;
                SetEntProp(vm, Prop_Send, "m_fEffects", effects);
            }
        }

        // 2) 把核心插件额外造的那个“自定义视图模型”藏起来
        int ent = -1;
        while((ent = FindEntityByClassname(ent, "predicted_viewmodel")) != -1)
        {
            if(GetEntPropEnt(ent, Prop_Send, "m_hOwner") != client)
                continue;
            if(GetEntProp(ent, Prop_Send, "m_nViewModelIndex") != 1)
                continue;

            int effects = GetEntProp(ent, Prop_Send, "m_fEffects");
            if(!(effects & EF_NODRAW))
            {
                effects |= EF_NODRAW;
                SetEntProp(ent, Prop_Send, "m_fEffects", effects);
            }
        }
    }
    return Plugin_Continue;
}

public Action TTT_OnItemPurchase(int client, int ItemID)
{
    if(ItemID != g_ItemID)
        return Plugin_Continue;

    int before_weapon = GetPlayerWeaponSlot(client, WEAPON_SLOT);
    if(before_weapon != -1)
    {
        char classname[32];
        GetEntityClassname(before_weapon, classname, sizeof(classname));
        if(StrEqual(classname, WEAPON_BASE))
        {
            CPrintToChat(client, "%s您已拥有该武器！", TTT_TAG);
            return Plugin_Handled;
        }
        CS_DropWeapon(client, before_weapon, false);
    }

    // 直接给原版 p228，模型、音效全由游戏本体负责
    int wepent = GivePlayerItem(client, WEAPON_BASE);
    if(IsValidEntity(wepent))
    {
        TTT_SetWeaponClip(wepent, 3);
        TTT_SetPlayerAmmo(client, wepent, 0);
    }
    CPrintToChat(client, "%s因没有电击枪模型暂时使用p228", TTT_TAG, GetConVarFloat(g_CvarRange));

    return Plugin_Continue;
}

public Action TTT_OnTraceAttack(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &ammotype, int hitbox, int hitgroup)
{
    if(!IsClientValid(attacker) || !IsPlayerAlive(attacker))
        return Plugin_Continue;

    if(!IsClientValid(victim) || !IsPlayerAlive(victim))
        return Plugin_Continue;

    if(attacker == victim)
        return Plugin_Continue;

    char classname[32];
    GetClientWeapon(attacker, classname, sizeof(classname));
    if(!StrEqual(classname, WEAPON_BASE))
        return Plugin_Continue;

    if(damagetype & DMG_BLAST)
        return Plugin_Continue;

    float attPos[3], vicPos[3];
    GetClientAbsOrigin(attacker, attPos);
    GetClientAbsOrigin(victim, vicPos);
    float dist = GetVectorDistance(attPos, vicPos);

    if(dist > GetConVarFloat(g_CvarRange))
    {
        damage = 0.0;

        if(GetConVarBool(g_CvarDebug))
            CPrintToChat(attacker, "%s无效：目标距离 %.0f 单位，超出 %.0f 单位上限", TTT_TAG, dist, GetConVarFloat(g_CvarRange));

        return Plugin_Handled;
    }

    SDKHooks_TakeDamage(victim, inflictor, attacker, 9999.0, DMG_SHOCK);

    return Plugin_Handled;
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    return APLRes_Success;
}
