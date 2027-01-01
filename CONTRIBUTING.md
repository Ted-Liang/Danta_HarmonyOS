# 参与开发

可以从一条熟悉的操作开始读代码。比如从茶楼打开帖子，点星标，再打开收藏列表。页面从 [ThreadTools](forum/src/main/ets/reading/ThreadTools.ets) 发出收藏请求，[Favorites](forum/src/main/ets/collection/HoleCollection.ets) 接收服务器返回的收藏列表。各页通过同一账号的 [Posts](forum/src/main/ets/api/PostData.ets) 读写同一篇帖子。列表返回得再晚，也只负责初始化尚未读到的计数。

## 去哪里改

| 任务 | 代码入口 |
| --- | --- |
| 从桌面卡片打开页面 | [解析系统入口](entry/src/main/ets/navigation/EntryLink.ets) → [处理目标](entry/src/main/ets/navigation/OpenTarget.ets) → [目的页和参数](entry/src/main/ets/navigation/Routes.ets) |
| 从电脑接续阅读 | [系统扫码](entry/src/main/ets/platform/ScanThread.ets)、外部链接和茶楼共用[链接解析](core/src/main/ets/ThreadLink.ets)。外部链接与扫码结果交给 [OpenTarget](entry/src/main/ets/navigation/OpenTarget.ets)，茶楼用全站楼层号查找对应帖子 |
| 校园服务登录、二次验证和社区登录 | [复旦会话](identity/src/main/ets/fudan/FudanSession.ets) 与 [社区会话](identity/src/main/ets/community/CommunitySession.ets) 分别管理凭证。[AppSession](entry/src/main/ets/start/AppSession.ets) 按账号创建业务对象 |
| 课表与日历 | [学期与课表](academic/src/main/ets/timetable/TimetableRepository.ets) → [每日课次](academic/src/main/ets/timetable/Lesson.ets) → [日历事件](academic/src/main/ets/calendar/CourseEvents.ets) → [系统日历](entry/src/main/ets/platform/StudyCalendar.ets) |
| 首页卡片和校园服务 | [CampusHome](campus/src/main/ets/board/CampusHome.ets) 串起各项服务。[CardOrder](campus/src/main/ets/board/CardOrder.ets) 定义布局，[widget](entry/src/main/ets/widget) 负责在桌面展示摘要 |
| 茶楼与评教 | [茶楼](forum/src/main/ets) 按信息流、搜索、阅读和写作组织。[课程组](reviews/src/main/ets/course/CourseGroup.ets) 处理教师与教学班的对应关系 |
| 多个页面共用的交互 | [design](design/src/main/ets) 管理标题、按压、菜单和半窗。[core](core/src/main/ets) 提供校历时间、账号存储与请求状态 |

校园页面的路由名以 `school/` 开头。需要参数的页面在 [Routes](entry/src/main/ets/navigation/Routes.ets) 定义参数类型，页面由 [SchoolDestination](entry/src/main/ets/navigation/SchoolDestination.ets) 创建。例如，从某册馆藏预约图书时会传入书名和馆藏信息，从「我的图书馆」直接打开时则显示读者的在借列表。读者授权随当前校园账号保存于内存。

## 本地测试

先按 [运行说明](README.md) 设置好 PowerShell 环境。在项目根目录运行七个模块的本地测试。

```powershell
$modules = 'academic@default,campus@default,entry@default,identity@default,forum@default,core@default,reviews@default'
& $hvigor test --mode module -p "module=$modules" -p product=default -p buildMode=debug --no-daemon
```

只改茶楼时，可把 `$modules` 设为 `'forum@default'`。每个模块的用例写在 `src/test/List.test.ets`，逐项结果在 `.test/default/intermediates/test/coverage_data/test_result.txt`。例如 [课表测试](academic/src/test/List.test.ets) 用跨年秋季学期覆盖寒假重叠和个人校历，[茶楼测试](forum/src/test/List.test.ets) 模拟取消收藏后旧列表返回。

## 提交改动

先写清楚用户做了什么、页面应该怎样响应。新增分支应当能对应具体操作或服务返回值。把日期、同一条记录的归属和请求结果放在负责它们的模块里。界面从已有数据计算显示值。跨模块改动从各自的 `Index.ets` 导出需要共享的类型。

修复问题时，把能重现它的输入写成小用例。界面和系统能力请写明实际试过的设备、操作和结果。截图与示例使用通用内容，账号凭证和开发签名保留在本机。新增界面文字跟随模块的 `base`、`en`、`zh_Hant`、`ja` 资源。
