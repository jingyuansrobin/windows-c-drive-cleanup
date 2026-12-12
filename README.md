# Windows 磁盘清理助手

给 Codex 等支持 SKILL.md 的 AI Agent 使用，也可直接运行 PowerShell。把一次清理分成空间定位、应用盘点、逐项选择、执行和复查。默认只读，无需安装第三方模块。

## 三款 CLI 与交互报告

默认只读。可用已有工具，也可先预览缺少的依赖。详见 [工具来源、权限与回退](references/cli.md)。

~~~powershell
./scripts/Check-Tools.ps1
./scripts/Install-Tools.ps1
# 确认需要后才下载缺少的工具，已有的不会被覆盖
./scripts/Install-Tools.ps1 -Name WizTree,Czkawka,BCU -Apply
~~~

下面从下载目录开始，使用 WizTree 扫描、Czkawka 查重，并盘点全机已注册应用。普通权限下应用盘点回退到注册表与 Appx。已有 BCUninstaller 导出文件时可加 -BcuJson 指定 JSON。

~~~powershell
$scope = @{ Root = "$HOME\Downloads"; DuplicateRoot = "$HOME\Downloads"; IncludeApps = $true }
$before = ./scripts/Generate-Report.ps1 @scope
Invoke-Item -LiteralPath $before.Html

# 完成经授权的清理后，传入此前的快照
$after = ./scripts/Generate-Report.ps1 @scope -Before $before.Snapshot
Invoke-Item -LiteralPath $after.Html
~~~

报告默认写入 %LOCALAPPDATA%\DiskAuditReports，支持 -OutputDirectory。离线 HTML 可按名称、路径、编号筛选，勾选后可复制带时间的编号清单。选择仅用于讨论，每次快照单独编号。对比显示同一卷的可用空间差值，包含其他程序写入。JSON 记录详情，两个文件均含隐私，请勿上传。省略 -DuplicateRoot 和 -IncludeApps 可只看磁盘。

## 基础命令

Windows + PowerShell 7.2 或更高版本。使用普通用户权限，在仓库根目录运行。

~~~powershell
# 本地测试，使用临时文件
./tests/Smoke.ps1

# 查一个目录，或扫描多个盘
./scripts/Analyze-CDrive.ps1 -Root "$HOME\Downloads" -Top 10
./scripts/Analyze-CDrive.ps1 -Root 'C:\','D:\','E:\' -Top 20

# 按名称查看已注册应用，附带安装位置（如果有）
./scripts/Get-Apps.ps1 | Sort-Object Name | Format-Table -Wrap
~~~

扫描结果的 Free 表示所在卷可用字节，Entry 是一级目录或文件，File 是大文件。两个榜单有重叠。按逻辑长度计算，硬链接、压缩和稀疏文件会影响估算。跳过链接和不可访问的目录。全盘扫描可能耗时较长。应用清单读取常用卸载注册表及当前用户 Appx，不能保证列出所有便携程序。

## 清理缓存

~~~powershell
./scripts/Clear-Cache.ps1 -Target EdgeDefault -Days 7
./scripts/Clear-Cache.ps1 -Target EdgeDefault -Days 7 -Apply -WhatIf
~~~

可选 EdgeDefault、ChromeDefault、DirectX。只处理指定目录第一层、最后写入时间早于阈值的普通文件，不清 Cookie、历史记录或整个用户目录。确认路径和预估量，关闭对应应用。确实要永久删除时才使用以下命令，仍会请求确认。文件会重新枚举，数量可能变化。

~~~powershell
./scripts/Clear-Cache.ps1 -Target EdgeDefault -Days 7 -Apply
~~~

## 跨盘迁移校验

完成复制并停止写入后运行。源文件缺失于目标、哈希不一致、空源或目录链接都会导致校验失败。目标多出的文件会单独计数。不会复制或删除源文件。

~~~powershell
./scripts/Test-Migration.ps1 -Source 'C:\Projects\Example' -Destination 'D:\Archive\Example'
~~~

## 作为 Codex Skill 安装

执行 git clone https://github.com/jingyuansrobin/windows-c-drive-cleanup.git "$HOME/.agents/skills/windows-c-drive-cleanup"。若已有同名技能，请先对比，避免重复安装。新会话中可以这样提问：

> 用 $windows-c-drive-cleanup 检查 C 盘。把可清缓存、可卸载应用、建议迁移的数据分别编号，先不要删除。

详细说明见 [技能入口](SKILL.md) 与 [清理策略](references/cleanup-policy.md)。BCUninstaller 为可选辅助工具。本仓库不附带第三方程序、个人扫描结果、批量卸载脚本或 Windows Installer 补丁删除工具。导出的路径和应用清单可能包含私人信息，请保留在本机。
