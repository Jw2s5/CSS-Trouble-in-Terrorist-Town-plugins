#include <sourcemod>
#include <sdktools>

#pragma semicolon 1

public Plugin myinfo = {
    name = "[TTT] 下载管理器",
    author = "Jw2s5",
    description = "从configs/download.ini读取文件列表并自动预载和下载",
    version = "1.0",
    url = ""
};

ArrayList g_hFileList;

public void OnPluginStart()
{
    g_hFileList = new ArrayList(ByteCountToCells(256));
    LoadDownloadList();
    RegConsoleCmd("sm_download_reload", Command_ReloadDownload);
}

public void OnMapStart()
{
    PrecacheAllFiles();
}

public void OnPluginEnd()
{
    delete g_hFileList;
}

void LoadDownloadList()
{
    if (g_hFileList == null)
        g_hFileList = new ArrayList(ByteCountToCells(256));
    
    g_hFileList.Clear();
    
    char configPath[256];
    BuildPath(Path_SM, configPath, sizeof(configPath), "configs/download.ini");
    
    if (!FileExists(configPath))
    {
        LogError("[下载管理器] 配置文件不存在: %s", configPath);
        CreateDefaultConfig(configPath);
        return;
    }
    
    File hFile = OpenFile(configPath, "r");
    if (hFile == null)
    {
        LogError("[下载管理器] 无法打开配置文件: %s", configPath);
        return;
    }
    
    char line[256];
    while (hFile.ReadLine(line, sizeof(line)))
    {
        TrimString(line);
        
        if (strlen(line) == 0 || line[0] == ';' || line[0] == '#')
            continue;
        
        if (strlen(line) > 0 && line[0] == '\xEF' && line[1] == '\xBB' && line[2] == '\xBF')
        {
            for (int i = 0; i < strlen(line) - 2; i++)
                line[i] = line[i + 3];
            line[strlen(line) - 3] = '\0';
        }
        
        for (int i = 0; i < strlen(line); i++)
        {
            if (line[i] == '\\')
                line[i] = '/';
        }
        
        g_hFileList.PushString(line);
    }
    
    delete hFile;
    LogMessage("[下载管理器] 已加载 %d 个文件", g_hFileList.Length);
}

void PrecacheAllFiles()
{
    if (g_hFileList == null || g_hFileList.Length == 0)
        return;
    
    int count = g_hFileList.Length;
    LogMessage("[下载管理器] 开始预载 %d 个文件...", count);
    
    char filePath[256];
    for (int i = 0; i < count; i++)
    {
        g_hFileList.GetString(i, filePath, sizeof(filePath));
        
        if (strlen(filePath) > 0 && filePath[0] == '\xEF' && filePath[1] == '\xBB' && filePath[2] == '\xBF')
        {
            for (int j = 0; j < strlen(filePath) - 2; j++)
                filePath[j] = filePath[j + 3];
            filePath[strlen(filePath) - 3] = '\0';
        }
        
        if (strlen(filePath) == 0)
            continue;
        
        if (StrContains(filePath, "sound/") == 0)
        {
            char soundPath[256];
            strcopy(soundPath, sizeof(soundPath), filePath[6]);
            PrecacheSound(soundPath, true);
        }
        else
        {
            PrecacheModel(filePath, true);
        }
        
        AddFileToDownloadsTable(filePath);
    }
    
    LogMessage("[下载管理器] 预载完成!");
}

public Action Command_ReloadDownload(int client, int args)
{
    LoadDownloadList();
    PrecacheAllFiles();
    ReplyToCommand(client, "[下载管理器] 已重新加载并预载所有文件");
    return Plugin_Handled;
}
