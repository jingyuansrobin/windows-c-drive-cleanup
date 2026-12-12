# Agent 指南 · 安装和使用 Windows 磁盘清理助手

[用户说明](README.md) · [技能入口](SKILL.md) · [清理策略](references/cleanup-policy.md) · [工具版本与来源](references/cli.md)

以下命令使用 Windows x64 上的 **PowerShell 7.2+**（`pwsh`）。从普通权限开始。按用户请求选择步骤，不要整篇顺序执行。安装技能、安装额外工具、扫描、删除、卸载是不同操作。用户只要求安装时，完成安装验证即可。

## 1. 安装或定位已有技能

先确认当前进程为 PowerShell 7，检查两个常用的 Codex 用户技能目录。其他 Agent 使用其实际支持的技能目录，也可直接从可信的仓库副本运行脚本。

~~~powershell
if (!$IsWindows -or $PSVersionTable.PSVersion -lt [version]'7.2') {
    throw 'Run in PowerShell 7.2+ on Windows'
}
$name = 'windows-c-drive-cleanup'
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { "$HOME\.codex" }
$target = Join-Path $HOME ".agents\skills\$name"
$existing = @($target, (Join-Path $codexHome "skills\$name")) |
    Where-Object { Test-Path -LiteralPath $_ }
$existing
~~~

- **已有一份**：核对 `SKILL.md`、脚本和版本。已具备所需功能就复用。旧版或自定义版先对比差异，勿覆盖本地修改。
- **已有多份**：确认 Agent 实际发现的路径。不要再克隆、自动删除或合并。
- **没有安装**：用户已要求安装且 Git 可用时执行下面的命令。Git 缺失时可将可信仓库 ZIP 解压到新目录，确保 `SKILL.md` 直接位于技能根目录，避免多套一层目录。

~~~powershell
if ($existing) { throw 'Inspect the existing installation first' }
Get-Command git -ErrorAction Stop
git clone https://github.com/jingyuansrobin/windows-c-drive-cleanup.git "$target"
if ($LASTEXITCODE -ne 0) { throw 'Clone failed' }
~~~

进入确认过的目录。如果复用其他路径，先把 `$target` 设为该目录。阅读技能入口和清理策略，检查将要执行的脚本。以下示例都从技能根目录运行。

~~~powershell
Set-Location -LiteralPath $target
Get-Content -LiteralPath .\SKILL.md, .\references\cleanup-policy.md
.\tests\Smoke.ps1
.\tests\Integration.ps1
~~~

两项测试应分别显示 `PASS` 和 `PASS Native=False`。第二项故意模拟缺失工具，出现回退警告正常。打开新会话，确认技能目录中能找到 `windows-c-drive-cleanup`。只验证了脚本时，不要声称客户端已识别技能。

## 2. 检查工具，按需安装

~~~powershell
.\scripts\Check-Tools.ps1
.\scripts\Install-Tools.ps1
~~~

第一条检查位置和版本，第二条只预览下载计划。检查到已有程序时先核对来源。缺少工具可以继续使用 PowerShell 回退。用户同意安装哪些工具，就只给 `-Name` 传哪些名称。以下示例仅安装扫描和查重工具。

~~~powershell
.\scripts\Install-Tools.ps1 -Name WizTree,Czkawka -Apply
.\scripts\Check-Tools.ps1
.\tests\Integration.ps1 -Native
~~~

第三个可选名称为 `BCU`。安装脚本下载固定版本并校验 SHA-256，不覆盖现有安装。校验失败时停止，不跳过校验。原生测试需要 WizTree 和 Czkawka，使用模拟 BCU 数据，不能证明实时导出可用。

## 3. 选择最小扫描范围

只运行用户需要的命令。路径为示例，先确认盘符和目录存在。全盘扫描可能较慢，WizTree 还会写临时 CSV。剩余空间紧张时，先查具体目录。

| 用户目标 | 运行命令 |
|---|---|
| 找 C 盘大目录和大文件 | `.\scripts\Scan-Disk.ps1 -Root 'C:\' -Top 20` |
| 同时检查多个盘 | `.\scripts\Scan-Disk.ps1 -Root 'C:\','D:\','E:\' -Top 20` |
| 只查下载目录内至少 10 MiB 的重复文件 | `.\scripts\Find-Duplicates.ps1 -Root "$HOME\Downloads" -MinBytes 10MB` |
| 盘点应用 | `.\scripts\Get-Applications.ps1` |
| 读取已有 BCU 导出 | `.\scripts\Get-Applications.ps1 -BcuJson 'D:\Reports\apps.json'` |

记录实际使用的 `Source` 和终端警告。普通权限下应用清单来自注册表和当前用户 Appx。BCU 实时导出需要已经提升的权限，不要自行提权。旧导出仅代表导出时的状态。不要执行注册表或报告里的卸载命令。

## 4. 生成报告，接收用户选择

仅查看磁盘时使用下面的基础配置。用户要求查重时，另设 `$scope.DuplicateRoot` 为一个已确认的目录。用户要求盘点全机应用时，另设 `$scope.IncludeApps = $true`。应用清单不受 `Root` 限制。

~~~powershell
$scope = @{ Root = @('C:\'); Top = 20 }
$before = .\scripts\Generate-Report.ps1 @scope
$before | Format-List Html,Snapshot,Count
~~~

- 提供 `Html` 文件的本地链接，保留 `Snapshot` 的完整路径和扫描参数。默认输出在 `%LOCALAPPDATA%\DiskAuditReports`，可用 `-OutputDirectory` 改到其他盘。不要把报告放进待查重的目录、Git 仓库或云同步目录。
- 优先说明占用大的几项、风险、建议和漏扫范围。`Entry` 与 `File` 可能重叠，禁止直接相加。重复组为理论冗余量。WizTree 使用已分配大小，PowerShell 使用逻辑大小。
- 用户发来编号时，按报告时间定位原 JSON。以下命令只回查记录。编号会随新报告重新分配。路径变化、用途不明或仅勾选而未授权操作时，先核实。

~~~powershell
$record = Get-Content -LiteralPath $before.Snapshot -Raw | ConvertFrom-Json
$record.Created
$record.Rows | Where-Object Id -in 'A001','A002' | Format-List *
~~~

## 5. 只执行已授权的动作

### 缓存

目标仅限 `EdgeDefault`、`ChromeDefault`、`DirectX`。先预览，报告 `Path`、`Candidates` 与 `CandidateBytes`。仅处理目标目录第一层、最后写入时间早于阈值的普通文件。

~~~powershell
$cache = @{ Target = 'EdgeDefault'; Days = 7 }
.\scripts\Clear-Cache.ps1 @cache
.\scripts\Clear-Cache.ps1 @cache -Apply -WhatIf
~~~

**以下命令会永久删除文件。** 仅在用户确认目标和期限、对应应用已关闭后执行。脚本会重新枚举文件。保留交互确认，不使用 `-Confirm:$false`。无法交互确认时停在预览。

~~~powershell
.\scripts\Clear-Cache.ps1 @cache -Apply
~~~

### 迁移、重复文件和卸载

迁移校验只适用于已复制、已停止写入的普通文件目录。使用互不嵌套的两个目录。

~~~powershell
.\scripts\Test-Migration.ps1 -Source 'C:\Projects\Example' -Destination 'D:\Archive\Example'
~~~

核对 `Verified` 和 `ExtraDestinationFiles`。校验失败或遇到链接时保留源文件。哈希一致不能证明应用能运行，也不授权删除原件。查重脚本只分组。卸载应走系统设置、官方卸载器或 BCUninstaller，先确认应用、依赖与存档。工具不提供按编号批量删除或卸载功能。

## 6. 复查与交付

复用原扫描范围。跨会话时从本地记录恢复 `$scope` 和旧快照路径。若之前导入过 BCU 快照，复查应用时改用新导出或重新查询，不能用同一份旧数据验证卸载。

~~~powershell
$after = .\scripts\Generate-Report.ps1 @scope -Before $before.Snapshot
$after | Format-List Html,Snapshot,Count
(Get-Content -LiteralPath $after.Snapshot -Raw | ConvertFrom-Json).Volumes
~~~

`Delta` 是同一卷两次可用字节数之差，空值表示没有可比基线。另查目标文件、应用注册或缓存结果中的 `Removed` 和 `SkippedDuringApply`。交付时分开写明已执行、跳过、仍待核实的项目，并附本地报告路径。不要上传原始报告。
