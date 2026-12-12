# 工具来源、权限和数据口径

Windows x64，PowerShell 7.2+。命令从仓库根目录运行。脚本优先检查当前用户的 %LOCALAPPDATA%\Programs\DiskAuditTools，再查 PATH。通过 -ToolsRoot 指定自定义目录时只查该目录。请仅使用可信目录。脚本不修改 PATH 或系统代理。

| 工具 | 固定测试版本 | 接入方式 |
|---|---|---|
| [WizTree](https://diskanalyzer.com/download) | 4.34 Portable | [命令行导出](https://diskanalyzer.com/guide)，/admin=0，按 Allocated 排序 |
| [Czkawka](https://github.com/qarmin/czkawka/releases/tag/12.0.2) | 12.0.2 | dup 按内容哈希分组，关闭缓存并显式指定 -D NONE |
| [BCUninstaller](https://github.com/BCUninstaller/Bulk-Crap-Uninstaller/releases/tag/v6.3) | 6.3 Portable | BCU-console export，读取 JSON 中的名称、版本、位置和估算大小 |

依赖安装只在指定 -Apply 时联网。安装脚本下载官方固定版本，校验 scripts/Tools.ps1 中的 SHA-256，遇到不匹配、已有目录冲突或异常布局即停止，不覆盖已有工具。BCU 解压需要可读 7z 的 Windows tar。可逐个指定 -Name 安装。第三方许可独立适用，尤其注意 WizTree 的商业用途许可。代码仓库不分发二进制。

## 示例

~~~powershell
./scripts/Scan-Disk.ps1 -Root 'C:\','D:\' -Top 20
./scripts/Find-Duplicates.ps1 -Root "$HOME\Downloads" -MinBytes 10MB
./scripts/Get-Applications.ps1
./scripts/Get-Applications.ps1 -BcuJson 'D:\Reports\apps.json'
~~~

- WizTree 临时 CSV 可能较大，系统盘紧张时先扫描小目录。在普通权限下部分系统目录不可读。PowerShell 回退使用逻辑长度，两者不能直接比较。一级目录和大文件榜重叠。
- 重复组大小按文件大小乘以副本数减一估算，不代表能释放的物理空间。不同程序可能各自依赖相同内容。PowerShell 回退先按长度分组，再计算 SHA-256，文件很多时占用内存较大。
- BCU 实时导出只在已经提升权限且工具可用时运行。普通会话自动使用注册表和当前用户 Appx。也可通过 -BcuJson 导入之前导出的 JSON，显式指定的文件无法解析时直接报错。导入快照不代表最新安装状态。卸载与残留清理仍在 BCUninstaller 中逐项确认。
- 原生工具的扫描范围、链接处理和可读权限因版本而异。工具缺失或运行失败会输出警告；扫描过程请查看终端。没有发现项目不代表完全没有占用。
- 只把报告当作本地审阅材料。原始数据、应用清单、路径和编号不要提交到 Git。正常结束后脚本清理临时导出，进程强制结束时可能残留。报告由用户保留。
- 运行 ./tests/Integration.ps1 测试无工具回退。安装好 WizTree 和 Czkawka 后运行 ./tests/Integration.ps1 -Native。两套测试均使用合成 BCU 数据，不触发卸载。
