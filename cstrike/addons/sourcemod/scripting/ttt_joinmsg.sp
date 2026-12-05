#include <sourcemod>
#include <morecolors>
#include <geoip>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo = {
    name = "[TTT] 自定义进退提示",
    author = "Doubao",
    description = "屏蔽游戏自带加入/离开播报，改用自定义文案（含 SteamID、国家，管理员带标记）",
    version = "1.3",
    url = ""
}

ConVar g_cvEnable;
ConVar g_cvText;
ConVar g_cvTextAdmin;
ConVar g_cvLeaveEnable;
ConVar g_cvTextLeave;
ConVar g_cvTextLeaveAdmin;

char g_sName[MAXPLAYERS + 1][MAX_NAME_LENGTH];
char g_sSteam[MAXPLAYERS + 1][64];
char g_sSteam64[MAXPLAYERS + 1][32];
char g_sCountry[MAXPLAYERS + 1][64];
bool g_bAdmin[MAXPLAYERS + 1];
bool g_bTracked[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_cvEnable       = CreateConVar("sm_joinmsg_enable", "1", "1 = 启用自定义加入提示", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvText         = CreateConVar("sm_joinmsg_text", "{green}[加入]{default} {name} | {steamid} | {country}", "普通玩家加入文案");
    g_cvTextAdmin    = CreateConVar("sm_joinmsg_text_admin", "{red}[管理员]{default} {name} | {steamid} | {country}", "管理员加入文案");
    g_cvLeaveEnable  = CreateConVar("sm_joinmsg_leave_enable", "1", "1 = 启用自定义离开提示", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvTextLeave    = CreateConVar("sm_joinmsg_text_leave", "{orange}[离开]{default} {name} | {steamid} | {country}", "普通玩家离开文案");
    g_cvTextLeaveAdmin = CreateConVar("sm_joinmsg_text_leave_admin", "{orange}[管理员离开]{default} {name} | {steamid} | {country}", "管理员离开文案");

    AutoExecConfig(true, "plugin.ttt_joinmsg");

    HookUserMessage(GetUserMessageId("TextMsg"), OnTextMsg, true);
}

public void OnClientPostAdminCheck(int client)
{
    if(IsFakeClient(client))
        return;

    GetClientName(client, g_sName[client], sizeof(g_sName[]));

    if(!GetClientAuthId(client, AuthId_Steam2, g_sSteam[client], sizeof(g_sSteam[]), true))
    {
        if(!GetClientAuthId(client, AuthId_Steam3, g_sSteam[client], sizeof(g_sSteam[]), true))
            Format(g_sSteam[client], sizeof(g_sSteam[]), "未知");
    }

    if(!GetClientAuthId(client, AuthId_SteamID64, g_sSteam64[client], sizeof(g_sSteam64[]), true))
        Format(g_sSteam64[client], sizeof(g_sSteam64[]), "未知");

    char ip[32] = "0.0.0.0";
    GetClientIP(client, ip, sizeof(ip));
    Format(g_sCountry[client], sizeof(g_sCountry[]), "未知");
    GeoipCountry(ip, g_sCountry[client], sizeof(g_sCountry[]));

    g_bAdmin[client] = IsAdminClient(client);

    if(!g_cvEnable.BoolValue)
        return;

    g_bTracked[client] = true;

    // 延迟 1 秒再发：刚连进来的客户端此时还收不到聊天，太早发自己看不见
    CreateTimer(1.0, Timer_AnnounceJoin, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_AnnounceJoin(Handle timer, int userid)
{
    int client = GetClientOfUserId(userid);
    if(client <= 0 || !IsClientInGame(client))
        return Plugin_Stop;

    char text[256];
    if(g_bAdmin[client])
        g_cvTextAdmin.GetString(text, sizeof(text));
    else
        g_cvText.GetString(text, sizeof(text));

    FillPlaceholders(client, text, sizeof(text));
    CPrintToChatAll("%s", text);

    return Plugin_Stop;
}

public void OnClientDisconnect(int client)
{
    if(!g_bTracked[client])
        return;

    g_bTracked[client] = false;

    if(!g_cvLeaveEnable.BoolValue)
        return;

    if(g_sName[client][0] == '\0')
        return;

    char text[256];
    if(g_bAdmin[client])
        g_cvTextLeaveAdmin.GetString(text, sizeof(text));
    else
        g_cvTextLeave.GetString(text, sizeof(text));

    FillPlaceholders(client, text, sizeof(text));
    CPrintToChatAll("%s", text);
}

stock void FillPlaceholders(int client, char[] text, int maxlen)
{
    ReplaceString(text, maxlen, "{name}", g_sName[client]);
    ReplaceString(text, maxlen, "{steamid64}", g_sSteam64[client]);
    ReplaceString(text, maxlen, "{steamid}", g_sSteam[client]);
    ReplaceString(text, maxlen, "{country}", g_sCountry[client]);
}

stock bool IsAdminClient(int client)
{
    if(client <= 0 || client > MaxClients)
        return false;

    return CheckCommandAccess(client, "sm_admin", ADMFLAG_GENERIC, true);
}

public Action OnTextMsg(UserMsg msg_id, BfRead msg, const int[] players, int playersNum, bool reliable, bool init)
{
    char buffer[256];
    BfReadString(msg, buffer, sizeof(buffer));

    if(StrContains(buffer, "#Game_", false) != -1
       || StrContains(buffer, "加入了游戏", false) != -1
       || StrContains(buffer, "进入了游戏", false) != -1
       || StrContains(buffer, "正在连接", false) != -1
       || StrContains(buffer, "已连接", false) != -1
       || StrContains(buffer, "连接的服务器", false) != -1
       || StrContains(buffer, "离开了游戏", false) != -1
       || StrContains(buffer, "退出了游戏", false) != -1)
    {
        return Plugin_Handled;
    }

    return Plugin_Continue;
}
