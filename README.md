# rime-config · 薄荷输入法 + 五笔98（个人配置层）

一台新 Mac 装完就能用的 Rime 配置。核心是 **薄荷（oh-my-rime）装好之后，用这几个文件把它的五笔98 方案改顺手**：

- 四码唯一自动上屏（`max_code_length: 4` + `auto_select: true`）
- 单字候选**顺序固定**，不随使用漂移（关掉用户词典）
- 一级简码按 86 习惯：一地在要工 / 上是中国同 / 和的有人我 / 主产不为这 / 民了发以经
- 词组排在单字前面（不导入薄荷自带的 `wubi98_base`，那个单字权重 109 万把词组压死）
- `;` 选第 2 候选、`'` 选第 3 候选
- 句号、逗号**永远作标点**，不当翻页键（翻页用 `-` / `=`）
- 横向候选栏 + ink / mojave_dark 皮肤
- `wubi` 命令行脚本：查码、加词

---

## 三种用法

### 1. 全新 macOS 机器（一条命令，零登录）

```bash
curl -fsSL https://raw.githubusercontent.com/sandyplus/rime-config/main/install.sh | bash
```

脚本会：装鼠须管 → 下薄荷本体（国内镜像优先）→ 备份现有配置 → 覆盖个人配置 → 构建 → 重启 → 自检。
**需要管理员密码**（装输入法要写 `/Library/Input Methods`）。

### 2. 已经装过薄荷，只更新个人配置

```bash
git clone https://github.com/sandyplus/rime-config.git ~/rime-config
bash ~/rime-config/install.sh --config-only
```

### 3. 自己的机器上改完想同步回去

```bash
cd ~/rime-config
cp ~/Library/Rime/{default.yaml,wubi98_mint.custom.yaml,squirrel.yaml} .
cp ~/Library/Rime/dicts/wubi98_words.dict.yaml dicts/
git commit -am "update" && git push
```

---

## 这个仓库里有什么

| 文件 | 作用 |
|---|---|
| `default.yaml` | 薄荷主配置（**改了两行**：逗号/句号不再翻页） |
| `default.custom.yaml` | 方案列表顺序，五笔98 排第一 |
| `wubi98_mint.custom.yaml` | 五笔98 的方案级补丁（标点、四码上屏、选词键、关用户词典） |
| `wubi98_mint.dict.yaml` | 词库入口（只 import `wubi98_words` + 颜文字） |
| `dicts/wubi98_words.dict.yaml` | 个人词库 23.3 万条（单字权重 0 / 词组 1000 / 一级简码 2000） |
| `squirrel.yaml` | 外观（横向候选栏 + ink/mojave_dark），**仅 macOS** |
| `wubi` | 查码加词脚本，装到 `~/.local/bin/wubi` |
| `docs/配置手册.md` | 完整安装/踩坑手册（含 YAML 全文） |

不含：`build/`（部署产物）、`*.userdb/`（用户词典，已关闭）、`installation.yaml`（机器 ID，每台不同）。

---

## 三个坑（都验证过）

1. **`killall Squirrel` 杀不死进程**，改完配置必须 `Squirrel --quit` 再 `open`，否则跑的还是旧词库。
2. **`squirrel.custom.yaml` 不被读取**，外观只能改 `squirrel.yaml` 主文件。
3. **逗号/句号翻页绑定在 `default.yaml`**，schema 层 patch 覆盖不掉（`import_preset: default` 会重新注入）。

## Windows（小狼毫 Weasel）

配置目录是 `%APPDATA%\Rime`，外观文件是 `weasel.yaml`（不是 `squirrel.yaml`）。
`default.yaml`、两个 `.custom.yaml`、词库可以直接复用；`install.sh` 不适用。
