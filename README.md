# Simulink R2020b Local

面向 Windows MATLAB R2020b 的本地工具，含 MATLAB 函数、Python 标准库实现的 stdio MCP 服务和 Codex 技能。项目独立开发，与 MathWorks 官方工具无隶属关系。

## 直接在 MATLAB 使用

先在 MATLAB 中进入本仓库目录，运行下列命令。自测会在临时目录创建一个常量和增益示例，检查副本编辑、断线回滚、预期通过和预期失败的断言。

```matlab
addpath(fullfile(pwd,'plugins','simulink-r2020b','matlab'))
addpath(fullfile(pwd,'plugins','simulink-r2020b','tests'))
sl20_test
```

针对已经由工程初始化的模型，选中子系统后可执行

```matlab
r = sl20_run('model_read',struct('model',bdroot,'scope',gcb,'depth',1))
q = sl20_run('model_check',struct('model',bdroot,'scope',gcb))
```

## 安装 Codex 本地插件

在已安装 Codex CLI、Python 3.9+ 和 MATLAB R2020b 的 Windows 机器上，将仓库放在固定位置。确认 PowerShell 中 `Get-Command matlab,python,codex` 指向正确版本。从仓库根目录运行

```powershell
.\install.ps1
codex mcp get sl20 --json
```

安装脚本根据本机路径生成本地配置，再注册本地插件源和插件。保留仓库目录。另开 Codex 会话后可使用 `$simulink-r2020b`。移除插件可用 `codex plugin remove simulink-r2020b@sl20-local`。

## 支持范围

| 工具 | 用途 |
| --- | --- |
| session_info, model_open | 启动独立 R2020b 进程，按绝对路径加载可信工程文件 |
| model_overview, model_read, model_find, model_query_params | 读取层级、连接、库链接、简单参数和块 ID |
| model_edit | 在一个已保存的 SLX 的新副本内，在单个局部作用域完成增删、配置、接线、断线 |
| model_check | 检查输入输出、悬空线、库链接状态和块矩形重叠 |
| model_simulate, model_test | 有限时长仿真，按根端口名和点分总线路径做区间 all / any 采样断言 |
| bus_read, bus_load, bus_compare | 查询、显式加载新名称、与参考 MAT 中的 Simulink.Bus 对照 |

详细参数见 [技能说明](plugins/simulink-r2020b/skills/simulink-r2020b/SKILL.md) 和 [MATLAB 测试](plugins/simulink-r2020b/tests/sl20_test.m)。运行 `python plugins/simulink-r2020b/tests/mcp_test.py` 可以测试 MCP 握手和 MATLAB 启动。可附加服务脚本路径和自建样例的路径来验证完整链路。

## 执行边界

- MCP 首次调用时启动独立 MATLAB，空闲约 30 分钟后退出。桌面工作区和 worker 独立。复杂工程可直接在初始化后的 MATLAB 里用函数入口。
- 本地服务只用标准输入输出。工具结果会返回给所连接的客户端。处理受限资料时只用获准的本地 MATLAB 环境，避免把资料传给未获授权的客户端。
- 模型、库、回调、MAT 和依赖路径都必须可信。MATLAB 进程拥有运行账号的本机权限。不要对陌生工程开放自动执行。
- 编辑器覆盖常用内置块、普通信号端口和简单参数，保留原有坐标。暂不支持 Stateflow 内部编辑、物理端口、任意库子系统重构和全图自动布线。静态检查不证明行为等价。
- 区间断言面向标量 timeseries 和总线标量叶子。空窗口及非有限值判失败。大型工程应缩小读取范围。
