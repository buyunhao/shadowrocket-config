# shadowrocket-config

一份用于 Shadowrocket 的个人分流配置，主要面向中国大陆网络环境下的日常使用场景，重点关注国内外流量分流、DNS 稳定性、Apple 服务可用性，以及 iMessage / FaceTime / iCloud 等服务的连接体验。

## 配置目标

- 国内常用网站和服务尽量直连，降低延迟。
- 国外服务按规则走代理，提高可访问性。
- Apple 相关服务保持稳定，减少 iMessage、FaceTime、iCloud、App Store 等场景异常。
- 局域网、保留地址、组播地址等不进入代理隧道，避免影响本地网络访问。
- DNS 配置优先稳定，避免 DoH 初始化失败或解析路径异常导致节点误判为超时。

## 适用场景

该配置适合以下使用方式：

- Shadowrocket on iOS / iPadOS
- Shadowrocket for macOS
- 中国大陆网络环境下的代理分流
- 需要兼顾国内服务、国外服务和 Apple 生态服务的日常网络环境

## 使用方法

### 配置文件

- `shadowrocket_gpt_maintain.conf`：桌面基础配置，不包含广告拦截。
- `shadowrocket_gpt_maintain-mobile.conf`：移动端基础配置，不包含广告拦截。
- `shadowrocket_gpt_maintain-mobile-adblock.conf`：从移动端基础配置生成，并叠加独立广告规则集。
- `shadowrocket_adblock-only.conf`：不含任何代理策略、以 `FINAL,DIRECT` 兜底的去广告专用基础配置。

日常增删域名路由规则时，默认同步三个配置。若指定了设备或文件，只按该范围处理。
单站改动先检查已有规则和广告命中，不自动拉取上游、刷新其他配置或发布。
明确要求完整广告规则刷新时，脚本会同时更新
Johnshall 主规则，以及 `adblock-custom.list` 中受标记管理的 AWAvenue 与 anti-AD
补充区块，合并手工自定义规则和 `rules/adblock-exceptions.list` 后重新生成
`rules/adblock.list`，再从移动端基础配置生成 mobile-adblock 配置。

### 导入配置

1. 打开 Shadowrocket。
2. 进入配置管理页面。
3. 添加远程配置或导入本仓库中的 `.conf` 文件。
4. 保存后启用该配置。
5. 确认节点、策略组和规则均已正确加载。

### 移动端去广告配置

基于移动端基础配置叠加广告域名/IP 拒绝规则，订阅地址：

```text
https://raw.githubusercontent.com/buyunhao/shadowrocket-config/main/shadowrocket_gpt_maintain-mobile-adblock.conf
```

广告规则集地址：

```text
https://raw.githubusercontent.com/buyunhao/shadowrocket-config/main/rules/adblock.list
```

`rules/adblock.list` 由 `scripts/sync_johnshall_adblock.py` 从
`Johnshall/Shadowrocket-ADBlock-Rules-Forever` 的 `sr_ad_only.conf` 规范化生成，并依次
补充 AWAvenue Ads Rule 中尚未被 Johnshall 覆盖的规则，以及 anti-AD 中尚未被前两层
覆盖的规则。生成过程会再合并本地手工规则并应用精确例外；最终规则由父配置统一应用
`REJECT` 策略。三份上游内容分别沿用其 CC BY-SA 4.0、GPL-3.0 和 MIT 许可。

两份本地输入文件的用途如下：

- `rules/adblock-custom.list`：脚本管理其中的 AWAvenue 与 anti-AD 补充区块；区块之外
  用于手工补充已经通过日志或实际测试确认、但三份上游尚未收录的广告规则。
- `rules/adblock-exceptions.list`：从“上游 + 自定义规则”的结果中排除确认误杀的规则。

每次同步都会刷新 `adblock-custom.list` 中各自标记之间的 AWAvenue QuantumultX 规则和
anti-AD Surge 规则。AWAvenue 先按 Johnshall 当次主规则的实际覆盖范围做语义去重；
anti-AD 再按 Johnshall 与已保留的 AWAvenue 规则去重。具体来源版本、文件哈希、许可和
导入数量记录在各自的自动生成区块中；区块外的手工规则和注释不会被改写。

本地输入使用无策略格式，例如 `DOMAIN,ads.example.com`、
`DOMAIN-SUFFIX,example.com` 或 `IP-CIDR,192.0.2.0/24,no-resolve`。允许空行和以
`#` 开头的注释，不要填写 `DIRECT`、`PROXY` 或 `REJECT`，因为策略由父配置提供。

例外只按规范化后的完整规则精确匹配，并且优先于自定义规则。例如，
`DOMAIN,api.example.com` 不能局部覆盖 `DOMAIN-SUFFIX,example.com`；要排除后者，例外表中
必须填写完全相同的 `DOMAIN-SUFFIX,example.com`。例外不会生成额外的 `DIRECT` 规则，
因此不会改变该域名原本的代理路径。

手动同步命令：

```bash
python3 scripts/sync_johnshall_adblock.py
```

同步前会单独校验 Johnshall：源文件中的 `adblock rules refresh time` 不能早于
上次接受的源时间，去重后的单源规则数不能较上次减少超过 30%。源日期缺失、格式
无效或基线元数据损坏也会停止同步。检查在读取其他上游和写入任何目标文件之前
完成；异常时以非零状态退出，保留现有文件，后续提交与发布应随之停止。
`--allow-large-shrink` 仅适用于合并后的总规则数，不能绕过上述 Johnshall 检查。

成功同步会在 `adblock.list` 头部记录 `Johnshall-Source-Updated` 和
`Johnshall-Rule-Count`，时间按上游源文件的原始格式比较，不使用 HTTP 响应时间或
文件修改时间代替。已有旧格式列表缺少这两项元数据时会停止，不能自动将当次源
内容当成可信基线。首次迁移需提供一份已核实正常的 Johnshall 原始源文件：

```bash
python3 scripts/sync_johnshall_adblock.py --johnshall-baseline /path/to/verified-sr_ad_only.conf
```

该文件只用于读取比较基线，不会被修改；新源通过检查后才写入目标文件和基线
元数据，之后恢复使用普通同步命令。此参数不能覆盖已有的基线元数据。全新安装
尚无输出文件时只校验源格式与最低规则数量，并将首次成功的源作为后续比较基线。

该命令会完成以下工作：

1. 下载、规范化并校验 Johnshall、AWAvenue 和 anti-AD 三份上游规则。
2. 将 AWAvenue 与 Johnshall 语义去重，再将 anti-AD 与前两层语义去重，刷新
   `adblock-custom.list` 的两个受管区块。
3. 合并区块外的手工规则，再应用 `adblock-exceptions.list` 的精确排除。
4. 生成 `rules/adblock.list`。
5. 以 `shadowrocket_gpt_maintain-mobile.conf` 为唯一基础，重新生成 `shadowrocket_gpt_maintain-mobile-adblock.conf`。

不要直接编辑生成的 `rules/adblock.list` 或派生配置；自定义拦截和误杀修正应分别写入
`adblock-custom.list` 与 `adblock-exceptions.list`。在 Codex 中输入快捷指令
`更新广告拦截规则`，默认执行三源同步、检查本次差异及所需测试，按约定在本地提交。
无变化不建空提交，只说明本地结果。推送需要明确授权，并核实目标和全部待推提交。
仅编辑单站例外时，若没有可核实的本地源可重建产物，先报告依赖，不能隐式启动全量联网刷新。

东财股票数据接口的 `DIRECT` 规则有意保留在广告层之前，以保证股票信息完整获取。
这意味着东财子域名优先直连，即使其中个别域名也出现在广告表中；这是明确的可用性取舍，
不是待修复的规则顺序问题。

### GMOogway REJECT 补集模块维护

手工执行「更新广告拦截规则」默认只做三源的本地维护。更新补集或重建组合模块须另有对应授权，
推送前还须确认目标和全部待推提交。下面的流程说明不授予发布权限。

仅现有「更新广告拦截规则」定时任务按其专属授权分三阶段运行。限指定仓库、
干净的 `main` 分支。先更新远端跟踪引用，核对 `HEAD`、`origin/main` 和远端 main。
不一致、有未提交改动、已有待推提交或并发修改时，保留现场并停止。不得自动合并、重置或夹带提交。

1. 第一阶段只处理三源刷新范围内的四个文件，回读移动去广告配置及其引用的 `rules/adblock.list`。
2. 第一阶段发布核验通过后，第二阶段只处理并回读下述补集模块。
3. 前两阶段均通过发布核验后，第三阶段只处理并回读全直连组合模块，见下方「离线验收与发布边界」。

每阶段无变化时跳过提交和推送，仍需核实对应 GitHub Raw 内容与本地一致，
且工作树干净、`HEAD`、`origin/main` 与实际远端 main 一致。核验未通过不得进入下一阶段。
回读失败时单独报告推送结果与核验状态，保留现场，不重复推送。

补集保留 GMOogway 中所有未被广告列表完整覆盖、且与三份配置的显式 DIRECT/PROXY
域名范围无交集的规则。较宽的源规则仅被更窄子域部分覆盖时必须保留；域名关系按 DNS
标签判断。`DOMAIN` 不能完整覆盖 `DOMAIN-SUFFIX`；固定源后缀含广告 `DOMAIN-KEYWORD`
时可判为完整覆盖。KEYWORD 能在合法子域前缀出现时也属于范围相交，因此“完全缺失”
可能为 0；这只影响统计分类，不会把部分重叠规则排除。

第一阶段已发布并核实 HEAD 与远端一致后，记录完整 `BASELINE_COMMIT`。从 GMOogway
当前 master 获取完整 `SOURCE_COMMIT`，按该固定提交地址下载 `sr_reject_list.module`，
将源文件、提交号、下载地址和 SHA-256 保存在本次独立临时目录。不得复用旧候选或统计。

以下命令的变量须由本次实际工具输出赋值；日期按 Asia/Taipei。生成器只写临时候选，
不能覆盖正式模块和基线。校验器不导入生成器，使用独立解析和反转 DNS 标签排序索引
重算全部结果；`--install` 仅在验证通过且基线、原模块未变化时原子替换正式模块。

```bash
python3 scripts/build_gmoogway_complement.py \
  --source "$RUN_DIR/sr_reject_list.module" --source-commit "$SOURCE_COMMIT" \
  --baseline-commit "$BASELINE_COMMIT" --date "$RUN_DATE" \
  --output "$RUN_DIR/candidate.module" --stats "$RUN_DIR/generation.json"
python3 scripts/verify_gmoogway_complement.py \
  --source "$RUN_DIR/sr_reject_list.module" --source-commit "$SOURCE_COMMIT" \
  --baseline-commit "$BASELINE_COMMIT" --date "$RUN_DATE" \
  --module "$RUN_DIR/candidate.module" --stats "$RUN_DIR/validation.json" --install
git diff --check
python3 -m unittest tests.test_gmoogway_complement tests.test_sync_johnshall_adblock
```

`generation.json` 和 `validation.json` 分别记录独立计算的完整覆盖、部分重叠、完全缺失、
DIRECT/PROXY 及双冲突数。后三种范围统计均在排除完整覆盖后、排除路由冲突前计数；
源与基线哈希、源提交、基线提交及产物哈希也有记录。两份统计的共同字段必须一致。
若实现或校验失败，应定位、修复并重跑，不能直接发布失败候选。未知源类型或格式应停止，
不能默默跳过。不重新下载依赖，不改变代理/VPN/权限。

阶段二只提交 `modules/gmoogway-reject-complement.module`，中文提交信息为
`更新无路由冲突的广告补集模块`。推送后从模块的 GitHub Raw 地址回读，核对 SHA-256
与本地一致、HEAD 等于最新 origin/main。生成器和校验器不自行联网、暂存、提交或推送。
规则增量相对各阶段开始的有效规则集合计算；注释和元数据不计，派生配置不重复计数。

### 全直连去广告配置与组合模块

不需要代理服务、只希望使用 Shadowrocket 本地规则拦截功能的设备，应导入以下基础配置：

```text
https://raw.githubusercontent.com/buyunhao/shadowrocket-config/main/shadowrocket_adblock-only.conf
```

并安装以下远程模块：

```text
https://raw.githubusercontent.com/buyunhao/shadowrocket-config/main/modules/adblock-only-combined.module
```

基础配置不包含 `PROXY` 策略、代理节点、MITM、脚本或 URL Rewrite；模块只包含
`REJECT` 规则。启用基础配置与模块后，将 Shadowrocket 的“全局路由”设为“配置”：
命中模块的请求会被拒绝，其余流量由 `FINAL,DIRECT` 直连。

组合模块由当前 `rules/adblock.list` 与当前
`modules/gmoogway-reject-complement.module` 生成。生成时保留完整三源列表，并删除
已经被三源 `DOMAIN-SUFFIX` 或 `DOMAIN-KEYWORD` 规则完整覆盖的 GMOogway 补集项。
GMOogway 输入必须已经完成 DIRECT/PROXY 冲突过滤。
模块头保留四个上游的来源与许可信息：Johnshall 为 CC BY-SA 4.0，AWAvenue 和
GMOogway 为 GPL-3.0，anti-AD 为 MIT；各来源内容仍受其原许可约束。

### 离线验收与发布边界

仓库根目录运行以下命令。第一条运行三组测试、检查工作区与暂存区差异，并对照当前两个输入检查组合模块。
第二条可单独核对组合模块。两条命令都不更新仓库产物、不联网、不提交、不推送。

```bash
bash scripts/check.sh
python3 scripts/build_adblock_only_module.py --check
```

`check.sh` 返回 0 表示本地检查通过，1 表示检查未通过，2 表示参数或运行环境有误。
本地检查不能替代上游有效性、远端回读和设备实测。手工维护收尾时运行完整检查。
手工默认只检查组合模块，若已落后则单独报告差异。重建和发布分别核对本次授权。

定时任务第三阶段先复核工作树和远端基线。只使用本轮前两阶段已发布并回读一致的
`rules/adblock.list` 和 `modules/gmoogway-reject-complement.module`，不重新刷新上游。
保存基线提交、两份输入的 SHA-256、原组合模块快照及哈希。只用
`python3 -I -B scripts/build_adblock_only_module.py` 重建。核实两份输入逐字节未变，
只有 `modules/adblock-only-combined.module` 允许变化。依次运行 `git diff --check`、
`python3 -I -B scripts/build_adblock_only_module.py --check` 和 `bash scripts/check.sh`，
保留各项结果与产物 SHA-256。全部通过且有变化才单独提交该模块。
确认待推仅此提交、远端仍为本阶段基线后再推送，不强推。
无论是否有变化，均须核对远端提交和该模块的 Raw 文件 SHA-256。分阶段报告结果，
任一阶段未核实均不能宣称全部产物已同步。

该配置不使用 HTTPS 解密、脚本或 URL Rewrite。域名/IP 拦截无法保证去除所有广告，
也可能出现误杀；遇到异常时应先结合 Shadowrocket 日志确认命中的规则。

### 更新配置

如果使用远程配置 URL 导入，可以在 Shadowrocket 中手动刷新配置。

如果是本地导入，建议每次修改后重新导入或覆盖原配置。

## 连通性测试 URL

可用于 Shadowrocket 节点连通性测试的 URL：

```text
https://www.gstatic.com/generate_204
```

也可以使用 Apple 的测试地址：

```text
https://www.apple.com/library/test/success.html
```

如果 Shadowrocket 显示所有节点测试超时，但实际浏览器仍可访问外网，不一定代表节点不可用。可能原因包括：

- 测试 URL 被当前网络、DNS 或规则特殊处理。
- 节点服务商对测试地址连接质量较差。
- Shadowrocket 的测速路径和真实应用访问路径不同。
- DNS 解析结果、策略组命中、TUN 行为与预期不一致。

建议同时结合浏览器访问、App Store、iMessage、iCloud、终端 `curl` 等真实场景判断节点是否可用。

## 配置重点

### General

`skip-proxy` 用于系统代理例外，`tun-excluded-routes` 用于 TUN 旁路路由。公网旁路应限定为明确需要绕行的服务器 `/32`，不要把大量公网 IP 段排除，否则可能绕过 Shadowrocket 的规则系统，导致分流不可控。

常见排除范围包括：

```text
10.0.0.0/8
100.64.0.0/10
127.0.0.0/8
169.254.0.0/16
172.16.0.0/12
192.168.0.0/16
224.0.0.0/4
255.255.255.255/32
```

### FFSB 与 Shadowrocket 共存

在三份配置里搜索 `FFSB 专线域名与隧道旁路`，就能找到 `[General]` 末尾的专线设置和紧接着的 `[Rule]` 入口直连清单。
新增入口时，把同一个 `/32` 追加到 `tun-excluded-routes` 末尾和 FFSB 直连清单末尾，两处按相同顺序维护。

三份维护配置的 `skip-proxy` 包含 2026-10-20 本机 FFSB 下发的 25 项专线域名，
覆盖 Claude 服务、`ip.net.coffee`、`api.ipify.org`、`icanhazip.com`、
`ifconfig.me` 及 FFSB 服务域名。这样遵循系统代理设置的浏览器可交由
macOS 的 FFSB 专用 DNS 和路由处理。未加入 `*.claude.ai`，
因为 `downloads.claude.ai` 不在当前专线清单内。

`185.180.19.201/32`、`185.180.19.82/32`、`147.93.172.146/32`、
`46.137.223.142/32`、`168.138.173.107/32`、`54.179.22.95/32`、`56.10.168.58/32`、
`129.221.238.59/32`、`18.141.28.61/32`
同时列入 TUN 旁路和精确 IP 直连规则。`46.137.223.142/32`、`168.138.173.107/32`
于 2026-11-03 根据本机 FFSB 的实际节点端点补充；`54.179.22.95/32`、`56.10.168.58/32`
于 2026-11-13 根据 FFSB 官方自检脚本的新入口清单补充，原有旁路保留。
`129.221.238.59/32`（2026-11-19）和 `18.141.28.61/32`（2026-11-22）均经本机 FFSB 确认为当时的隧道端点。
只有 `DIRECT` 规则不等于绕过 TUN。
`always-real-ip = link.fufeishangban.com` 让控制端域名返回真实 DNS 地址，
不改变该域名的路由策略，也不扩大到全部 Claude 域名。
Claude 原有 `PROXY` 规则保留，不添加 Claude 域名 `DIRECT`。
FFSB 依赖系统中的分域 DNS 配置，因此不要直接将本配置改为所有 DNS 远端解析。

本配置需与正在运行且已下发域名路由的 FFSB 配合。更新后检查这些服务器的路由、
FFSB 专线出口和普通代理出口；不能仅凭 FFSB 的控制连接 `Connected` 判断专线可用。
专线清单或服务器改变时需同步调整。其他设备的实际兼容性需单独验证。

### DNS

DNS 配置建议优先考虑稳定性，而不是单纯追求加密 DNS 或复杂规则。

对于国内直连域名，可以优先使用当前网络或路由器 DNS；对于代理域名，则交由规则和最终策略决定。这样可以降低 DoH 初始化失败、DNS 解析超时、节点全部显示超时等问题出现的概率。

### Apple 服务

Apple 服务建议谨慎分流。以下域名通常与 iMessage、FaceTime、iCloud、App Store、Apple Push Notification service 等服务相关：

```text
apple.com
icloud.com
mzstatic.com
cdn-apple.com
push.apple.com
courier.push.apple.com
ess.apple.com
```

在中国大陆网络环境下，Apple CDN、App Store 资源、系统更新等通常直连更稳定；部分认证、推送或海外服务则需要结合实际网络环境测试后决定直连或代理。

## 常见问题

### 所有节点测速都超时，但实际可以访问外网？

这通常是测速 URL、DNS、策略组或 Shadowrocket 测试机制导致的误判。建议更换测试 URL，并用真实访问场景验证。

### iMessage 发送慢或不稳定怎么办？

可以优先检查以下项目：

1. Apple Push 相关域名是否被错误代理或错误直连。
2. DNS 是否稳定。
3. TUN 排除路由是否过宽。
4. 当前节点是否对 Apple 服务连接质量较差。
5. macOS 信息 App、iCloud、Apple ID 登录状态是否正常。

### 国内网站访问变慢怎么办？

检查国内域名、国内 IP、CDN 域名是否正确直连。如果 TUN 排除路由配置过宽，也可能导致规则系统失效，出现看似直连但行为不可控的问题。

## 维护建议

- 修改配置前先备份旧版本。
- 每次只调整一类规则，便于定位问题。
- Apple 服务、DNS、TUN 路由建议分开测试。
- 重要变更写清楚 commit message，方便回滚。
- 节点测速结果仅作参考，应以真实应用体验为准。

## 免责声明

本仓库配置仅用于个人网络环境优化与学习研究。不同地区、运营商、节点服务商、系统版本和 Shadowrocket 版本下表现可能不同，请根据实际环境自行调整。
