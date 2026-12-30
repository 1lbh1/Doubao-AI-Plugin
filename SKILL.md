---
name: ai-computer-mouse
description: AI鼠标（独立光标）：用一只单独的蓝色 AI 鼠标操作 Windows 电脑——移动 AI 光标、点击/双击/右键、拖拽、滚动、输入文字和快捷键、截图，并查看实时屏幕画面。当用户要求“帮我点一下/移动鼠标/操作电脑/在屏幕上打字/点某个按钮/截图/看看当前屏幕/实时看屏幕”，或提到 AI鼠标、独立鼠标、第二个鼠标、电脑控制时使用。AI 光标由全屏透明覆盖层单独绘制，通过窗口消息把点击投递给目标窗口，不移动用户真实的系统鼠标；只认 Raw Input 的游戏或个别自绘/XAML 界面可能不响应。
---

# AI 电脑鼠标

用一套本地程序（`D:\AI电脑助手`）给用户增加一只**独立的蓝色 AI 鼠标**：AI 光标自己移动、点击、滚动、拖拽、打字、截图，用户的真实鼠标仍可同时正常使用，两者互不打架。

## 固定路径与端口

- 程序目录：`D:\AI电脑助手`
  - `AI鼠标.exe`：接收端（覆盖层 + 本地 HTTP 服务 + 实时屏幕流 + 看门狗）
  - `ai.exe`：命令行客户端（发送端）
  - `使用说明.md`：面向用户的完整说明
  - `日志\AI鼠标.log`：运行/报错日志
- 本地 HTTP：`http://127.0.0.1:38675`（只绑定本机回环）
  - 实时画面网页：`http://127.0.0.1:38675/live`
  - MJPEG 视频流：`http://127.0.0.1:38675/stream`
  - 状态：`GET /status`；动作：`POST /action`（JSON）

## 使用流程

1. **调用本技能目录下的 `scripts/ai.ps1`**（通过 PowerShell 工具），它会在服务没启动时自动启动 `AI鼠标.exe` 并等待就绪；也可以直接调用 `D:\AI电脑助手\ai.exe`（服务已启动时）。
2. 先执行 `status` 获取屏幕尺寸和两个光标位置：`cursor` 是 AI 光标，`real_cursor` 是用户真实鼠标；坐标都是**屏幕物理像素**（例如 2160×1440）。
3. 按任务组合命令：先 `move` 到目标坐标（可加毫秒平滑移动），再 `click` / `drag` / `scroll` / `type`。
4. 操作后用 `shot <路径>` 截图，并用 Read 查看图片确认结果（默认截图包含蓝色 AI 光标和系统鼠标）。
5. 不要主动 `exit` 服务，除非用户要求关闭。

PowerShell 调用示例（技能目录以下用 `<skill>` 表示当前技能文件夹）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>\scripts\ai.ps1" status
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>\scripts\ai.ps1" move 500 400 300
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>\scripts\ai.ps1" click
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>\scripts\ai.ps1" shot "D:\AI电脑助手\截图\check.png"
```

## 命令速查（`ai.exe` / `ai.ps1` 的参数相同）

| 命令 | 作用 |
| --- | --- |
| `move <x> <y> [毫秒]` | 移动 AI 光标；毫秒>0 时平滑移动 |
| `click [left\|right\|middle] [次数]` | 在 AI 光标当前位置点击，默认左键 1 次 |
| `rclick` / `dblclick [按键]` | 右键单击 / 双击 |
| `clickxy <x> <y> [按键] [次数]` | 移动到 (x,y) 再点击 |
| `down [按键]` / `up [按键]` | 在当前位置按下 / 松开按键（默认左键） |
| `drag <x1> <y1> <x2> <y2> [按键] [毫秒]` | 按住拖拽 |
| `scroll <格数> [x y]` | 滚轮，正数向上、负数向下 |
| `key <按键> [次数]` | 如 `ctrl+c`、`alt+tab`、`enter`、`f5`、`win` |
| `type <文字...>` | 输入文字（支持中文、空格、换行） |
| `paste <文字...>` | 写剪贴板后按 Ctrl+V 粘贴（会改用户剪贴板） |
| `shot [保存路径]` | 截全屏存 PNG，输出绝对路径；默认含 AI 光标和系统鼠标 |
| `cursor show\|hide` | 显示 / 隐藏蓝色 AI 光标 |
| `status` | 返回 JSON：`cursor`、`real_cursor`、`screen`、`mode` |
| `ping` | 在线返回 `pong` |
| `window <x> <y>` | 调试：查看该坐标下将被投递鼠标消息的窗口 |
| `exit` | 关闭服务并退出覆盖层 |

关键规则：

- 坐标以 `status` 返回的 `screen.width/height` 为准；可结合 `shot` 截图换算。
- **键盘输入发给当前前台窗口**：先用 AI 光标 `click` 目标输入框/窗口（程序会自动激活目标窗口），再 `type` / `key` / `paste`。
- 点击/滚轮不会移动用户真实鼠标；只有键盘是全局焦点共享，若用户同时在其他窗口打字，字会进当前前台窗口。
- `type` 仅支持能在文本框里输入的内容；不要用它发送危险快捷键（如删文件前的确认操作需先截图核对）。

## 实时屏幕与限制

- 浏览器打开 `http://127.0.0.1:38675/live` 可实时看到屏幕（含 AI 光标和系统鼠标）。只有有人看流时才抓帧；系统鼠标或 AI 有动作时连续刷新，两边静止约 1.5 秒后停止抓帧，页面保持最后一帧照片；再动立刻恢复。
- 纯用户态“第二鼠标”无法操作只认 Raw Input 的全屏游戏/反作弊游戏，个别自绘/XAML 控件（部分系统任务栏按钮、开始菜单、UWP）也可能不响应窗口消息；遇到点不动时先 `window <x> <y>` 查目标窗口，必要时改用其他方式（如启动程序、发快捷键）并告知用户。
- AI 光标是独立覆盖层，不会被窗口的 `SetCapture` / `ClipCursor` 吸到中心或锁住；但检测到系统鼠标被当前窗口/游戏隐藏时（如 Minecraft 捕获鼠标），AI 光标会同步自动隐藏，系统鼠标恢复显示时它也会恢复。
- 管理员权限窗口：若目标程序以管理员身份运行，AI鼠标也需要以管理员身份运行（让用户右键“以管理员身份运行” `启动AI鼠标.bat`）。
- 启动内存不足（<256 MB 可用物理内存）会拒绝启动并写入 `日志\AI鼠标.log`；程序有看门狗，界面线程卡死 >6 秒或服务线程 >12 秒会写日志并强制退出。

完整参数、HTTP 接口示例与常见问题见 `references/commands.md`。
