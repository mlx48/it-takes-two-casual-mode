# It Takes Two · Casual Mode（双人成行「菜鸟模式」脚本）

一套基于游戏**自带 AngelScript 脚本系统**的轻量改造，为《双人成行》（It Takes Two）增加三个降低难度的功能：

| 功能 | 效果 | 手柄操作（暂停菜单内） |
| --- | --- | --- |
| 立即复活 | 致死伤害时原地满血复活，不读档、不回溯进度 | **X 键单按** |
| 按住跳跃飞行 | 空中按住跳跃键持续平缓上升，松开即下落 | **X 键两连按** |
| 瞄准辅助倍率 | 自动瞄准强度从 1.0 提升到 2.5 | **X 键三连按** |

三项功能**进入游戏时默认全部关闭**，需要手动开启；开关状态实时显示在暂停菜单左上角。

> **当前版本：v1.1.3**。基于 v1.1.2 共享开关方案；将原「无限连跳」改为「按住跳跃飞行」：空中按住跳跃持续爬升，松开交还原生重力。按键不变：单按 X 切换复活，X 二连切换飞行，X 三连切换瞄准。

> ⚠️ **免责声明：本项目仅供学习与技术研究使用。** 请勿用于商业用途、请勿二次售卖，请支持正版游戏。使用本脚本可能影响成就获取或联机体验，请自行评估风险。所有游戏素材版权归 Hazelight Studios / Electronic Arts 所有。

---

## 一、原理

《双人成行》的玩法逻辑由游戏内的一批 `.as`（AngelScript）脚本驱动，脚本以**明文源码**形式存放在安装目录中，游戏启动时会编译它们。因此无需任何第三方注入工具，直接修改脚本即可改变玩法：

- **立即复活**：在 `PlayerHealthComponent::Damage()` 中拦截致命伤害，把血量钉在 1.0 并给一段短无敌，同时让 `WouldDieFromDamage()` 恒返回 false，于是不会触发死亡演出与读档。
- **按住飞行**：改造 `CharacterAirJumpCapability`，空中按住跳跃时每帧维持一段平缓爬升速度，松开跳跃即退出能力、交回原生重力；删除旧的「重复施加跳冲量」循环。
- **瞄准倍率**：在 `AutoAimTarget` / `AutoAimStatics` 读取 `AutoAimStrength` 的地方乘以一个全局倍率。
- **开关状态**：`UCasualModeSettings` 继承 `UObject`，用 `StaticClass().DefaultObject` 存放三个开关值，全局可读写。
- **状态显示**：复用游戏自带的"无障碍语音转文字"聊天控件（`UAccessibilityChatWidget`），在暂停菜单打开时把三行状态推进列表，关闭菜单时清空。

**为什么用聊天控件而不是别的提示？**
游戏内的教程提示控件（`ShowTutorialPrompt`）绑定的是纯西文字体（Roboto），中文会全部渲染成 `?`；而 UI 资源又打包在 `Content/Paks` 里无法替换。最终选择了确定能显示文字、且能在暂停界面叠加的聊天控件。代价是它带黑色背景——这是取舍后的结果。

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
| **X 单按** | **F1 单按** | 切换「立即复活」 | 开 ↔ 关 |
| **X 两连按** | **F1 两连按** | 切换「按住飞行」 | 开 ↔ 关 |
| **X 三连按** | **F1 三连按** | 切换「瞄准辅助」 | 1.0 ↔ 2.5 倍 |

键盘的 `F1` 对应游戏原生的手柄 X 键；`Y` 键 / `F2` 已不再参与本 mod 的任何快捷键。

**连按判定规则**：连按计数有 0.45 秒的等待窗口——你连续按完、手停下来 0.45 秒后，脚本才根据**最终次数**执行对应功能。所以单按 X 只会切换复活，「按三下 X」只会切换瞄准，不会误触发两下 X 的飞行。

### 状态查看

打开暂停菜单后，**左上角**会显示三行状态：

```
REVIVE  : OFF
FLIGHT  : ON
AIM AID : OFF
```

- `REVIVE` = 立即复活，`FLIGHT` = 按住飞行，`AIM AID` = 瞄准辅助
- `ON` = 已开启，`OFF` = 已关闭
- 在菜单内切换功能时，这三行会**实时刷新**
- 关闭暂停菜单后状态行自动清除，不遮挡游戏画面

### 默认值

进游戏时三项全部为 `OFF`。每次重新启动游戏也会重置为 `OFF`（状态不写入存档）。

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
| 按键无反应 | 必须在**暂停菜单内**按；确认手柄已被游戏识别；确认按键是 X（不是 A/B/Y） |
| 按 X 三下把飞行也切了 | 旧版本的问题；本版本用 0.45 秒窗口延后判定，若仍出现请确认文件已更新并清缓存 |
| 状态行一直挡在游戏画面上 | 关闭菜单时应自动清除；若残留说明 `PauseMenu.as` 未更新 |
| 提示中文变问号 | 已知限制：提示控件字体不含中文字形，无法通过脚本解决，故使用英文 |

---

## 七、已知限制

- 提示文字仅支持 ASCII（英文/数字/符号），中文会渲染成 `?`。原因是提示控件绑定的字体不含中文字形，而 UI 资源打包在 `.pak` 中无法替换。
- 所有开关操作必须在暂停菜单内完成，纯手柄，不支持键盘快捷键。
- 状态不持久化，重启游戏后恢复默认关闭。
- 联机模式下双方需使用相同脚本，否则可能出现不同步。

---

## 八、文件说明

| 文件 | 作用 |
| --- | --- |
| `Vino/Control/CasualModeSettings.as` | 新增：三个开关的存储与读写（`UCLASS()` + `StaticClass().DefaultObject`） |
| `Rice/PauseMenu/PauseMenu.as` | 修改：暂停菜单内连按识别、状态刷新、关闭时清理 |
| `Rice/GUI/AccessibilityChatWidget.as` | 修改：新增 `SetCasualMessages` / `ClearCasualMessages`，用于把状态推进聊天控件 |
| `Vino/Movement/Jump/CharacterAirJumpCapability.as` | 修改：按住跳跃持续爬升，松开退出飞行 |
| `Vino/Movement/Jump/AirJumpsComponent.as` | 修改：`ConsumeJump` / `CanJump` 在飞行开启时直接放行 |
| `Vino/PlayerHealth/PlayerHealthComponent.as` | 修改：拦截致命伤害实现原地复活 |
| `Peanuts/Aiming/AutoAimTarget.as`、`AutoAimStatics.as` | 修改：瞄准强度乘以倍率 |

---

## 九、版本历史

| 版本 | 说明 |
| --- | --- |
| **v1.0.0** | 初始版本：三项功能全局共享，两个角色共用同一套开关；复活为 Y 三连按 |
| **v1.1.0** | （历史标签）按角色独立控制：谁按暂停就只改谁，小梅 / 科迪各自独立生效 |
| **v1.1.1** | （历史标签）状态显示优化：去掉黑色字幕底，文字改为暖金色 |
| **v1.1.2** | 回到 v1.0.0 共享开关方案；按键调整为单按 X 切换复活，X 二连跳、X 三连瞄准；Y 不再参与快捷键 |
| **v1.1.3** | 把「无限连跳」改为「按住跳跃飞行」：空中按住持续平缓爬升（爬升 800、横移 1500），松开即落；删除重复跳冲量循环 |

> v1.1.0 / v1.1.1 作为历史标签保留在仓库中；当前主线（main）以 v1.0.0 共享开关为基线。

---

## 十、许可

本项目仅供学习交流。禁止商业使用。游戏本体及其素材版权归 **Hazelight Studios** 与 **Electronic Arts** 所有。若权利方提出要求，本项目将立即删除。
