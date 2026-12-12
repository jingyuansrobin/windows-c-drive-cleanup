---
name: windows-c-drive-cleanup
description: "Windows C 盘及多盘空间分析、缓存清理、卸载候选盘点和迁移校验。适合 C 盘满了、找大文件、查看哪些应用不用了、迁移后核对文件等任务。先做本机只读扫描，按风险列出选项，获得明确授权后再清理。"
---

# Windows 磁盘清理

使用 Windows 上的 PowerShell 7.2+。所有脚本路径相对于本技能目录。先阅读 [清理策略](references/cleanup-policy.md)。

先用 scripts/Check-Tools.ps1 检查依赖。参考 [工具说明](references/cli.md)。缺少 CLI 时可直接用 PowerShell 回退，不要自行安装或提升权限。若用户需要交互清单，用 scripts/Generate-Report.ps1；仅在指定查重范围后传 -DuplicateRoot，查重只做分组。用 -IncludeApps 加入应用清单，复查时用 -Before 传入先前快照。编号只在同一份快照有效。

1. 确定用户指定的盘符、目录和目标。只问影响操作范围的问题。默认用 scripts/Scan-Disk.ps1 扫描 C 盘，针对大的子目录再下钻。先记下可用空间。用户只问某个应用时，优先限定目录。
2. 如果目标是卸载，运行 scripts/Get-Applications.ps1。对照实际位置和用户认可的应用管理器（如 BCUninstaller）。不要运行从注册表读出的任意命令。把便携程序、项目、残留、快捷方式与已注册应用分开。
3. 为当前清单分配稳定编号。列出路径、大小、风险、建议动作和将失去的内容。不要把父目录和其子文件重复相加。说明权限错误与漏扫。只在本地处理清单，避免分享个人路径或内容。
4. 只执行已明确授权的项目。编号对应关系有变化时重新确认。浏览器缓存先预览 scripts/Clear-Cache.ps1，再用相同 Target 和 Days 执行 -Apply。不要自动绕过确认、关闭应用、提权或变更目录所有权。
5. 迁移先复制到新的独立目录，保留源。用 scripts/Test-Migration.ps1 核对相对路径和 SHA-256。失败、文件还在变化或遇到链接时停止。核验成功也不代表可删除源文件。
6. 复查目标、应用注册和各盘剩余空间，区分估计值、实际变化、跳过项和仍待确认事项。不要把缓存再生成、其他进程写入或下载变化计作精确清理量。

安装、参数与可运行示例见 [Agent 指南](README.agent.md)。
