# AI鼠标 命令与 HTTP 参考

程序目录：`D:\AI电脑助手`；本地端口：`127.0.0.1:38675`（只绑定本机回环）。

## 命令行（`ai.exe`，或 `scripts/ai.ps1` 透传参数）

| 命令 | 说明 |
| --- | --- |
| `ai move <x> <y> [毫秒]` | AI 光标移到物理像素 (x,y)；毫秒>0 时平滑移动 |
| `ai click [left\|right\|middle] [次数]` | 在 AI 光标当前位置点击，默认左键 1 次 |
| `ai rclick` / `ai dblclick [按键]` | 在当前位置右键单击 / 双击 |
| `ai clickxy <x> <y> [按键] [次数]` | 移到 (x,y) 并点击 |
| `ai down [按键]` / `ai up [按键]` | 按下 / 松开按键，默认左键 |
| `ai drag <x1> <y1> <x2> <y2> [按键] [毫秒]` | 从 (x1,y1) 拖拽到 (x2,y2)，默认左键 300ms |
| `ai scroll <格数> [x y]` | 滚轮，正数向上、负数向下 |
| `ai key <按键> [次数]` | 组合键用 `+` 连接，如 `ctrl+c`、`alt+tab`、`ctrl+shift+esc` |
| `ai type <文字...>` | 输入文字（UTF-8，支持中文、空格、换行） |
| `ai paste <文字...>` | 写剪贴板后发送 Ctrl+V（会改剪贴板） |
| `ai shot [保存路径]` | 全屏 PNG，输出绝对路径；不写路径存到 `截图\screen_日期_时间.png` |
| `ai cursor show\|hide` | 显示 / 隐藏蓝色 AI 光标 |
| `ai status` | 服务状态 JSON |
| `ai ping` | 返回 `pong` |
| `ai window <x> <y>` | 查看该坐标下接收鼠标消息的窗口（调试） |
| `ai exit` | 退出服务与覆盖层 |

按键名：`a`~`z`、`0`~`9`、`f1`~`f24`、`enter`、`esc`、`tab`、`space`、`backspace`、`delete`、`insert`、`home`、`end`、`pageup`/`pgup`、`pagedown`/`pgdn`、`up`/`down`/`left`/`right`、`capslock`、`numlock`、`printscreen`、`pause`、`ctrl`/`alt`/`shift`/`win`、`numpad0`~`numpad9`、`minus`、`plus`、`comma`、`period`、`slash` 等。`Ctrl+Alt+Delete` 系统禁止模拟。

## HTTP 接口

- `GET /`：服务状态页（含实时画面链接）
- `GET /live`：实时屏幕网页（`<img src="/stream">`）
- `GET /stream`（或 `/video`）：MJPEG 视频流，`multipart/x-mixed-replace; boundary=frame`，每帧 JPEG，最大宽 1280
- `GET /status`：JSON 状态
- `POST /action`：动作接口，`Content-Type: application/json`，请求体为扁平 JSON
- 安全：带浏览器 `Origin` 头的请求返回 403，防止恶意网页跨站调用

### 动作字段（`POST /action`）

| action | 字段 |
| --- | --- |
| `move` | `x`、`y`（必填），`ms`（可选，默认 0） |
| `click` | `x`、`y`（可选，默认 AI 光标当前位置），`button`：`left`/`right`/`middle`，`count`（默认 1） |
| `down` / `up` | `x`、`y`（可选），`button` |
| `drag` | `x1`、`y1`、`x2`、`y2`，`button`，`ms`（默认 300） |
| `scroll` | `dy`（正数向上），`x`、`y`（可选） |
| `key` | `keys`（如 `"ctrl+c"`），`count`（默认 1） |
| `type` | `text` |
| `paste` | `text` |
| `shot` / `screenshot` | `path`（可选），`include_cursor`（默认 **true** 含 AI 光标与系统鼠标；`false` 为干净截图） |
| `cursor` | `mode`：`show` / `hide` |
| `window` | `x`、`y`（调试目标窗口） |
| `ping` / `status` / `quit` | 无参数 |

PowerShell 示例：

```powershell
Invoke-RestMethod -Uri 'http://127.0.0.1:38675/action' -Method Post -ContentType 'application/json' -Body '{"action":"move","x":500,"y":300,"ms":300}'
Invoke-RestMethod -Uri 'http://127.0.0.1:38675/action' -Method Post -ContentType 'application/json' -Body '{"action":"click","button":"left","count":1}'
Invoke-RestMethod -Uri 'http://127.0.0.1:38675/action' -Method Post -ContentType 'application/json' -Body '{"action":"type","text":"你好"}'
Invoke-RestMethod -Uri 'http://127.0.0.1:38675/status'
```

返回 JSON：`{"ok":true,"message":"..."}` 或 `{"ok":false,"error":"..."}`。

## 状态 JSON 示例

```json
{"ok":true,"status":"running","name":"AI鼠标","version":"1.0.0","port":38675,"mode":"independent","cursor":{"x":1080,"y":720,"visible":false},"real_cursor":{"x":907,"y":676},"screen":{"x":0,"y":0,"width":2160,"height":1440}}
```

- `cursor`：AI 光标（覆盖层画的蓝色箭头）位置与是否显示
- `real_cursor`：Windows 真实鼠标位置
- `screen`：虚拟桌面物理像素范围

## 实现要点

- 独立鼠标：AI 光标全屏透明置顶覆盖层自己绘制（`WS_EX_LAYERED|WS_EX_TRANSPARENT|WS_EX_TOPMOST|WS_EX_TOOLWINDOW|WS_EX_NOACTIVATE`），不调用移动系统鼠标的 API。
- 焦点与隐藏同步：AI 点击会通过 `SetForegroundWindow` 把目标窗口激活成 Windows 前台焦点窗口；AI 光标不会被 `SetCapture`/`ClipCursor` 吸到屏幕中心或锁住，但 `GetCursorInfo` 检测到系统鼠标被当前窗口/游戏隐藏时会同步隐藏 AI 光标，系统鼠标恢复显示后再恢复。
- 点击/拖拽/滚轮：`WindowFromPoint` + `ChildWindowFromPointEx` 找光标下窗口，跳过透明覆盖层；激活目标窗口后通过 `SendMessageTimeoutW` 投递 `WM_LBUTTONDOWN/UP`、`WM_MOUSEMOVE`、`WM_MOUSEWHEEL` 等窗口消息。
- 打字：`SendInput` 的键盘 Unicode/按键模式，发给当前前台窗口，不碰鼠标。
- 截图/视频流：普通 `BitBlt(SRCCOPY)`（**不用 CAPTUREBLT**）+ `DrawIconEx` 画真实鼠标 + GDI+ 画 AI 光标贴图；实时流只有存在 `/stream` 客户端时才抓帧；活动时约每 0.11 秒一帧，静止约 1.5 秒后停止，网页保持最后一帧照片。
- 看门狗：界面线程心跳 >6 秒或服务线程 >12 秒无响应，写日志 `日志\AI鼠标.log` 并 `TerminateProcess` 强制退出；心跳使用无偏中断时间，不受系统休眠影响。
- 启动内存检查：可用物理内存 <256 MB 拒绝启动，日志写入“内存不足”；可用环境变量 `AI_MOUSE_MIN_FREE_MB` 覆盖阈值。

## 已知限制与排查

- 只认 Raw Input 的全屏游戏/反作弊游戏不响应窗口消息，无法用本方案操作。
- 部分自绘/XAML 控件（系统任务栏按钮、开始菜单、UWP 等）可能不响应投递消息；用 `window x y` 检查目标窗口类名。
- 管理员权限窗口需要 AI鼠标也以管理员身份运行。
- 键盘焦点全局唯一：AI 点击会激活目标窗口，用户此时在别处打字的字符会进当前前台窗口；鼠标不受影响。
- 鼠标移动时若出现系统鼠标闪烁：确认使用的是最新 `AI鼠标.exe`（无客户端不抓屏 + 不用 CAPTUREBLT）。
- 启动失败先看 `D:\AI电脑助手\日志\AI鼠标.log`。
