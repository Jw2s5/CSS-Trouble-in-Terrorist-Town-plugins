#include <sourcemod>
#include <sdktools>
#include <cstrike>
#include <morecolors>
#include <TroubleinTerroristTown>

#pragma semicolon 1

public Plugin myinfo = {
    name = "[TTT] 击杀日志记录",
    author = "Jw2s5",
    description = "记录玩家击杀日志到 logs/ttt/",
    version = "1.0",
    url = ""
};

Handle g_hLogFile = INVALID_HANDLE;
char g_sLogDate[32];

public void OnPluginStart()
{
    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Pre);
    
    CreateTimer(60.0, Timer_CheckLogDate, _, TIMER_REPEAT);
    UpdateLogFile();
    
    RegConsoleCmd("sm_ttt_log", Command_ViewLog);
}

public void OnMapStart()
{
    UpdateLogFile();
}

public Action Timer_CheckLogDate(Handle timer)
{
    UpdateLogFile();
    return Plugin_Continue;
}

void GetLogPath(char[] buffer, int maxLen)
{
    char sDate[32];
    FormatTime(sDate, sizeof(sDate), "%Y-%m-%d");
    BuildPath(Path_SM, buffer, maxLen, "logs/ttt/ttt_%s.txt", sDate);
}

void UpdateLogFile()
{
    if(g_hLogFile != INVALID_HANDLE)
    {
        CloseHandle(g_hLogFile);
        g_hLogFile = INVALID_HANDLE;
    }
    
    char sDate[32];
    FormatTime(sDate, sizeof(sDate), "%Y-%m-%d");
    
    char sLogPath[256];
    GetLogPath(sLogPath, sizeof(sLogPath));
    
    if(StrEqual(g_sLogDate, sDate) && FileExists(sLogPath))
    {
        g_hLogFile = OpenFile(sLogPath, "a");
        if(g_hLogFile != INVALID_HANDLE)
        {
            return;
        }
    }
    
    strcopy(g_sLogDate, sizeof(g_sLogDate), sDate);
    
    char dirPath[256];
    BuildPath(Path_SM, dirPath, sizeof(dirPath), "logs/ttt");
    if(!DirExists(dirPath))
    {
        CreateDirectory(dirPath, 511);
    }
    
    g_hLogFile = OpenFile(sLogPath, "a");
    if(g_hLogFile == INVALID_HANDLE)
    {
        LogError("[TTT日志] 无法创建日志文件: %s", sLogPath);
    }
}

public Action Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    if(g_hLogFile == INVALID_HANDLE)
        return Plugin_Continue;
    
    int victim = GetClientOfUserId(GetEventInt(event, "userid"));
    int attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
    
    if(!TTT_IsClientValid(victim) || !TTT_IsClientValid(attacker) || victim == attacker)
        return Plugin_Continue;
    
    char weapon[32];
    GetEventString(event, "weapon", weapon, sizeof(weapon));
    
    char sTime[32];
    FormatTime(sTime, sizeof(sTime), "%H:%M:%S");
    
    char sVictimName[MAX_NAME_LENGTH], sVictimSteamID[32], sVictimRole[16];
    GetClientName(victim, sVictimName, sizeof(sVictimName));
    GetClientAuthId(victim, AuthId_Steam2, sVictimSteamID, sizeof(sVictimSteamID));
    GetRoleName(TTT_GetClientRole(victim), sVictimRole, sizeof(sVictimRole));
    
    char sAttackerName[MAX_NAME_LENGTH], sAttackerSteamID[32], sAttackerRole[16];
    GetClientName(attacker, sAttackerName, sizeof(sAttackerName));
    GetClientAuthId(attacker, AuthId_Steam2, sAttackerSteamID, sizeof(sAttackerSteamID));
    GetRoleName(TTT_GetClientRole(attacker), sAttackerRole, sizeof(sAttackerRole));
    
    WriteLogLine(sTime, sVictimName, sVictimSteamID, sVictimRole, sAttackerName, sAttackerSteamID, sAttackerRole, weapon);
    
    return Plugin_Continue;
}

void WriteLogLine(const char[] sTime, const char[] sVictimName, const char[] sVictimSteamID, const char[] sVictimRole,
                  const char[] sAttackerName, const char[] sAttackerSteamID, const char[] sAttackerRole, const char[] sWeapon)
{
    if(g_hLogFile == INVALID_HANDLE)
        return;
    
    char sLine[512];
    Format(sLine, sizeof(sLine), "[%s] %s(%s)[%s] 被 %s(%s)[%s] 的 %s 击杀\n",
            sTime,
            sVictimName, sVictimSteamID, sVictimRole,
            sAttackerName, sAttackerSteamID, sAttackerRole,
            sWeapon);
    
    WriteFileLine(g_hLogFile, sLine);
    FlushFile(g_hLogFile);
}


stock void GetRoleName(int role, char[] buffer, int maxLen)
{
    if(role == TTT_ROLE_INNOCENT)
        Format(buffer, maxLen, "平民");
    else if(role == TTT_ROLE_DETECTIVE)
        Format(buffer, maxLen, "侦探");
    else if(role == TTT_ROLE_TRAITOR)
        Format(buffer, maxLen, "叛徒");
    else
        Format(buffer, maxLen, "未知");
}

public Action Command_ViewLog(int client, int args)
{
    if(client == 0)
        return Plugin_Handled;
    
    char sPath[256];
    GetLogPath(sPath, sizeof(sPath));
    
    if(!FileExists(sPath))
    {
        CPrintToChat(client, "%s日志文件不存在", TTT_TAG);
        return Plugin_Handled;
    }
    
    CPrintToChat(client, "%s日志文件位置: %s", TTT_TAG, sPath);
    
    Handle hFile = OpenFile(sPath, "r");
    if(hFile == INVALID_HANDLE)
        return Plugin_Handled;
    
    char sLines[10][256];
    int iCount = 0;
    char sBuffer[256];
    
    while(ReadFileLine(hFile, sBuffer, sizeof(sBuffer)))
    {
        TrimString(sBuffer);
        if(strlen(sBuffer) > 0)
        {
            strcopy(sLines[iCount % 10], sizeof(sLines[]), sBuffer);
            iCount++;
        }
    }
    CloseHandle(hFile);
    
    if(iCount == 0)
    {
        CPrintToChat(client, "%s日志为空", TTT_TAG);
        return Plugin_Handled;
    }
    
    CPrintToChat(client, "%s=== 最近击杀记录 ===", TTT_TAG);
    int start = (iCount < 10) ? 0 : iCount - 10;
    for(int i = start; i < iCount; i++)
    {
        CPrintToChat(client, "%s", sLines[i % 10]);
    }
    
    return Plugin_Handled;
}
