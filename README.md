# It Takes Two · Casual Mode（双人成行「菜鸟模式」脚本）

一套基于游戏**自带 AngelScript 脚本系统**的轻量改造，为《双人成行》（It Takes Two）增加三个降低难度的功能：

| 功能 | 效果 | 手柄操作（暂停菜单内） |
| --- | --- | --- |
| 立即复活 | 致死伤害时原地满血复活，不读档、不回溯进度 | **Y 键三连按** |
| 无限连跳 | 空中可连续起跳，不受二段跳次数限制 | **X 键两连按** |
| 瞄准辅助倍率 | 自动瞄准强度从 1.0 提升到 2.5 | **X 键三连按** |

三项功能**进入游戏时默认全部关闭**，需要手动开启；开关状态实时显示在暂停菜单内。

> ⚠️ **免责声明：本项目仅供学习与技术研究使用。** 请勿用于商业用途、请勿二次售卖，请支持正版游戏。使用本脚本可能影响成就获取或联机体验，请自行评估风险。所有游戏素材版权归 Hazelight Studios / Electronic Arts 所有。

---

## 当前版本

**v1.1.1** —— 按角色独立控制：**谁按暂停，就只改谁**。

- 小梅（May）按暂停 → 只修改小梅的开关，科迪不受影响。
- 科迪（Cody）按暂停 → 只修改科迪的开关，小梅不受影响。
- 两人各按一次暂停，即可分别设置自己的三项功能。
- 状态显示去掉了原来的黑色字幕底，文字改为暖金色，与游戏界面更协调。

历史版本见文末「版本历史」。

---

## 一、原理

《双人成行》的玩法逻辑由游戏内的一批 `.as`（AngelScript）脚本驱动，脚本以**明文源码**形式存放在安装目录中，游戏启动时会编译它们。因此无需任何第三方注入工具，直接修改脚本即可改变玩法：

- **立即复活**：在 `PlayerHealthComponent::Damage()` 中拦截致命伤害，把血量钉在 1.0 并给一段短无敌，同时让 `WouldDieFromDamage()` 恒返回 false，于是不会触发死亡演出与读档。
- **无限连跳**：改造 `CharacterAirJumpCapability`，取消"落地后才能再次激活"的限制，改为空中每帧检测跳跃输入，满足冷却时间即再次施加跳跃冲量。
- **瞄准倍率**：在 `AutoAimTarget` / `AutoAimStatics` 读取 `AutoAimStrength` 的地方乘以倍率。
- **开关状态（v1.1.0 起按角色独立）**：`UCasualModeSettings` 继承 `UObject`，用 `StaticClass().DefaultObject` 分别保存小梅、科迪各自的三项开关，互不影响。
- **归属判定（v1.1.0 起）**：暂停菜单打开时，先用 `PauseMenuControllerId` 找到打开菜单的玩家，再通过 `Lobby::GetIdentityForPlayer()` 反向映射成小梅或科迪，后续所有显示与切换都只针对该角色。
- **状态显示**：复用游戏自带的"无障碍语音转文字"聊天控件（`UAccessibilityChatWidget`），在暂停菜单打开时把角色标题加三行状态推进列表，关闭菜单时清空。

**为什么用聊天控件而不是别的提示？**
游戏内的教程提示控件（`ShowTutorialPrompt`）绑定的是纯西文字体（Roboto），中文会全部渲染成 `?`；而 UI 资源又打包在 `Content/Paks` 里无法替换。最终选择了确定能显示文字、且能在暂停界面叠加的聊天控件。聊天控件自带黑色字幕底，但 v1.1.1 起已通过脚本在运行时把背景透明化、并把文字调成暖金色，去掉突兀的黑条。

---

## 二、前置条件

- **正版游戏**：《双人成行》PC 版（Steam / EA App 均可），版本需具备 `Nuts/Script` 明文脚本目录。
- 平台：Windows 原生，或 macOS / Linux 通过 Wine、CrossOver、GameHub 等运行。
- 已进入过游戏一次（生成存档与配置文件）。

确认脚本目录存在：

```
<游戏安装目录>/Nuts/Script/            ← 应有数千个 .as 文件
<游戏安装目录>/Nuts/Script/Rice/PauseMenu/PauseMenu.as
```

---

## 三、安装

### 1. 完全退出游戏

确保进程结束，否则文件被占用或修改不生效：

- Windows：任务管理器结束 `ItTakesTwo.exe`
- macOS（Wine）：`pkill -9 -f ItTakesTwo`

### 2. 备份原始脚本（重要）

在**游戏目录之外**建立备份（不要放在 `Nuts/Script` 里面，否则会被一起编译导致类重定义崩溃）：

```
<游戏安装目录>/mod-backup/script-stock/
```

至少备份以下将被覆盖的文件：

```
Nuts/Script/Rice/PauseMenu/PauseMenu.as
Nuts/Script/Rice/GUI/AccessibilityChatWidget.as
Nuts/Script/Vino/Movement/Jump/CharacterAirJumpCapability.as
Nuts/Script/Vino/Movement/Jump/AirJumpsComponent.as
Nuts/Script/Vino/PlayerHealth/PlayerHealthComponent.as
Nuts/Script/Peanuts/Aiming/AutoAimTarget.as
Nuts/Script/Peanuts/Aiming/AutoAimStatics.as
```

### 3. 覆盖脚本文件

把本仓库 `files/` 下的目录结构**原样**复制到 `<游戏安装目录>/Nuts/Script/`，保持相对路径一致：

```
files/Vino/Control/CasualModeSettings.as          →  Nuts/Script/Vino/Control/CasualModeSettings.as
files/Rice/PauseMenu/PauseMenu.as                 →  Nuts/Script/Rice/PauseMenu/PauseMenu.as
files/Rice/GUI/AccessibilityChatWidget.as         →  Nuts/Script/Rice/GUI/AccessibilityChatWidget.as
files/Vino/Movement/Jump/CharacterAirJumpCapability.as
files/Vino/Movement/Jump/AirJumpsComponent.as
files/Vino/PlayerHealth/PlayerHealthComponent.as
files/Peanuts/Aiming/AutoAimTarget.as
files/Peanuts/Aiming/AutoAimStatics.as
```

### 4. 清除脚本编译缓存

删除（或改名）以下文件，强制游戏从源码重新编译：

```
Nuts/Script/PrecompiledScript.Cache
```

> 首次启动会重新编译全部脚本，进入游戏比平时慢 1–2 分钟，属正常现象。

### 5. 启动游戏

正常启动即可。若启动时弹出 `AngelScript Compile Errors` 黑色报错窗口，说明某个文件被改坏或备份目录放错了位置，请看下文「故障排查」。

---

## 四、使用

### 键位

所有操作**只在暂停菜单内有效**（按 Esc / Start 打开菜单后操作）：

| 操作（手柄） | 操作（键盘） | 功能 | 说明 |
| --- | --- | --- | --- |
| **Y 三连按** | **F2 三连按** | 切换「立即复活」 | 开 ↔ 关 |
| **X 两连按** | **F1 两连按** | 切换「无限连跳」 | 开 ↔ 关 |
| **X 三连按** | **F1 三连按** | 切换「瞄准辅助」 | 1.0 ↔ 2.5 倍 |

键盘的 `F1` / `F2` 对应游戏原生的手柄 X / Y 键——游戏本体的菜单逻辑就是把 F1 当 X、F2 当 Y 用，所以两套输入完全等价，鼠标键盘玩家也能用。

**v1.1.0 归属规则**：以上操作**只修改打开暂停菜单的那个角色**。小梅打开菜单就改小梅，科迪打开菜单就改科迪；另一个角色不会被动到。

**连按判定规则**：连按计数有 0.45 秒的等待窗口——你连续按完、手停下来 0.45 秒后，脚本才根据**最终次数**执行对应功能。所以「按三下 X」只会切换瞄准，不会误触发「两下 X」的连跳。

### 状态查看

打开暂停菜单后，会显示**当前暂停者**的角色名和三行状态：

```
MAY
REVIVE  : OFF
INFJUMP : ON
AIM AID : OFF
```

或

```
CODY
REVIVE  : ON
INFJUMP : OFF
AIM AID : ON
```

- `MAY` / `CODY` = 当前正在修改的角色（即本次打开暂停菜单的人）
- `REVIVE` = 立即复活，`INFJUMP` = 无限连跳，`AIM AID` = 瞄准辅助
- `ON` = 已开启，`OFF` = 已关闭
- 在菜单内切换功能时，状态会**实时刷新**
- 关闭暂停菜单后状态自动清除，不遮挡游戏画面

### 默认值

进游戏时三项功能全部为 `OFF`。每次重新启动游戏也会重置为 `OFF`（状态不写入存档）。

---

## 五、卸载 / 恢复原版

1. 完全退出游戏
2. 把备份的原始文件复制回 `Nuts/Script/` 对应位置
3. 删除 `Nuts/Script/Vino/Control/CasualModeSettings.as`
4. 删除 `Nuts/Script/PrecompiledScript.Cache`
5. 启动游戏

---

## 六、故障排查

| 现象 | 原因与处理 |
| --- | --- |
| 启动弹出 `AngelScript Compile Errors` | 看报错里的文件与行号；常见是备份目录放在了 `Nuts/Script` 内部被一起编译，出现 `Name conflict` / `Enum already exists`。把备份移到游戏目录外即可 |
| 游戏启动很慢 | `PrecompiledScript.Cache` 被删除后需重新编译，属正常 |
| 按键无反应 | 必须在**暂停菜单内**按；确认手柄已被游戏识别；确认按键是 Y / X（不是 A/B） |
| 改了 A 角色，B 角色也变了 | 说明没有正确覆盖 v1.1.0 文件，或还残留旧缓存；请覆盖 `files/` 全部文件并清缓存 |
| 状态显示 `UNKNOWN / NO OWNER` | 无法把暂停者映射到小梅或科迪，通常发生在非正常联机或大厅状态；本地双人正常游戏中不会出现 |
| 按 X 三下把连跳也切了 | 旧版本的问题；本版本用 0.45 秒窗口延后判定，若仍出现请确认文件已更新并清缓存 |
| 状态行一直挡在游戏画面上 | 关闭菜单时应自动清除；若残留说明 `PauseMenu.as` 未更新 |
| 提示中文变问号 | 已知限制：提示控件字体不含中文字形，无法通过脚本解决，故使用英文 |

---

## 七、已知限制

- 提示文字仅支持 ASCII（英文/数字/符号），中文会渲染成 `?`。原因是提示控件绑定的字体不含中文字形，而 UI 资源打包在 `.pak` 中无法替换。
- 所有开关操作必须在暂停菜单内完成，纯手柄，不支持游戏内快捷键。
- 状态不持久化，重启游戏后恢复默认关闭。
- **本地双人同屏**：两个角色可分别按暂停、分别设置。
- **在线联机**：设置只在各自进程内生效，未做网络同步，双方需使用相同脚本，否则可能出现不同步。

---

## 八、文件说明

| 文件 | 作用 |
| --- | --- |
| `Vino/Control/CasualModeSettings.as` | 新增：按小梅 / 科迪分别保存三组开关（`UCLASS()` + `StaticClass().DefaultObject`） |
| `Rice/PauseMenu/PauseMenu.as` | 修改：把暂停者映射到角色，连按识别、按角色切换、状态刷新、关闭时清理 |
| `Rice/GUI/AccessibilityChatWidget.as` | 修改：新增 `SetCasualStatusMessages` / `ClearCasualMessages`，用于把角色标题加状态推进聊天控件 |
| `Vino/Movement/Jump/CharacterAirJumpCapability.as` | 修改：空中可重复激活，只对开启无限连跳的该角色生效 |
| `Vino/Movement/Jump/AirJumpsComponent.as` | 修改：`ConsumeJump` / `CanJump` 按当前角色判断无限跳 |
| `Vino/PlayerHealth/PlayerHealthComponent.as` | 修改：按当前角色判断是否拦截致命伤害实现原地复活 |
| `Peanuts/Aiming/AutoAimTarget.as`、`AutoAimStatics.as` | 修改：瞄准强度按当前角色乘以倍率（编辑器可视化保持原版强度） |

---

## 九、版本历史

| 版本 | 说明 |
| --- | --- |
| **v1.0.0** | 初始版本：三项功能全局共享，两个角色共用同一套开关 |
| **v1.1.0** | 按角色独立控制：谁按暂停就只改谁，小梅 / 科迪各自独立生效 |
| **v1.1.1** | 状态显示优化：去掉黑色字幕底，文字改为暖金色，更贴合游戏风格 |

---

## 十、许可

本项目仅供学习交流。禁止商业使用。游戏本体及其素材版权归 **Hazelight Studios** 与 **Electronic Arts** 所有。若权利方提出要求，本项目将立即删除。
