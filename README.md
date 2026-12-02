# ECHO SQUAD // 回声小队

> **第三人称时间循环战术动作游戏** · **Godot 4.7 Forward+ PBR** × **Blender 5.3 自动化硬表面 PBR 建模管线**  
> 融合《黑神话：悟空》式沉稳第三人称过肩镜头、现代战术射击（《使命召唤：现代战争》）硬表面装备质感与《信条》式 12 秒多轨时间循环协同。

![第三人称过肩实战视角](docs/screenshots/gameplay_tps.png)
![战术无人机俯瞰规划视角](docs/screenshots/gameplay_tps_overview.png)

---

## 核心特色

### 1. 12 秒三轨时间循环协同 + 「因果改写 (Paradox Saved)」
- 每局时间循环为 **12.00 秒（60Hz 确定性 720 帧）**，屏幕底部配备剪辑软件式 **三轨时间轴**。
- 你操控 1 名干员完成一轮操作后，按 `1 / 2 / 3` 倒流时间切换下一名干员——**过去的自己会以半透明全息时间回声（Fresnel 边缘发光 + 扫描线）精准重放每一帧走位、射击与技能**。
- **因果悖论改写系统**：若第 1 轨干员在之前录像中于 `T+5.2s` 阵亡，而你在第 2 轨提前击杀或控住该敌人，第 1 轨残影跨过死亡时间点时将触发 **`⚡ 因果改写成功 · PARADOX SAVED!`**，自动切换为 **智能火力警戒 AI** 与你并肩作战！
- **通关全速动作回放**：在 12 秒内夺取所有量子核心后，自动进入电影级环绕视角，欣赏三名自己同步破门、绕后、夺核的无缝动作大片。

### 2. 三大高细节特战干员 × 三大敌方单位 × 3 大渐进关卡
- **先锋 · VANGUARD（重装盾兵）**：四目全景夜视仪 GPNVG-18、重装破门背包与双液压罐、曲面包角防爆盾（右键举盾 140° 正面完全格挡并强吸敌方火力）+ `Q` 破门震撼弹（炸开装甲防爆门、震碎防弹玻璃、晕眩敌人）。
- **幽灵 · SPECTRE（穿甲狙击手）**：双目 PVS-31 夜视仪、多层非对称战术披风、消音精密狙击步枪（穿透玻璃与重装装甲）+ `Q` 穿甲脉冲弹。
- **幻影 · PHANTOM（黑客爆破手）**：赛博战术全护目头盔、背部琥珀色神经链路核心与双天线、冲锋枪 + `Q` EMP 电磁脉冲（瘫痪哨戒炮台并解锁电子防爆门）+ `E` 双倍速骇入量子数据核心。
- **敌方机制**：PMC 突击兵、**重装机枪手（正面 80% 减伤重甲，必须盾兵吸火 + 绕后狙击背部红核触发 2.6× 暴击）**、**自动双联哨戒炮台（EMP 瘫痪或穿甲击毁）**。
- **3 大黑站 CQB 关卡**：`M01 // 破门协议`、`M02 // 交叉火力`、`M03 // 零时黑站`（双核心同步夺取）。

### 3. Blender 5.3 自动化硬表面 PBR 建模管线
全部 **15 套 3D 模型** 与 **6 套 1024×1024 PBR 材质贴图**（Albedo / Sobel 法线 / ORM `[R=AO, G=Roughness, B=Metallic]` / Emissive）均由开源 Blender Python 脚本一键生成，支持随时二次修改与重新烘焙：
- 角色建模采用有机放样肢体、斜方肌与战术围巾过渡、Crye JPC 插板背心、3D MOLLE 织带、PRC-152 电台天线、腰带 IFAK 急救包、皮卡汀尼导轨枪械与透明防弹观察窗。
- 场景模块化资产包含：湿润积水工业混凝土地坪、加强钢筋混凝土墙、钢包角立柱、双开液压装甲防爆门、可击碎钢框防弹玻璃、军用防爆掩体箱、工业黑站服务器机柜、混凝土防撞墩、旋转量子数据核心控制台与顶灯。

---

## 普通轻薄本性能优化（NVIDIA MX450 2GB 实机实测）

针对 2GB 显存轻薄本（NVIDIA GeForce MX450 / Intel Iris Xe / GTX 1050）进行了深度渲染管线优化：
- **共享 PBR 材质库零贴图冗余**：Blender 导出仅保留标准化材质名与精确 MikkTSpace 切线，Godot 运行期通过 [material_optimizer.gd](scripts/systems/material_optimizer.gd) 统一绑定 6 套 VRAM 压缩共享 `ORMMaterial3D`（总贴图显存 ~24 MB，15 套 GLB 总体积压至 **3.8 MB**）。
- **True GPU Instancing 合批**：[mission_builder.gd](scripts/systems/mission_builder.gd) 自动将全场墙体、立柱、掩体箱、防撞墩、服务器机柜、顶灯合并进 `MultiMeshInstance3D` 实例化合批渲染。
- **带宽与阴影预算控制**：单级正交软阴影聚焦 CQB 战场、零 GC 对象池管理弹道/火花/枪口动态闪光点光源、空闲状态自动跳过全屏后处理纹理拷贝、内置 **低 / 中 / 高 / 极致 3A** 四档实时画质切换（`F4`）与 `F3` 性能监控面板。

| 优化指标（实机：i7-1165G7 + NVIDIA MX450 2GB） | 优化前 | **优化后（高画质 3A 均衡）** | 提升 |
| :--- | :---: | :---: | :---: |
| 第三人称战斗帧率 | 17 FPS (58.8 ms) | **57–60 FPS (16.7 ms)** | **+253%** |
| 战术俯瞰全局帧率 | 9 FPS (111.1 ms) | **44–45 FPS (22.2 ms)** | **+400%** |
| 显存占用（VRAM） | 1,293 MB | **744 MB** | **-42.5%** |
| 15 套高精度 GLB 总硬盘体积 | ~24.0 MB | **3.8 MB** | **-84%** |

---

## 快速运行与操作说明

### 环境要求与启动
- **运行游戏**：安装 [Godot 4.7+](https://godotengine.org/download/windows/)（Forward+ Vulkan 渲染器），在 Godot 中导入本目录 `project.godot` 按 `F5` 启动，或在配置本地便携版 Godot 后直接双击 [`run-game.bat`](run-game.bat)。
- **重建全部 3D 模型与 PBR 贴图（可选）**：安装 [Blender 5.x](https://www.blender.org/download/) 后运行 [`rebuild-assets.bat`](rebuild-assets.bat) 或执行：
  ```bash
  blender --background --factory-startup --python tools/blender/build_all.py
  ```

### 按键操作
| 按键 | 功能 |
| :--- | :--- |
| `W A S D` + `鼠标` | 第三人称移动与自由视角环绕 |
| `鼠标左键` | 射击（准星中心精确射线落点） |
| `鼠标右键` | 过肩精准瞄准（ADS）/ 先锋干员举起防爆盾 |
| `Q` | 释放干员专属战术技能（破门震撼弹 / 穿甲脉冲 / EMP 电磁脉冲） |
| `E` | 骇入夺取量子数据核心 |
| `Shift` | 战术疾闪翻滚（带短暂无敌帧与镜头动势） |
| `按住 Space` | **子弹时间（0.35× 慢动作战术编排）** |
| `1 / 2 / 3` | 倒流时间并切换录制轨道（先锋 / 幽灵 / 幻影） |
| `R` | 倒带重录当前轨道 |
| `Tab` | 一键切换第三人称过肩视角 ↔ 战术无人机俯瞰规划视角 |
| `F3` / `F4` | 开关实时性能遥测面板 / 实时循环切换四档画质 |
| `ESC` | 战术指挥中心菜单（选关 / 画质调节 / 清空当前轨） |

---

## 目录结构

```text
echo-squad/
├── project.godot                  # Godot 4.7 Forward+ 工程配置
├── scenes/main.tscn               # 主场景入口
├── scripts/
│   ├── main.gd                    # 主循环控制器与实战验收入口
│   ├── core/time_loop_engine.gd   # 60Hz 确定性三轨录制与因果悖论引擎
│   ├── entities/                  # 第三人称相机、干员、敌方单位、防爆门、数据核心、防弹玻璃
│   ├── systems/                   # 关卡构建与 MultiMesh 合批、共享 PBR 材质库、画质管理、对象池 VFX、音效
│   └── ui/tactical_hud.gd         # 现代战术 HUD 与 Premiere 式三轨时间轴
├── shaders/                       # 时间回声全息、战术激光、时间倒流/子弹时间后处理 Shader
├── assets/
│   ├── models/                    # Blender 导出的 15 套高精度 GLB 资产
│   ├── textures/pbr/              # 6 套 1024×1024 PBR 贴图（Albedo / Normal / ORM / Emissive）
│   └── audio/sfx/                 # 12 个程序化合成战术 WAV 音效
├── tools/
│   ├── blender/                   # Blender 5.x 自动化建模、PBR 烘焙与棚拍脚本
│   └── audio/generate_sfx.py      # 战术音效合成脚本
└── docs/screenshots/              # MX450 实机截取画面
```

## 开源许可
本项目基于 [MIT License](LICENSE) 开源。
