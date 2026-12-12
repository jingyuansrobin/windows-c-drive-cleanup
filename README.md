# Windows 磁盘清理助手

给 Codex 等支持 SKILL.md 的 AI Agent 使用，也可直接运行 PowerShell。把一次清理分成空间定位、应用盘点、逐项选择、执行和复查。默认只读，无需安装第三方模块。

## 快速开始

Windows + PowerShell 7.2 或更高版本。使用普通用户权限，在仓库根目录运行。私有仓库需要有访问权限的 GitHub 账号。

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

将仓库克隆到用户技能目录下的 windows-c-drive-cleanup 文件夹。若已有同名技能，请先对比，避免重复安装。新会话中可以这样提问：

> 用 $windows-c-drive-cleanup 检查 C 盘。把可清缓存、可卸载应用、建议迁移的数据分别编号，先不要删除。

详细说明见 [技能入口](SKILL.md) 与 [清理策略](references/cleanup-policy.md)。BCUninstaller 为可选辅助工具。本仓库不附带第三方程序、个人扫描结果、批量卸载脚本或 Windows Installer 补丁删除工具。导出的路径和应用清单可能包含私人信息，请保留在本机。
