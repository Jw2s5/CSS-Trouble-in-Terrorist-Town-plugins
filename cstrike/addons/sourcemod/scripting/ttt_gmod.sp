#include <sourcemod>
#include <sdktools>

#pragma semicolon 1

public Plugin:myinfo = {
    name = "[TTT] 出生点转换",
    author = "Jw2s5",
    description = "把所有出生点转换为 GMod 起点，再转换为 T 出生点",
    version = "2.0",
    url = ""
}

int g_iStartCount = 0;

public OnPluginStart()
{
    HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
}

public OnMapStart()
{
    // 延迟 0.2 秒执行，等引擎把地图实体全部加载完毕
    CreateTimer(0.2, Timer_ConvertSpawns, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_ConvertSpawns(Handle timer)
{
    g_iStartCount = 0;
    int totalConverted = 0;

    // ===== 1. 收集所有旧出生点并转换为 info_player_start =====
    char spawnClasses[][] = {
        "info_player_terrorist",
        "info_player_counterterrorist",
        "info_player_deathmatch"
    };

    for (int c = 0; c < sizeof(spawnClasses); c++)
    {
        int ent = -1;
        while ((ent = FindEntityByClassname(ent, spawnClasses[c])) != -1)
        {
            float origin[3], angles[3];
            GetEntPropVector(ent, Prop_Send, "m_vecOrigin", origin);
            GetEntPropVector(ent, Prop_Send, "m_angRotation", angles);

            // 创建新的 info_player_start
            int newStart = CreateEntityByName("info_player_start");
            if (newStart != -1)
            {
                DispatchSpawn(newStart);
                TeleportEntity(newStart, origin, angles, NULL_VECTOR);
                totalConverted++;
            }

            // 杀掉原来的实体（彻底消灭旧出生点）
            AcceptEntityInput(ent, "Kill");
        }
    }

    // 把地图本身自带的 info_player_start 也算进去
    int ent = -1;
    while ((ent = FindEntityByClassname(ent, "info_player_start")) != -1)
    {
        g_iStartCount++;
    }
    
    g_iStartCount += totalConverted;

    if (g_iStartCount == 0)
    {
        PrintToServer("[TTT] 警告: 该地图没有任何出生点！");
        return Plugin_Stop;
    }

    PrintToServer("[TTT] 阶段一：已收集并转换为 %d 个 info_player_start", g_iStartCount);

    // ===== 2. 把所有的 info_player_start 变成 info_player_terrorist =====
    ent = -1;
    int tSpawns = 0;
    while ((ent = FindEntityByClassname(ent, "info_player_start")) != -1)
    {
        float origin[3], angles[3];
        GetEntPropVector(ent, Prop_Send, "m_vecOrigin", origin);
        GetEntPropVector(ent, Prop_Send, "m_angRotation", angles);

        int newSpawn = CreateEntityByName("info_player_terrorist");
        if (newSpawn != -1)
        {
            DispatchSpawn(newSpawn);
            TeleportEntity(newSpawn, origin, angles, NULL_VECTOR);
            tSpawns++;
        }

        // 杀掉 info_player_start，防止引擎乱用
        AcceptEntityInput(ent, "Kill");
    }

    PrintToServer("[TTT] 阶段二：已生成 %d 个 info_player_terrorist (T 出生点)", tSpawns);
    
    // 强制清理任何残留的 CT 出生点
    ent = -1;
    while ((ent = FindEntityByClassname(ent, "info_player_counterterrorist")) != -1)
    {
        AcceptEntityInput(ent, "Kill");
    }

    return Plugin_Stop;
}

public Action Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    // 有些地图每回合会重置实体，所以每回合再检查一次
    int ent = -1;
    bool hasSpawn = false;
    while ((ent = FindEntityByClassname(ent, "info_player_terrorist")) != -1)
    {
        hasSpawn = true;
        break;
    }

    // 如果发现 T 出生点没了，或者还有 CT 出生点，重新转换
    if (!hasSpawn || FindEntityByClassname(-1, "info_player_counterterrorist") != -1)
    {
        CreateTimer(0.1, Timer_ConvertSpawns, _, TIMER_FLAG_NO_MAPCHANGE);
    }
    
    return Plugin_Continue;
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    return APLRes_Success;
}