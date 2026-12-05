#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <morecolors>
#include <cstrike>
#include <TroubleinTerroristTown>

public Plugin:myinfo = {
    name = "[TTT] 侦探沙鹰",
    author = "Jw2s5",
    description = "TTT道具",
    version = "1.1",
    url = ""
}


#define WEAPON_BASE "weapon_deagle"
#define WEAPON_SLOT CS_SLOT_SECONDARY

#define V_DEAGLEMODEL "models/weapons/ttt/V_g_deagle.mdl"
#define W_DEAGLEMODEL "models/weapons/ttt/w_g_deagle.mdl"
#define VModelMaterialsFolderDeagle "materials/models/weapons/v_models/g_deagle"
#define WModelMaterialsFolderDeagle "materials/models/weapons/w_models/g_deagle"
#define ModelsFolder "models/weapons/ttt"

#define CIVILIAN_ICON "materials/ttt/icon/civilian_icon.vmt"

int g_ItemID;
int v_DeagleModel;
int w_DeagleModel;
int g_iCivIcon[MAXPLAYERS + 1] = { INVALID_ENT_REFERENCE, ... };

public OnConfigsExecuted()
{
    g_ItemID = TTT_RegisterShopItem("侦探沙鹰", ITEMTYPE_WEAPON, "仅一发子弹! \n击中后显示身份并扣除叛徒228血量", 1, TTT_ROLE_DETECTIVE, -1, -1, 50);
}

public OnMapStart()
{
    TTT_AddFilesToDownloadList(VModelMaterialsFolderDeagle);
    TTT_AddFilesToDownloadList(WModelMaterialsFolderDeagle);
    TTT_AddFilesToDownloadList(ModelsFolder, "g_deagle");
    v_DeagleModel = PrecacheModel(V_DEAGLEMODEL);
    w_DeagleModel = PrecacheModel(W_DEAGLEMODEL);

    TTT_RegisterViewModel(WEAPON_BASE, v_DeagleModel);

    for(int i = 0; i <= MaxClients; i++) g_iCivIcon[i] = INVALID_ENT_REFERENCE;

    LoopValidClients(client)
    {
        OnClientPutInServer(client);
    }
}

public OnPluginEnd()
{
    if(g_ItemID) TTT_RemoveShopItem(g_ItemID);
}

public OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitchPost);
    SDKHook(client, SDKHook_WeaponDropPost, OnWeaponDropPost);

    ClearCivilianIcon(client);
    CreateTimer(0.5, Timer_CheckCivIcon, GetClientUserId(client), TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public OnClientDisconnect(int client)
{
    SDKUnhook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitchPost);
    SDKUnhook(client, SDKHook_WeaponDropPost, OnWeaponDropPost);

    ClearCivilianIcon(client);
}

public Action Timer_CheckCivIcon(Handle timer, int userid)
{
    int client = GetClientOfUserId(userid);
    if(client <= 0) return Plugin_Stop;

    int ent = EntRefToEntIndex(g_iCivIcon[client]);

    if(!IsValidEntity(ent))
    {
        g_iCivIcon[client] = INVALID_ENT_REFERENCE;
        return Plugin_Continue;
    }

    if(!IsPlayerAlive(client) || TTT_GetClientRole(client) != TTT_ROLE_INNOCENT)
    {
        ClearCivilianIcon(client);
    }

    return Plugin_Continue;
}

public OnWeaponSwitchPost(int client, int weapon)
{
    if(IsValidEntity(weapon))
    {
        char aWeapon[32];
        GetEntityClassname(weapon, aWeapon, sizeof(aWeapon));
        if(StrEqual(aWeapon, WEAPON_BASE))
        {
            //由于客户端预测，模型会闪烁，现已更换方法
            //int vm = GetEntPropEnt(client, Prop_Data, "m_hViewModel");
            //SetEntProp(vm, Prop_Send, "m_nModelIndex", v_DeagleModel);
            SetEntProp(weapon, Prop_Send, "m_iWorldModelIndex", w_DeagleModel);
        }
    }
}

public OnWeaponDropPost(int client, int weapon)
{
    if(IsValidEntity(weapon))
    {
        char aWeapon[32];
        GetEntityClassname(weapon, aWeapon, sizeof(aWeapon));
        if(StrEqual(aWeapon, WEAPON_BASE)) RequestFrame(ChangeWepModel, weapon);
    }
}

public ChangeWepModel(int weapon)
{
    SetEntProp(weapon, Prop_Send, "m_iWorldModelIndex", w_DeagleModel);
}

public Action TTT_OnItemPurchase(int client, int ItemID)
{
    if(ItemID == g_ItemID)
    {
        int before_weapon = GetPlayerWeaponSlot(client, WEAPON_SLOT);
        if(before_weapon != -1)     //如果副武器槽位有武器
        {
            char classname[32];
            GetEntityClassname(before_weapon, classname, sizeof(classname));
            if (StrEqual(classname, WEAPON_BASE))
            {
                CPrintToChat(client, "%s您已拥有该武器！请丢掉后再购买！", TTT_TAG);
                return Plugin_Handled;
            }
            else
            {
                CS_DropWeapon(client, before_weapon, false);
            }
        }
        int wepent = GivePlayerItem(client, WEAPON_BASE);
        TTT_SetWeaponClip(wepent, 1);
        TTT_SetPlayerAmmo(client, wepent, 0);
    }
    return Plugin_Continue;
}

public Action TTT_OnTraceAttack(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &ammotype, int hitbox, int hitgroup)
{
    if(IsClientValid(attacker) && IsPlayerAlive(attacker) && victim != attacker)
    {
        char aWeapon[32];
        GetClientWeapon(attacker, aWeapon, sizeof(aWeapon));
        if(StrEqual(aWeapon, WEAPON_BASE))
        {
            if(TTT_GetClientRole(victim) == TTT_ROLE_TRAITOR)
            {
                TTT_SetClientLeak(victim, true);
                damage = 99999.0 / 0.35;
                return Plugin_Changed;
            }
            else
            {
                // 打的是平民：不造成伤害，但在其头顶弹出平民图标(和侦探图标一样所有人可见)
                if(IsClientValid(victim) && TTT_GetClientRole(victim) == TTT_ROLE_INNOCENT)
                {
                    ShowCivilianIcon(victim);
                }
                return Plugin_Handled;
            }
        }
    }
    return Plugin_Continue;
}

void ShowCivilianIcon(int client)
{
    int ent = EntRefToEntIndex(g_iCivIcon[client]);
    if(IsValidEntity(ent)) return;

    ent = CreateEntityByName("env_sprite");
    if(ent <= 0) return;

    DispatchKeyValue(ent, "model", CIVILIAN_ICON);
    DispatchKeyValue(ent, "classname", "env_sprite");
    DispatchKeyValue(ent, "spawnflags", "1");
    DispatchKeyValue(ent, "scale", "0.08");
    DispatchKeyValue(ent, "rendermode", "1");
    DispatchKeyValue(ent, "rendercolor", "255 255 255");
    DispatchKeyValue(ent, "renderamt", "255");
    DispatchSpawn(ent);

    float origin[3];
    GetClientAbsOrigin(client, origin);
    origin[2] += 80.0;
    TeleportEntity(ent, origin, NULL_VECTOR, NULL_VECTOR);

    char iTarget[32];
    Format(iTarget, sizeof(iTarget), "civicon_client%d", client);
    DispatchKeyValue(client, "targetname", iTarget);

    SetVariantString(iTarget);
    AcceptEntityInput(ent, "SetParent", ent, ent);

    g_iCivIcon[client] = EntIndexToEntRef(ent);
}

void ClearCivilianIcon(int client)
{
    int ent = EntRefToEntIndex(g_iCivIcon[client]);
    if(IsValidEntity(ent)) AcceptEntityInput(ent, "Kill");
    g_iCivIcon[client] = INVALID_ENT_REFERENCE;
}
