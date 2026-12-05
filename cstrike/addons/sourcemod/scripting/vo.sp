#include <sourcemod>
#include <sdktools>
#include <morecolors>

#pragma semicolon 1

#define TTT_TAG "{green}[TTT]{default}"

public Plugin:myinfo = {
    name = "[TTT] 玩家反馈",
    author = "Jw2s5",
    description = "玩家反馈功能",
    version = "1.0",
    url = ""
}

#define VO_FOLDER "vo"
#define VO_FILE "vo.txt"

public OnPluginStart()
{
    RegConsoleCmd("sm_vo", Command_VO, "反馈: sm_vo <内容>");
    
    EnsureDirectory();
}

// ===== 确保目录存在 =====
void EnsureDirectory()
{
    char dirPath[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, dirPath, sizeof(dirPath), VO_FOLDER);
    
    if(!DirExists(dirPath))
    {
        CreateDirectory(dirPath, 511);
    }
}

// ===== 玩家反馈命令 =====
public Action Command_VO(int client, int args)
{
    if(client == 0)
    {
        PrintToServer("[反馈] 该命令只能由玩家使用");
        return Plugin_Handled;
    }
    
    if(args < 1)
    {
        CPrintToChat(client, "%s{red}用法: {yellow}!vo <反馈内容>", TTT_TAG);
        return Plugin_Handled;
    }
    
    char content[512];
    GetCmdArgString(content, sizeof(content));
    
    TrimString(content);
    
    if(strlen(content) == 0)
    {
        CPrintToChat(client, "%s{red}反馈内容不能为空！", TTT_TAG);
        return Plugin_Handled;
    }
    
    char name[MAX_NAME_LENGTH];
    char steamid[32];
    GetClientName(client, name, sizeof(name));
    GetClientAuthId(client, AuthId_Steam2, steamid, sizeof(steamid));
    
    char time[32];
    FormatTime(time, sizeof(time), "%Y-%m-%d %H:%M:%S");
    
    WriteVO(time, name, steamid, content);
    
    CPrintToChat(client, "%s{green}反馈已提交，感谢您的反馈！", TTT_TAG);
    
    LogMessage("[反馈] %s(%s): %s", name, steamid, content);
    
    return Plugin_Handled;
}

// ===== 写入反馈文件 =====
void WriteVO(const char[] time, const char[] name, const char[] steamid, const char[] content)
{
    EnsureDirectory();
    
    char filePath[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, filePath, sizeof(filePath), "%s/%s", VO_FOLDER, VO_FILE);
    
    File hFile = OpenFile(filePath, "a");
    if(hFile == null)
    {
        LogError("[反馈] 无法打开文件: %s", filePath);
        return;
    }
    
    char line[1024];
    Format(line, sizeof(line), "[%s] %s(%s): %s\n", time, name, steamid, content);
    
    hFile.WriteLine(line);
    delete hFile;
}