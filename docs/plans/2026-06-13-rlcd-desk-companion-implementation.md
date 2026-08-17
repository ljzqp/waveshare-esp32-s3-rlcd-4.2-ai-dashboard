# RLCD 桌面小伙伴实现计划

> **给后续执行 Agent：** 如果按这份计划实现，必须使用 `superpowers:executing-plans`，并按任务逐步执行、逐步验证。

**目标：** 做一个第一版桌面信息屏，用微雪 ESP32-S3-RLCD-4.2 展示今天的飞书日程、待办数量、天气、电量和 AI Coding 状态，并支持会议提醒。

**整体架构：** Mac 上运行一个本地服务，负责获取数据、判断提醒、渲染 `400 x 300` 黑白画面。ESP32 连接 Wi-Fi，从 Mac 拉取画面并显示到 RLCD，同时读取电量、监听 KEY 按键，并把确认操作回传给 Mac。

**技术栈：**

- Mac 本地服务：Python 3、FastAPI、Pillow、飞书 CLI、天气 API。
- ESP32 固件：Arduino、微雪官方 U8G2 示例、WiFi、HTTPClient、KEY 按键、电池 ADC。
- 数据格式：Mac 返回 `400 x 300` 的 1-bit 黑白位图，ESP32 直接画到屏幕。

---

## 阶段 0：确认硬件和官方示例能跑

### 任务 0.1：烧录官方 U8G2 示例

**参考资料：**

- 微雪官方仓库：`waveshareteam/ESP32-S3-RLCD-4.2`
- 官方示例：`02_Example/Arduino/10_U8G2_Test`

**步骤：**

1. 安装 Arduino IDE。
2. 安装 ESP32 Arduino 开发板包，版本需要 `arduino-esp32 >= 3.3.0`。
3. 下载微雪 ESP32-S3-RLCD-4.2 官方示例包或 GitHub 仓库。
4. 按微雪文档配置 Arduino 工具参数，重点确认：
   - 芯片是 ESP32-S3。
   - Flash 是 16MB。
   - PSRAM 已启用。
   - USB CDC 根据示例要求启用。
5. 打开 `10_U8G2_Test`。
6. 用 USB-C 连接开发板。
7. 编译并烧录。

**成功标准：**

- 屏幕能刷新。
- 屏幕能显示文字、线条或图形。
- 串口监视器没有明显异常。

**失败处理：**

- 如果烧录失败，按住 `BOOT`，重新插电，再烧录。
- 如果屏幕空白，优先检查 Arduino 工具配置和库版本。
- 插线和换电池时不要按压屏幕本体，只扶板子边缘。

### 任务 0.2：确认屏幕方向

**步骤：**

1. 观察官方示例显示方向。
2. 确认适合桌面摆放的是横屏 `400 x 300` 还是竖屏 `300 x 400`。
3. 第一版默认按横屏 `400 x 300` 做。
4. 如果物理摆放方向不同，优先在 Mac 渲染端旋转画面，不急着改 ESP32 屏幕驱动。

**成功标准：**

- 明确第一版使用 `400 x 300` 横屏。

---

## 阶段 1：Mac 端生成静态预览图

### 任务 1.1：创建 Mac 渲染器工程

**准备创建的文件：**

- `work/rlcd_companion/server/app.py`
- `work/rlcd_companion/server/renderer.py`
- `work/rlcd_companion/server/models.py`
- `work/rlcd_companion/server/requirements.txt`
- `work/rlcd_companion/server/tests/test_renderer.py`

**依赖：**

```text
fastapi
uvicorn
pillow
pytest
httpx
```

**核心常量：**

```python
SCREEN_W = 400
SCREEN_H = 300
BITMAP_BYTES = (SCREEN_W // 8) * SCREEN_H  # 15000
```

**核心数据模型：**

```python
from dataclasses import dataclass
from enum import Enum

class AiStatus(str, Enum):
    idle = "idle"
    coding = "coding"
    done = "done"
    needs_confirm = "needs_confirm"
    interrupted = "interrupted"

@dataclass
class Meeting:
    title: str
    start_ts: int
    end_ts: int

@dataclass
class DashboardState:
    now_ts: int
    weather_text: str
    temperature_c: int
    battery_percent: int | None
    todo_count: int
    meetings: list[Meeting]
    ai_status: AiStatus
    ai_title: str
```

**验证命令：**

```bash
cd work/rlcd_companion/server
pytest -q
```

### 任务 1.2：渲染一张静态仪表屏 PNG

**要修改的文件：**

- `work/rlcd_companion/server/renderer.py`
- `work/rlcd_companion/server/tests/test_renderer.py`

**测试要求：**

```python
def test_render_image_size_and_mode(sample_state):
    image = render_image(sample_state)
    assert image.size == (400, 300)
    assert image.mode == "1"
```

**渲染内容：**

- 顶部状态栏：时间、日期、天气、电量。
- 左侧小宠物区：像素宠物、短文案、待办数量。
- 右侧日程区：下一场会议、今天剩余日程。
- 底部 AI Coding 状态区。

**成功标准：**

- 生成 `preview.png`。
- 尺寸是 `400 x 300`。
- 黑白显示清晰。
- 文字不重叠。
- 日程标题过长时会截断。

### 任务 1.3：把图片转换成 ESP32 可画的位图数据

**要修改的文件：**

- `work/rlcd_companion/server/renderer.py`
- `work/rlcd_companion/server/tests/test_renderer.py`

**测试要求：**

```python
def test_bitmap_byte_length(sample_state):
    data = render_u8g2_xbmp_bytes(sample_state)
    assert len(data) == 15000
```

**转换规则：**

- 屏幕宽度 400 像素。
- 每 8 个像素打包成 1 个字节。
- 每行 `400 / 8 = 50` 字节。
- 总计 `50 x 300 = 15000` 字节。

**注意：**

要做棋盘格或斜线测试图，尽早确认：

- 是否左右镜像。
- 是否上下颠倒。
- 黑白是否反了。
- bit 顺序是否符合 U8G2 的 `drawXBMP`。

---

## 阶段 2：Mac 本地 HTTP 服务

### 任务 2.1：提供预览图和位图接口

**要修改的文件：**

- `work/rlcd_companion/server/app.py`
- `work/rlcd_companion/server/tests/test_app.py`

**接口：**

- `GET /preview.png`：返回 PNG，给人用浏览器看。
- `GET /frame.bin`：返回 1-bit 原始位图，给 ESP32 拉取。

**测试要求：**

```python
def test_frame_bin_returns_exact_length(client):
    response = client.get("/frame.bin?battery=82")
    assert response.status_code == 200
    assert response.headers["content-type"] == "application/octet-stream"
    assert len(response.content) == 15000
```

**启动命令：**

```bash
cd work/rlcd_companion/server
uvicorn app:app --host 0.0.0.0 --port 8787 --reload
```

**成功标准：**

- 浏览器能打开 `http://127.0.0.1:8787/preview.png`。
- `http://127.0.0.1:8787/frame.bin` 返回 `15000` 字节。

### 任务 2.2：增加 AI Coding 状态接口

**接口：**

```http
POST /ai
Content-Type: application/json

{
  "status": "coding",
  "title": "正在生成固件草稿"
}
```

**第一版状态存在内存里即可：**

- `idle`：空闲
- `coding`：编程中
- `done`：编程完成
- `needs_confirm`：需要确认
- `interrupted`：中断或失败

**验证命令：**

```bash
curl -X POST http://127.0.0.1:8787/ai \
  -H "Content-Type: application/json" \
  -d '{"status":"done","title":"文档草稿已生成"}'
```

**成功标准：**

- 调用接口后，`/preview.png` 里的 AI Coding 状态区发生变化。
- `done` 和 `needs_confirm` 有明显的高对比提醒效果。

### 任务 2.3：增加确认接口

**接口：**

```http
POST /ack
```

**行为：**

- 确认当前会议提醒。
- 确认 AI 完成通知。
- 对 `needs_confirm` 状态，只标记“已看见”，但状态仍保留，直到 AI 状态被更新。

**成功标准：**

- ESP32 的 KEY 按键后续可以通过这个接口关闭提醒。

---

## 阶段 3：ESP32 拉取并显示画面

### 任务 3.1：基于官方 U8G2 示例创建固件

**准备创建的文件：**

- `work/rlcd_companion/firmware/rlcd_client/rlcd_client.ino`

**原则：**

从官方 `10_U8G2_Test` 复制最小显示初始化代码，不自己凭记忆写屏幕引脚和驱动。

**Wi-Fi 配置占位：**

```cpp
const char* WIFI_SSID = "your_wifi";
const char* WIFI_PASSWORD = "your_password";
const char* FRAME_URL = "http://YOUR_MAC_IP:8787/frame.bin";
const char* ACK_URL = "http://YOUR_MAC_IP:8787/ack";
```

**帧缓存：**

```cpp
static uint8_t frame[15000];
```

**显示逻辑：**

```cpp
u8g2.clearBuffer();
u8g2.drawXBMP(0, 0, 400, 300, frame);
u8g2.sendBuffer();
```

**成功标准：**

- ESP32 能连上 Wi-Fi。
- 能请求 Mac 的 `/frame.bin`。
- 屏幕显示内容和 Mac 的 `preview.png` 一致。

**失败处理：**

- 如果 HTTP 失败，先看串口日志里的状态码。
- 如果画面黑白反了，优先修 Mac 端位图转换。
- 如果画面旋转了，优先在 Mac 端旋转输出。

### 任务 3.2：增加 KEY 按键确认

**参考引脚：**

公开资料里 KEY 通常是 GPIO18，实际以官方示例和原理图为准。

```cpp
const int KEY_PIN = 18;
pinMode(KEY_PIN, INPUT_PULLUP);
```

**行为：**

- 检测按键从高电平变低电平。
- 做 50ms 左右防抖。
- 按下后调用 `POST /ack`。

**成功标准：**

- 先用 `POST /ai` 触发一个 AI 完成通知。
- 屏幕显示完成态。
- 按 KEY 后完成态被确认。

### 任务 3.3：增加电量读取

**参考：**

- 官方 `03_ADC_Test` 示例。

**原则：**

不要自己猜电量换算公式，先复用微雪官方 ADC 代码和校准方式。

**行为：**

ESP32 请求画面时带上电量：

```text
/frame.bin?battery=82
```

**成功标准：**

- 串口能打印 ADC 原始值和估算电量。
- 顶部状态栏能显示电量百分比。

---

## 阶段 4：接入飞书和天气

### 任务 4.1：先检查飞书 CLI 认证

**准备创建的文件：**

- `work/rlcd_companion/server/integrations/feishu.py`
- `work/rlcd_companion/server/tests/test_feishu_parse.py`

**原则：**

飞书自动化第一步必须检查认证、身份和权限，不要一上来查业务数据。

**成功标准：**

- 能用飞书 CLI 查到今天的日程。
- 如果认证失败，要记录明确原因，比如 token 缺失、scope 缺失、身份错误。

### 任务 4.2：解析今天剩余会议

**测试样例要覆盖：**

- 已结束会议。
- 正在进行的会议。
- 未来会议。
- 很长的中文会议标题。

**行为：**

- 过滤已经结束的会议。
- 按开始时间排序。
- 最多展示 4 条。
- 生成 `48m`、`2h`、`下午` 这类短时间标签。

**成功标准：**

- 屏幕右侧能显示真实剩余日程。
- 长标题不会挤坏布局。

### 任务 4.3：获取待办数量

**行为：**

- 第一版只展示未完成待办总数。
- 不展示任务优先级。
- 不展示完整待办列表。

**显示：**

```text
待办 5 个
```

### 任务 4.4：获取天气

**准备创建的文件：**

- `work/rlcd_companion/server/integrations/weather.py`
- `work/rlcd_companion/server/tests/test_weather.py`

**建议：**

第一版优先使用不需要 API Key 的天气接口，例如 Open-Meteo，并在配置里写固定城市经纬度。

**缓存：**

天气 30-60 分钟刷新一次即可，不要每次请求画面都查天气。

**显示：**

```text
多云26C
```

---

## 阶段 5：提醒逻辑

### 任务 5.1：实现会议提醒状态机

**准备创建的文件：**

- `work/rlcd_companion/server/reminders.py`
- `work/rlcd_companion/server/tests/test_reminders.py`

**测试场景：**

- 距会议 16 分钟：不提醒。
- 距会议 15 分钟：触发 15 分钟提醒。
- 距会议 5 分钟：触发 5 分钟提醒。
- 到点：触发到点提醒。
- 按 ACK 后：当前提醒被确认，不重复打扰。

**显示优先级：**

1. 会议已经到点。
2. 会议还有 5 分钟开始。
3. AI Coding 需要确认。
4. AI Coding 已完成。
5. 会议还有 15 分钟开始。
6. 普通常态仪表屏。

### 任务 5.2：实现 AI Coding 提醒

**行为：**

- `needs_confirm`：高优先级提醒。
- `done`：中优先级提醒，直到按 KEY 确认。
- `coding`：底部状态区动效。
- `idle`：安静显示。

**成功标准：**

- AI 完成时底部状态区能明显变大或反白。
- AI 需要确认时优先级高于 15 分钟会议提醒。
- KEY 可以确认 `done` 状态。

---

## 阶段 6：像素宠物第一版

### 任务 6.1：画简单像素宠物

**准备创建的文件：**

- `work/rlcd_companion/server/pet.py`
- `work/rlcd_companion/server/tests/test_pet.py`

**宠物状态：**

- 空闲。
- 今天会很多。
- 会议快到了。
- AI 编程中。
- AI 完成。
- AI 需要确认。
- 同步失败。
- 电量低。

**实现方式：**

第一版直接用 Pillow 画矩形和像素点，不依赖外部图片素材。

**动效：**

- 眨眼。
- 挥手。
- 举牌。
- 趴下。

每个动效 2-4 帧即可。

**成功标准：**

- 小宠物能看出情绪或状态。
- 不抢右侧日程信息。
- 黑白屏上仍然清楚。

---

## 阶段 7：端到端验证

### 任务 7.1：启动 Mac 本地服务

**命令：**

```bash
cd work/rlcd_companion/server
uvicorn app:app --host 0.0.0.0 --port 8787
```

**查 Mac 局域网 IP：**

```bash
ipconfig getifaddr en0
```

**成功标准：**

- Mac 本机能打开 `http://127.0.0.1:8787/preview.png`。
- ESP32 能访问 `http://<Mac 局域网 IP>:8787/frame.bin`。

### 任务 7.2：测试普通仪表屏

**成功标准：**

- 顶部状态栏可见。
- 小宠物可见。
- 右侧日程可见。
- 底部 AI Coding 状态区可见。

### 任务 7.3：测试 AI 状态流转

**触发编程中：**

```bash
curl -X POST http://127.0.0.1:8787/ai \
  -H "Content-Type: application/json" \
  -d '{"status":"coding","title":"正在生成固件草稿"}'
```

**触发完成：**

```bash
curl -X POST http://127.0.0.1:8787/ai \
  -H "Content-Type: application/json" \
  -d '{"status":"done","title":"固件草稿已生成"}'
```

**成功标准：**

- 屏幕显示编程中。
- 屏幕显示完成提醒。
- 按 KEY 后完成提醒被确认。

### 任务 7.4：测试会议提醒

**方式：**

先用测试数据注入一场 15 分钟后开始的会议。

**成功标准：**

- 15 分钟提醒出现。
- 5 分钟提醒出现。
- 到点提醒出现。
- KEY 可以确认当前提醒。

---

## 阶段 8：稳定性处理

### 任务 8.1：Mac 服务离线时的处理

**ESP32 行为：**

- 拉取失败时保留上一帧。
- 串口打印 HTTP 错误。
- 连续失败多次后，如果可行，显示本地兜底画面。

### 任务 8.2：飞书或天气失败时的处理

**Mac 服务行为：**

- 飞书失败时保留上一次成功日程，并显示 `同步旧`。
- 天气失败时显示 `天气--`。
- AI `coding` 状态太久没有更新时，可以标记为可能过期。

### 任务 8.3：增加配置文件

**准备创建的文件：**

- `work/rlcd_companion/server/config.example.yaml`
- `work/rlcd_companion/server/config.py`

**配置示例：**

```yaml
timezone: Asia/Shanghai
weather:
  latitude: 31.2304
  longitude: 121.4737
feishu:
  cli_path: lark
display:
  width: 400
  height: 300
ai:
  coding_stale_minutes: 60
```

---

## 里程碑

### 里程碑 1：屏幕链路跑通

成功标准：

- 官方 U8G2 示例能显示。
- Mac 能生成可读的 `preview.png`。
- ESP32 能显示从 Mac 拉取的静态画面。

### 里程碑 2：成为可用信息屏

成功标准：

- 飞书会议真实显示。
- 天气真实显示。
- 待办数量真实显示。
- 电量真实显示。

### 里程碑 3：成为提醒设备

成功标准：

- 会议 15/5/0 分钟提醒正常。
- AI Coding 状态可以通过 HTTP 更新。
- KEY 按键可以确认提醒。

### 里程碑 4：视觉打磨

成功标准：

- 像素宠物至少有 4 种状态。
- 提醒闪烁明显但不烦。
- 同步失败、电量低等异常状态能看懂。

## 主要风险

- 中文字体在 ESP32 上处理麻烦，所以第一版放在 Mac 渲染。
- Mac 局域网 IP 可能变化，后续可以考虑 mDNS 或配置文件。
- Mac 睡眠后服务会停止，后续要考虑防睡眠或换常开主机。
- RLCD 没有背光，必须坚持高对比设计。
- 位图 bit 顺序可能和预期不同，要尽早用测试图确认。

