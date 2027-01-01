<div align="center">
  <img src="AppScope/resources/base/media/icon_foreground.png" width="108" alt="旦挞猫图标">
  <h1>旦挞 · HarmonyOS</h1>
  <p>为复旦同学做的鸿蒙原生客户端</p>
  <p>
    <a href="#用起来是什么样">功能与设计</a> ·
    <a href="https://danta.ruanku.site/design/">设计图鉴</a> ·
    <a href="#运行项目">运行项目</a> ·
    <a href="CONTRIBUTING.md">参与开发</a> ·
    <a href="CHANGELOG.md">版本记录</a>
  </p>
</div>

这是 [旦挞 DanXi](https://github.com/DanXi-Dev/DanXi) 的鸿蒙社区版本，使用 ArkTS 和 ArkUI 构建。课表、校园服务、茶楼和评教都在这里，也结合鸿蒙的交互方式重新设计了界面。

做这个版本时，我想把每天都会打开的功能做得更顺手一些：打开首页就能看到下一班校车、校园卡余额和寝室余电；想多看一点时，点开卡片，又能找到完整的账单和变化趋势。希望你既能把它当作趁手的校园工具，也能在使用时发现一些有意思的小细节。

![校园、茶楼、评教与日程四个页面的设计稿](docs/images/overview.png)

<p align="center"><sub>界面设计稿，图中内容为示例数据</sub></p>

想亲手试试这些界面？可以打开[鸿蒙版设计图鉴](https://danta.ruanku.site/design/)，浏览各个功能的设计说明，切换场景、屏幕宽度和深色模式。页面使用示例数据，可以自由浏览和操作。

## 用起来是什么样

### 首页，由你来安排

首页用卡片组织校园服务：校车显示方向和接下来的班次，空教室展示楼宇的可用情况，图书馆按校区显示在馆人数。长按卡片可以调整顺序，也可以在首页底部添加或隐藏服务。复旦码放在页首，需要时随手就能打开。

课程、校车、校园卡余额和寝室余电还可以放到鸿蒙桌面。回到应用里，卡片会带你打开对应的页面。

### 寝室用电，留下永久的记录

余电当然要一眼看见，用电变化也值得好好记录。用电页面可以按日、周、月、半年和年查看，切换用电量和剩余电量，点开曲线查看具体读数。缺少记录的日期会在图表中留出来，统计也会说明实际包含的天数。

每次更新时，旦挞会补齐学校目前提供的记录，并将较早的数据保存在本机。这样随着平时使用，就能慢慢积累起更长时间的用电历史；换手机时可以导出备份，再把记录合并回来。

![寝室用电、每日记录与备份界面设计稿](docs/images/electricity.png)

<p align="center"><sub>寝室用电设计稿，图中内容为示例数据</sub></p>

### 校园卡，同样能记录和分析

校园卡页面把消费、入账和余额变化整理成可以切换的图表。你可以按日、周、月等时间查看，也可以往下翻每天的流水，看看钱花在了哪里、入账来自哪里。

读取过的流水按月保存在本机，日常更新会接着同步近期记录。用得越久，回看过去的消费也越方便。

### 选课时，找到想看的那位老师

一门课可能有很多教学班，同一位老师也可能和不同的老师合开。在评教里搜索教师姓名或拼音，就能找到这位老师参与的教学班和评价；想了解单独授课的情况，也可以直接筛选。

![按教师查找课程评价的界面设计稿](docs/images/teachers.png)

<p align="center"><sub>教师筛选设计稿，图中内容为示例数据</sub></p>

### 熟悉的旦挞，在鸿蒙上继续用

日程页可以按学期查看周课表、日程和考试安排，课表与考试支持分别同步到系统日历，也可以导出 ICS。图书馆可以查询馆藏、借阅和续借，体育场馆可以查看可预约时段，再前往校方页面办理预约。

茶楼保留了分区、搜索、发帖、回复、收藏和订阅。帖子号、楼层号和链接都可以直接打开；在电脑上看到想继续读的帖子，也可以扫描接续二维码，回到手机上继续看。

界面使用鸿蒙原生组件、系统符号和半窗等交互，校园首页、课表与阅读页面也围绕手机上的实际使用重新安排。希望它在保留旦挞熟悉功能的同时，能成为一个有自己样子的鸿蒙应用。

## 运行项目

当前为开发版，支持 HarmonyOS 6.1.1（API 24）及以上版本。工程使用 DevEco Studio 26.0.1 和 HarmonyOS SDK 26.0.1，包名为 `com.fduhole.danxi.ark` （开发过程遗留问题，11月鸿蒙 Flutter 版本的包名为 com.fduhole.danxi ，计划后期上线前将 ArkTS 版本回并至 com.fduhole.danxi 包名）

1. 在 DevEco Studio 中打开本仓库，等待工程同步。
2. 选择 `entry` 模块和运行设备。真机运行前，在 **Signing Configs** 中配置自己的调试签名。
3. 点击 **Run**。复旦账号用于课表和校园服务，旦挞账号用于茶楼和评教，可在应用设置中分别登录。

<details>
<summary>在 Windows 上通过命令行构建</summary>

在工程根目录打开 PowerShell，将 `$ide` 改为本机的 DevEco Studio 安装路径：

```powershell
$ide = 'D:\Program Files\DevEco Studio'
$env:DEVECO_SDK_HOME = "$ide\sdk"
$env:JAVA_HOME = "$ide\jbr"
$env:PATH = "$ide\tools\node;$ide\tools\ohpm\bin;$ide\sdk\default\openharmony\toolchains;$env:JAVA_HOME\bin;$env:PATH"
$hvigor = "$ide\tools\hvigor\bin\hvigorw.bat"

ohpm.bat install --all
& $hvigor assembleHap --mode module -p module=entry@default -p product=default -p buildMode=debug --no-daemon
```

构建产物位于 `entry/build/default/outputs/default/`。可通过 `hdc list targets` 查看设备，再使用 `hdc -t 设备标识 install -r HAP文件路径` 安装。真机使用配置签名后生成的 `entry-default-signed.hap`，模拟器可使用 `entry-default-unsigned.hap`。

</details>

## 项目结构

```text
entry/      应用入口、页面导航与系统能力
campus/     校园首页与校园服务
academic/   课表、日程与考试
forum/      茶楼
reviews/    评教
identity/   复旦与社区账号
design/     界面组件与交互
core/       网络、存储等基础能力
```

想参与开发或了解各功能的代码入口，可以从 [贡献指南](CONTRIBUTING.md) 开始。欢迎通过 Issue 分享使用中遇到的问题，也欢迎提交 Pull Request。

## 致谢

感谢 [DanXi](https://github.com/DanXi-Dev/DanXi) 的开发者和所有贡献者，也感谢与 [GoodNima 的鸿蒙版](https://github.com/GoodNima/DanXi_HarmonyOS) 一同探索旦挞鸿蒙的未来。

本项目采用 [GNU GPL v3](LICENSE) 许可。数学键盘组件采用 [Apache 2.0](entry/src/main/resources/rawfile/Apache-2.0.txt) 许可。
