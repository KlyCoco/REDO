import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'task_model.dart';

// --- 核心配置文件 (已修正色号为 #D32F2F) ---
class AppConfig {
  static const Color redMain = Color(0xFFD32F2F);
}

void main() => runApp(const RedoApp());

class RedoApp extends StatefulWidget {
  const RedoApp({super.key});
  @override
  State<RedoApp> createState() => _RedoAppState();
}

class _RedoAppState extends State<RedoApp> {
  ThemeMode _themeMode = ThemeMode.light;
  void updateTheme(bool isDark) => setState(() => _themeMode = isDark ? ThemeMode.dark : ThemeMode.light);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'REDO 锐度',
      builder: (context, child) {
      return MediaQuery(
        // 强制全局 24 小时制，这样无论手机系统怎么设，App 都只认 24h
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      );
    },
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: AppConfig.redMain,
        scaffoldBackgroundColor: const Color(0xFFF8F7F7),
        cardColor: Colors.white,
        appBarTheme: const AppBarTheme(surfaceTintColor: Colors.transparent),
        colorScheme: ColorScheme.fromSeed(seedColor: AppConfig.redMain, primary: AppConfig.redMain),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
        primaryColor: AppConfig.redMain,
        appBarTheme: const AppBarTheme(surfaceTintColor: Colors.transparent),
        colorScheme: ColorScheme.fromSeed(brightness: Brightness.dark, seedColor: AppConfig.redMain, primary: AppConfig.redMain),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: MainPage(onThemeToggle: updateTheme),
    );
  }
}

class MainPage extends StatefulWidget {
  final Function(bool) onThemeToggle;
  const MainPage({super.key, required this.onThemeToggle});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  List<Task> tasks = [];
  List<String> modules = ["全部", "生活"];
  Map<String, String> moduleTimes = {};
  String _currentModule = "全部";
  String _defaultModule = "全部";
  DateTime _selectedDate = DateTime.now();
  int _currentIndex = 0;
  String _timeMode = "滚动";
  bool _sDate = true;
  String _dateStatMode = "单日";
  bool _sModule = true;
  bool _sDoneOnly = false;
  bool _sHideCompletedInStats = false; // 隐藏已完成（统计模块展开）
  bool _sHideEndedInStats = false; // 隐藏已结项（统计模块展开）
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<File> get _file async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/redo_final_v7.json');
  }

  //自动备份函数
  Future<void> _backupIfNeeded(Map<String, dynamic> data) async {
    // 用一个标记避免每次启动都备份
    final migrated = data['migratedTo26'] == true;
    if (migrated) return;

    final dir = await getApplicationDocumentsDirectory();
    final src = File('${dir.path}/redo_final_v7.json');

    if (await src.exists()) {
      final ts = DateTime
          .now()
          .millisecondsSinceEpoch;
      final backup = File('${dir.path}/redo_backup_before_26_$ts.json');
      await backup.writeAsString(await src.readAsString());
    }
  }

  void _migrateCompletedDatesIfNeeded(Map<String, dynamic> data) {
    if (data['migratedTo26'] == true) return;

    for (final t in tasks) {
      if (t.repeat == "单次") {
        // 单次：只保留自己那天的完成记录（可选，稳一点）
        // 也可以不动
        continue;
      }

      final Set<String> migrated = {};

      for (final s in t.completedDates) {
        DateTime d;
        try {
          d = DateFormat('yyyy-MM-dd').parse(s);
        } catch (_) {
          continue;
        }

        final ck = _cycleKeyFor(t, d);
        if (ck != null) {
          migrated.add(ck);
        } else {
          // 如果算不出（极少），保留原值不丢
          migrated.add(s);
        }
      }

      t.completedDates = migrated.toList()
        ..sort();
    }

    data['migratedTo26'] = true;
  }


  Future<void> _loadAllData() async {
    try {
      final f = await _file;
      if (!await f.exists()) return;

      final data = jsonDecode(await f.readAsString());

      // ✅ D-1：先备份（只在第一次迁移前）
      await _backupIfNeeded(data);

      // ✅ D-2：先用旧数据初始化 state（让 tasks 可用）
      setState(() {
        tasks = (data['tasks'] as List).map((e) => Task.fromJson(e)).toList();
        modules = List<String>.from(data['modules']);
        moduleTimes = Map<String, String>.from(data['mTimes'] ?? {});
        _timeMode = data['timeMode'] ?? "滚动";
        _sDate = data['sDate'] ?? true;
        _dateStatMode = data['dateStatMode'] ?? "单日";
        _sModule = data['sModule'] ?? true;
        _sDoneOnly = data['sDoneOnly'] ?? false;
        _sHideCompletedInStats = data['sHideCompletedInStats'] ?? false;
        _sHideEndedInStats = data['sHideEndedInStats'] ?? false;
        _isDark = data['isDark'] ?? false;
        _defaultModule = data['defaultModule'] ?? "全部";
        _currentModule = _defaultModule;
      });

      // ✅ D-3：做一次迁移（只会跑一次）
      _migrateCompletedDatesIfNeeded(data);

      // ✅ D-4：把迁移结果写回文件（含 migratedTo26 标记）
      await _saveAllData();

      if (_isDark) widget.onThemeToggle(true);
    } catch (e) {
      debugPrint("Load Error: $e");
    }
  }


  Future<void> _saveAllData() async {
    final f = await _file;
    await f.writeAsString(jsonEncode({
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'modules': modules,
      'mTimes': moduleTimes,
      'timeMode': _timeMode,
      'sDate': _sDate,
      'dateStatMode': _dateStatMode,
      'sModule': _sModule,
      'sDoneOnly': _sDoneOnly,
      'sHideCompletedInStats': _sHideCompletedInStats,
      'sHideEndedInStats': _sHideEndedInStats,
      'isDark': _isDark,
      'defaultModule': _defaultModule,
      'migratedTo26': true,
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme
            .of(context)
            .scaffoldBackgroundColor,
        elevation: 0,
        title: const Text("REDO 锐度", style: TextStyle(
            fontWeight: FontWeight.w900, color: AppConfig.redMain)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.1), height: 1.0),
        ),
        actions: [_currentIndex == 0 ? _buildModuleBtn() : const SizedBox()],
      ),
      body: _buildBody(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _currentIndex == 3 ? null : FloatingActionButton(
        onPressed: _showAddSheet,
        backgroundColor: AppConfig.redMain,
        elevation: 2,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      bottomNavigationBar: BottomAppBar(
        height: 65,
        padding: EdgeInsets.zero,
        elevation: 10,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.list_alt, "任务"),
            _buildNavItem(1, Icons.calendar_month, "日历"),
            const SizedBox(width: 48),
            _buildNavItem(2, Icons.analytics_outlined, "统计"),
            _buildNavItem(3, Icons.settings_outlined, "设置"),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSel = _currentIndex == index;
    return Expanded( // 使用 Expanded 撑满
      child: InkWell(
        onTap: () => setState(() => _currentIndex = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center, // 居中
          mainAxisSize: MainAxisSize.max,
          children: [
            Icon(
                icon, color: isSel ? AppConfig.redMain : Colors.grey, size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(
                color: isSel ? AppConfig.redMain : Colors.grey, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildTaskView();
      case 1:
        return _buildCalendarView();
      case 2:
        return _buildStatsView();
      case 3:
        return _buildSettingsView();
      default:
        return Container();
    }
  }

  // --- 统计视图 (包含占位提示) ---
  Widget _buildStatsView() {
    if (!_sDate && !_sModule) {
      return const Center(child: Text("未开启统计功能",
          style: TextStyle(color: Colors.grey, fontSize: 16)));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 100),
      children: [
        if (_sDate) GestureDetector(
          onTap: _dateStatMode == "单日"
              ? _showSingleDayStats
              : _showHistoryListModal,
          child: _buildDateCard(),
        ),
        if (_sModule) ...modules.where((m) => m != "全部").map((m) =>
            _buildModuleStatCard(m)),
      ],
    );
  }

  // --- 统计辅助方法 ---
  void _showSingleDayStats() async {
    DateTime? p = await showDatePicker(context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2023),
        lastDate: DateTime.now());
    if (p == null) return;
    String ds = DateFormat('yyyy-MM-dd').format(p);
    var ts = tasks.where((t) => _isTaskActiveOnDate(t, p)).toList();
    int done = ts
        .where((t) => t.completedDates.contains(ds))
        .length;
    int total = ts.length;
    showDialog(context: context, builder: (ctx) =>
        AlertDialog(
          title: Text("$ds 统计"),
          content: Text("完成率: ${ts.isEmpty ? 0 : (done / ts.length * 100)
              .toInt()}%\n完成数: $done / ${ts.length}"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text("确定"))
          ],
        ));
  }

  void _showHistoryListModal() {
    List<DateTime> pastDays = List.generate(
        30, (i) => DateTime.now().subtract(Duration(days: i)));
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (ctx) =>
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                const Text("历史记录", style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
                const Divider(),
                Expanded(child: ListView.builder(
                  itemCount: pastDays.length,
                  itemBuilder: (c, i) {
                    String ds = DateFormat('yyyy-MM-dd').format(pastDays[i]);
                    var ts = tasks.where((t) =>
                        _isTaskActiveOnDate(t, pastDays[i])).toList();
                    if (ts.isEmpty) return const SizedBox();
                    int d = ts
                        .where((t) => t.completedDates.contains(ds))
                        .length;

                    return ListTile(
                        title: Text(ds),
                        trailing: Text("${(d / ts.length * 100).toInt()}%",
                            style: const TextStyle(
                                color: AppConfig.redMain,
                                fontWeight: FontWeight.bold)));
                  },
                ))
              ]),
            ));
  }

  bool _isTaskActiveOnDate(Task t, DateTime d) {
    DateTime viewDate = DateTime(d.year, d.month, d.day);
    DateTime taskCreateDate = DateFormat('yyyy-MM-dd').parse(t.date);
    DateTime pureCreateDate = DateTime(
        taskCreateDate.year, taskCreateDate.month, taskCreateDate.day);
    // 1. 时间线过滤：创建日期之前不显示
    if (viewDate.isBefore(pureCreateDate)) return false;
    // 2. 结项拦截：只有【超过】了结项日期才不显示，结项当天和之前都要显示！
    if (t.endDate != null) {
      DateTime end = DateFormat('yyyy-MM-dd').parse(t.endDate!);
      DateTime pureEndDate = DateTime(end.year, end.month, end.day);
      if (viewDate.isAfter(pureEndDate)) return false;
    }
    // 3. 频率匹配
    String dateStr = DateFormat('yyyy-MM-dd').format(d);
    if (t.repeat == "单次") return t.date == dateStr;
    if (t.repeat == "每天") return true;
    if (t.repeat == "每周") return taskCreateDate.weekday == d.weekday;
    if (t.repeat == "工作日") return d.weekday >= 1 && d.weekday <= 5;
    if (t.repeat == "每月") return taskCreateDate.day == d.day;
    if (t.repeat == "每年")
      return taskCreateDate.month == d.month && taskCreateDate.day == d.day;

    return false;
  }

  // ====== 周期工具：给重复任务算“当前周期那一次”的日期（cycleKey）======
  DateTime _pure(DateTime d) => DateTime(d.year, d.month, d.day);

  String _fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  DateTime _parse(String s) => DateFormat('yyyy-MM-dd').parse(s);

  bool _isDueByRepeatOnly(Task t, DateTime d) {
    // 注意：这里只做“频率匹配”，不做 start/end 时间线拦截
    final DateTime taskCreateDate = _parse(t.date);
    final int weekday = d.weekday;

    if (t.repeat == "单次") return _fmt(d) == t.date;
    if (t.repeat == "每天") return true;
    if (t.repeat == "每周") return taskCreateDate.weekday == weekday;
    if (t.repeat == "工作日") return weekday >= 1 && weekday <= 5;
    if (t.repeat == "每月") return taskCreateDate.day == d.day;
    if (t.repeat == "每年")
      return taskCreateDate.month == d.month && taskCreateDate.day == d.day;

    return false;
  }

  bool _isInTimeline(Task t, DateTime d) {
    final DateTime view = _pure(d);
    final DateTime start = _pure(_parse(t.date));
    if (view.isBefore(start)) return false;

    if (t.endDate != null) {
      final DateTime end = _pure(_parse(t.endDate!));
      // 结项当天仍算在时间线内
      if (view.isAfter(end)) return false;
    }
    return true;
  }

  /// 返回：在 referenceDay 视角下，这个任务“当前周期对应的应做日期”
  /// - 单次：就是 t.date
  /// - 重复：找到 referenceDay 往前（包含当天）最近一次“应做日”
  String? _cycleKeyFor(Task t, DateTime referenceDay) {
    if (!_isInTimeline(t, referenceDay)) return null;
    if (t.repeat == "单次") return t.date;
    final DateTime ref = _pure(referenceDay);

    // 从 referenceDay 往回找最近一次“应做日”
    // 一般 400 天足够覆盖（含每年）
    for (int back = 0; back <= 400; back++) {
      final DateTime cand = ref.subtract(Duration(days: back));
      // 不能早于创建日
      final DateTime start = _pure(_parse(t.date));
      if (cand.isBefore(start)) break;
      // 不能晚于结项日（如果有）
      if (t.endDate != null) {
        final DateTime end = _pure(_parse(t.endDate!));
        if (cand.isAfter(end)) continue;
      }

      if (_isDueByRepeatOnly(t, cand)) {
        return _fmt(cand);
      }
    }

    return null;
  }

  /// 在 referenceDay 视角下：任务“当前周期”是否完成
  bool _isDoneInCycle(Task t, DateTime referenceDay) {
    final ck = _cycleKeyFor(t, referenceDay);
    if (ck == null) return false;

    // 单次也走这条即可（ck==t.date）
    return t.completedDates.contains(ck);
  }

  /// 在 referenceDay 视角下：任务今天是否“应做”（也就是 cycleKey 是否就是今天）
  bool _isDueToday(Task t, DateTime today) {
    final ck = _cycleKeyFor(t, today);
    return ck != null && ck == _fmt(today);
  }


  Map<String, int> _getTaskCumulativeProgress(Task t) {
    if (t.repeat == "单次") {
      return {
        "done": t.completedDates.isNotEmpty ? 1 : 0,
        "total": 1,
      };
    }
    //重复任务
    DateTime start = DateFormat('yyyy-MM-dd').parse(t.date);
    DateTime now = DateTime.now();
    // 确定计算的“终点” ---
    DateTime end;
    if (t.endDate != null) {
      // 如果任务已结项，计算的终点就是它结项的那天
      end = DateFormat('yyyy-MM-dd').parse(t.endDate!);
    } else {
      // 如果任务还在进行，计算到今天为止
      end = DateTime(now.year, now.month, now.day);
    }

    int requiredCount = 0;
    // 计算从开始到“终点”该任务一共应该打卡多少次
    // 这样如果任务停止了，它的 requiredCount 就固定住了，不再随时间增加
    for (int i = 0; i <= end
        .difference(start)
        .inDays; i++) {
      DateTime checkDay = start.add(Duration(days: i));
      if (_isTaskActiveOnDate(t, checkDay)) {
        requiredCount++;
      }
    }
    return {
      "done": t.completedDates.length, // 实际打卡次数
      "total": requiredCount == 0 ? 1 : requiredCount, // 截止到结项日或今日的应打卡次数
    };
  }

  Widget _buildDateCard() {
    final DateTime now = DateTime.now();
    final String todayStr = _fmt(now);

    // 只统计“今天应做”的任务（按模块过滤）
    final todayDueTasks = tasks.where((t) {
      if (_currentModule != "全部" && t.module != _currentModule) return false;

      // 单次：只在它那一天才算今日应做
      // 多次：只有今天属于它的 cycleKey 才算应做
      return _isDueToday(t, now);
    }).toList();

    final int doneCount = todayDueTasks.where((t) {
      // 当前周期完成
      return _isDoneInCycle(t, now);
    }).length;

    final int total = todayDueTasks.length;
    final double ratio = total == 0 ? 0 : doneCount / total;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppConfig.redMain,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _dateStatMode == "单日"
                      ? "今日进度 (选择日期)"
                      : "今日进度 (滚动记录)",
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  "${(ratio * 100).toInt()}%",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          // ✅ 新增：圆形统计圈（和模块卡一致风格）
          Row(
            children: [
              Text(
                "$doneCount/$total",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  value: ratio,
                  color: Colors.white,
                  strokeWidth: 4,
                  backgroundColor: Colors.white.withOpacity(0.25),
                ),
              ),
            ],
          ),

        ],
      ),
    );
  }


  Widget _buildModuleStatCard(String mName) {
    var allMTasks = tasks.where((t) => t.module == mName).toList();
    int totalCount = 0;
    int doneCount = 0;
    for (var t in allMTasks) {
      var p = _getTaskCumulativeProgress(t);
      doneCount += p['done']!;
      totalCount += p['total']!;
    }
    int progress = totalCount == 0 ? 0 : (doneCount / totalCount * 100).toInt();
    final bool disableExpand = _sDoneOnly && _sHideCompletedInStats &&
        _sHideEndedInStats;
    return Card(
      margin: const EdgeInsets.only(bottom: 12), elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: Colors.grey.withOpacity(0.1))),
      // ✅ 三个全勾选：不可展开，用 ListTile 顶替 ExpansionTile
      child: disableExpand
          ? ListTile(
        title: Text(
          "$mName - $progress%",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          "创建: ${moduleTimes[mName] ?? '未知'}",
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              "$doneCount/$totalCount",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppConfig.redMain,
              ),
            ),
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                value: progress / 100,
                color: AppConfig.redMain,
                strokeWidth: 3,
                backgroundColor: Colors.grey[100],
              ),
            ),
          ],
        ),

        // ✅ 新增：点一下弹提示
        onTap: () {
          final messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              //margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
              content: const Text(
                "已隐藏全部任务，取消任一隐藏选项即可展开",
                style: TextStyle(color: Colors.white),
              ),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        },
      )


      // ✅ 正常情况：照旧可展开
          : ExpansionTile(
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
        ),
        collapsedShape: const RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
        ),
        title: Text(
          "$mName - $progress%",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          "创建: ${moduleTimes[mName] ?? '未知'}",
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              "$doneCount/$totalCount",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppConfig.redMain,
              ),
            ),
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                value: progress / 100,
                color: AppConfig.redMain,
                strokeWidth: 3,
                backgroundColor: Colors.grey[100],
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(children: [
              ...allMTasks.map((t) {
                var taskP = _getTaskCumulativeProgress(t);
                String todayStr = DateFormat('yyyy-MM-dd').format(
                    DateTime.now());

                final DateTime now = DateTime.now();
                final bool isEnded = t.endDate != null;

                final bool isDoneCycle = _isDoneInCycle(t, now); // ✅ 当前周期完成
                final bool showAsFinished = isDoneCycle || isEnded;

                // ① 隐藏已结项
                if (_sHideEndedInStats && isEnded) {
                  return const SizedBox.shrink();
                }

                // ② 隐藏已完成（注意：结项已经在上面处理过了，这里只处理“完成但未结项”）
                if (_sHideCompletedInStats && isDoneCycle && !isEnded) {
                  return const SizedBox.shrink();
                }

                // ③ 隐藏未完成项
                if (_sDoneOnly && !showAsFinished) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ① 完成标识圆圈/旗子
                      SizedBox(
                        width: 26,
                        child: Icon(
                          isEnded
                              ? Icons.flag_rounded
                              : (isDoneCycle ? Icons.check_circle : Icons
                              .radio_button_unchecked),
                          color: showAsFinished ? AppConfig.redMain : Colors
                              .grey,
                          size: 18,
                        ),
                      ),

                      const SizedBox(width: 8),

                      // ② 文字（无限换行）+ “已结项”标签同行
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              t.content,
                              softWrap: true,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.25,
                              ),
                            ),
                            if (isEnded)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  "已结项",
                                  style: TextStyle(
                                      fontSize: 8, color: Colors.grey),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 10),

                      // ③ done/total
                      SizedBox(
                        width: 54,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Text(
                            "${taskP['done']}/${taskP['total']}",
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ]),
          )
        ],
      ),
    );
  }

  // --- 模块逻辑 (生活可删) ---
  void _confirmDeleteModule(String mName) {
    if (mName == "全部") return;
    showDialog(context: context, builder: (ctx) =>
        AlertDialog(
          title: const Text("确认删除"),
          content: Text("确认删除 “$mName” 模块吗？该操作不可撤销。"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text("取消")),
            TextButton(onPressed: () {
              setState(() {
                tasks.removeWhere((t) => t.module == mName);
                modules.remove(mName);
                moduleTimes.remove(mName);
                if (_currentModule == mName) _currentModule = "全部";
              });
              _saveAllData();
              Navigator.pop(ctx);
            }, child: const Text("删除", style: TextStyle(color: Colors.red))),
          ],
        ));
  }

  void _showModuleManager() {
    List<String> temp = List.from(modules.where((m) => m != "全部"));
    showModalBottomSheet(
        context: context, isScrollControlled: true, builder: (ctx) =>
        StatefulBuilder(builder: (c, setMS) =>
            Container(
              height: 500, padding: const EdgeInsets.all(20),
              child: Column(children: [
                const Text("模块管理", style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
                const Divider(),
                Expanded(child: ReorderableListView(
                  buildDefaultDragHandles: false,
                  onReorder: (o, n) =>
                      setMS(() {
                        if (n > o) n -= 1;
                        final i = temp.removeAt(o);
                        temp.insert(n, i);
                      }),
                  children: [
                    for (int index = 0; index < temp.length; index++)
                      ListTile(
                        key: ValueKey(temp[index]), // 确保 Key 唯一
                        // 【核心修改】：用 ReorderableDragStartListener 包裹左侧图标
                        leading: ReorderableDragStartListener(
                          index: index,
                          child: const Icon(Icons.drag_handle),
                        ),
                        title: Text(temp[index]),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => setMS(() => temp.removeAt(index)),
                        ),
                      ),
                  ],
                )),
                ElevatedButton(onPressed: () {
                  setState(() => modules = ["全部", ...temp]);
                  _saveAllData();
                  Navigator.pop(ctx);
                }, child: const Text("保存修改"))
              ]),
            )));
  }

  // --- 设置界面 ---
  Widget _buildSettingsView() {
    return ListView(padding: const EdgeInsets.all(15), children: [
      _buildSetSection("主题", [
        SwitchListTile(title: const Text("深色模式"),
            activeColor: AppConfig.redMain,
            value: _isDark,
            onChanged: (v) {
              setState(() => _isDark = v);
              widget.onThemeToggle(v);
              _saveAllData();
            }),
      ]),
      _buildSetSection("任务习惯", [
        ListTile(title: const Text("时间录入方式"),
            subtitle: Text(_timeMode),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showTimeModePicker),
        ListTile(title: const Text("默认启动模块"),
            subtitle: Text(_defaultModule),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showDefaultModulePicker),
        ListTile(title: const Text("模块管理"),
            subtitle: const Text("排序及删除"),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showModuleManager),
      ]),
      _buildSetSection("统计偏好", [
        CheckboxListTile(title: const Text("按日期统计"),
            activeColor: AppConfig.redMain,
            value: _sDate,
            onChanged: (v) {
              setState(() => _sDate = v!);
              _saveAllData();
            }),
        if (_sDate) Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Column(children: [
            RadioListTile<String>(title: const Text("单日呈现"),
                value: "单日",
                groupValue: _dateStatMode,
                activeColor: AppConfig.redMain,
                onChanged: (v) =>
                    setState(() {
                      _dateStatMode = v!;
                      _saveAllData();
                    })),
            RadioListTile<String>(title: const Text("列表呈现"),
                value: "列表",
                groupValue: _dateStatMode,
                activeColor: AppConfig.redMain,
                onChanged: (v) =>
                    setState(() {
                      _dateStatMode = v!;
                      _saveAllData();
                    })),
          ]),
        ),
        CheckboxListTile(title: const Text("按模块分类统计"),
            activeColor: AppConfig.redMain,
            value: _sModule,
            onChanged: (v) {
              setState(() => _sModule = v!);
              _saveAllData();
            }),
        if (_sModule)
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Column(
              children: [
                CheckboxListTile(
                  title: const Text("隐藏未完成任务"),
                  activeColor: AppConfig.redMain,
                  value: _sDoneOnly,
                  onChanged: (v) {
                    setState(() => _sDoneOnly = v!);
                    _saveAllData();
                  },
                ),
                CheckboxListTile(
                  title: const Text("隐藏已完成任务"),
                  activeColor: AppConfig.redMain,
                  value: _sHideCompletedInStats,
                  onChanged: (v) {
                    setState(() => _sHideCompletedInStats = v!);
                    _saveAllData();
                  },
                ),
                CheckboxListTile(
                  title: const Text("隐藏已结项任务"),
                  activeColor: AppConfig.redMain,
                  value: _sHideEndedInStats,
                  onChanged: (v) {
                    setState(() => _sHideEndedInStats = v!);
                    _saveAllData();
                  },
                ),
              ],
            ),
          ),

      ]),
    ]);
  }

  // --- 模块气泡菜单 ---
  Widget _buildModuleBtn() =>
      PopupMenuButton<String>(
        onSelected: (v) {
          if (v == "NEW")
            _showNewModuleDialog();
          else
            setState(() => _currentModule = v);
        },
        itemBuilder: (c) =>
        [
          const PopupMenuItem(value: "NEW", child: Text("新建模块 +")),
          const PopupMenuDivider(),
          ...modules.map((m) =>
              PopupMenuItem(value: m, child: Row(children: [
                Expanded(child: Text(m)),
                if (m != "全部") IconButton(
                    icon: const Icon(Icons.close, size: 16), onPressed: () {
                  Navigator.pop(c);
                  _confirmDeleteModule(m);
                })
              ])))
        ],
        child: Container(margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: AppConfig.redMain,
                borderRadius: BorderRadius.circular(20)),
            child: Center(child: Text(_currentModule, style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold)))),
      );

  // --- 任务列表渲染 ---
  Widget _buildTaskView({bool showModuleLabel = false}) {
    final List<Task> allVisibleTasks = getFilteredTasks();
    DateTime now = DateTime.now();
    String todayStr = DateFormat('yyyy-MM-dd').format(now); // 真正的今天

    // 如果是任务页，固定用 todayStr；如果是日历页，用选中的日期
    final String dateStr = _currentIndex == 0
        ? todayStr
        : DateFormat('yyyy-MM-dd').format(_selectedDate);

    if (allVisibleTasks.isEmpty) {
      return const Center(
          child: Text("此模块暂无任务", style: TextStyle(color: Colors.grey)));
    }
    if (_currentIndex == 0) {
      final DateTime now = DateTime.now();

      // ✅ 任务页：只做模块过滤，不做“今天应做”过滤
      //（你要的效果：未完成任务无论日期都在折叠外）
      final visible = allVisibleTasks;

      // ✅ 折叠逻辑：
      // - 未折叠：所有“未完成 且 未结项”
      // - 折叠：已完成 或 已结项
      final List<Task> unfinished = [];
      final List<Task> finished = [];

      for (final t in visible) {
        final bool isEnded = t.endDate != null;

        // ✅ 完成判断：单次看 t.date，多次看当前周期 ck
        bool isDone;
        if (t.repeat == "单次") {
          isDone = t.completedDates.contains(t.date);
        } else {
          isDone = _isDoneInCycle(t, now);
        }

        if (isDone || isEnded) {
          finished.add(t);
        } else {
          unfinished.add(t);
        }
      }

      // ✅ 折叠内排序：最近处理的（完成或结项）更靠上
      int score(Task t) {
        if (t.endDate != null) return _parse(t.endDate!).millisecondsSinceEpoch;
        if (t.completedDates.isEmpty) return -1;
        final latest = t.completedDates
            .map((s) => _parse(s).millisecondsSinceEpoch)
            .reduce((a, b) => a > b ? a : b);
        return latest;
      }

      finished.sort((a, b) => score(b).compareTo(score(a)));

      final String dateStrForCard = _fmt(now);

      return ListView(
        children: [
          ...unfinished
              .map((t) => _buildSingleTaskCard(t, dateStrForCard))
              .toList(),
          if (finished.isNotEmpty)
            ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                "已完成/结项 (${finished.length})",
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              children: finished
                  .map((t) => _buildSingleTaskCard(t, dateStrForCard))
                  .toList(),
            ),
        ],
      );
    } else {
      // 2. 日历页（_currentIndex == 1）：直接平铺所有任务
      return ListView(
        children: allVisibleTasks
            .map((t) => _buildSingleTaskCard(t, dateStr))
            .toList(),
      );
    }
  }

  //抽离出的任务卡片组件
  Widget _buildSingleTaskCard(Task t, String dateStr) {
    final prog = _getTaskCumulativeProgress(t);

    final DateTime refDay = DateTime.now();
    String targetDate;
    bool isDone;

    if (t.repeat == "单次") {
      targetDate = t.date;
      isDone = t.completedDates.contains(t.date);
    } else {
      // ✅ 多次任务：用“当前周期 cycleKey”当作这一次打卡的 key
      final ck = _cycleKeyFor(t, refDay);

      // 如果今天是应做日：ck == todayStr；如果今天不是应做日：ck 是最近一次应做日
      // 这样就能做到：本周一做完 → 周二到周日都显示已完成；下周一自动变未完成
      targetDate = ck ?? _fmt(refDay);
      isDone = ck != null && t.completedDates.contains(ck);
    }


    bool isEnded = t.endDate != null;
    bool showAsFinished = isDone || isEnded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
          color: Theme
              .of(context)
              .cardColor,
          borderRadius: BorderRadius.circular(15)
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 18, right: 8),

        // 如果结项了显示红旗，否则显示 Checkbox
        leading: isEnded
            ? Padding(
          padding: const EdgeInsets.only(left: 10, right: 12), // 居中对齐处理
          child: Icon(Icons.flag_rounded, color: AppConfig.redMain, size: 26),
        )
            : Checkbox(
          value: isDone, activeColor: AppConfig.redMain,
          onChanged: (v) {
            setState(() {
              if (isDone) {
                t.completedDates.remove(targetDate);
              } else {
                t.completedDates.add(targetDate);
              }
            });
            _saveAllData();
          },
        ),

        // --- 【修改 2】：标题文字样式 ---
        title: Transform.translate(
          offset: const Offset(-4, 0),
          child: Text.rich(
            TextSpan(
              children: [
                if (_currentIndex == 1) // 日历页显示模块标签
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Container(
                      margin: const EdgeInsets.only(right: 6, bottom: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppConfig.redMain.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(t.module,
                          style: const TextStyle(
                              color: AppConfig.redMain,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                TextSpan(
                  text: t.content,
                  style: TextStyle(
                    // 统一：只要 showAsFinished 为 true 就会划线并变浅
                    decoration: showAsFinished
                        ? TextDecoration.lineThrough
                        : null,
                    color: showAsFinished ? Colors.grey : null,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),

        // --- 【修改 3】：副标题样式 ---
        subtitle: Transform.translate(
          offset: const Offset(-4, 0),
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(t.date,
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  if (t.time != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(t.time!,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey)),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Text("[${t.repeat}]",
                        style: TextStyle(
                          // 如果结项了，[频率]也变成灰色
                            color: showAsFinished ? Colors.grey : AppConfig
                                .redMain,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),

        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
          onPressed: () {
            _confirmDeleteTask(t);
          },
        ),
      ),
    );
  }

  void _confirmDeleteTask(Task t) {
    // 如果是单次任务，直接走原来的物理删除流程
    if (t.repeat == "单次") {
      showDialog(
        context: context,
        builder: (ctx) =>
            AlertDialog(
              title: const Text("确认删除"),
              content: const Text("确定要删除这条单次任务吗？"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                      "取消", style: TextStyle(color: Colors.grey)),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => tasks.remove(t));
                    _saveAllData();
                    Navigator.pop(ctx);
                  },
                  child: const Text(
                      "删除", style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
      );
      return; // 结束函数，不执行后面的逻辑
    }
    // 如果是重复任务（每天、工作日、每周），则弹出“优雅退出”的选择框
    showDialog(
      context: context,
      builder: (ctx) =>
          AlertDialog(
            title: const Text("重复任务处理"),
            content: Text("“${t.content}” 是一个重复任务，你想如何处理？"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("取消", style: TextStyle(color: Colors.grey)),
              ),
              // 方案二的核心：逻辑删除
              TextButton(
                onPressed: () {
                  setState(() {
                    // 设为昨天结束，保留过去所有记录
                    t.endDate = DateFormat('yyyy-MM-dd').format(
                        DateTime.now().subtract(const Duration(days: 1))
                    );
                  });
                  _saveAllData();
                  Navigator.pop(ctx);
                },
                child: const Text(
                    "以后不再做", style: TextStyle(color: Colors.orange)),
              ),
              // 彻底抹除
              TextButton(
                onPressed: () {
                  setState(() => tasks.remove(t));
                  _saveAllData();
                  Navigator.pop(ctx);
                },
                child: const Text(
                    "删除所有痕迹", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  // --- 日历界面 ---
  Widget _buildCalendarView() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 10, top: 5),
        child: IconButton(
            icon: const Icon(Icons.calendar_month, color: AppConfig.redMain),
            onPressed: () async {
              var p = await showDatePicker(context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2023),
                  lastDate: DateTime(2030));
              if (p != null) setState(() => _selectedDate = p);
            }),
      ),
      SizedBox(
        height: 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          itemCount: 30,
          itemBuilder: (context, i) {
            DateTime d = DateTime.now().subtract(const Duration(days: 7)).add(
                Duration(days: i));
            bool isSel = DateFormat('yyyy-MM-dd').format(d) ==
                DateFormat('yyyy-MM-dd').format(_selectedDate);
            return GestureDetector(
              onTap: () => setState(() => _selectedDate = d),
              child: Container(
                width: 55,
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                decoration: BoxDecoration(
                    color: isSel ? AppConfig.redMain : Colors.grey.withOpacity(
                        0.08), borderRadius: BorderRadius.circular(12)),
                child: Column(mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(DateFormat('E').format(d),
                          style: TextStyle(color: isSel
                              ? Colors.white70
                              : Colors.grey, fontSize: 10)),
                      Text(DateFormat('d').format(d),
                          style: TextStyle(color: isSel ? Colors.white : null,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                    ]),
              ),
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        child: Text(
          "${DateFormat('yyyy-MM-dd').format(_selectedDate)} 的任务",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            // 这里的颜色会自动跟随主题（Light模式黑色，Dark模式白色）
            color: Theme
                .of(context)
                .textTheme
                .bodyLarge
                ?.color,
          ),
        ),
      ),
      Expanded(child: _buildTaskView(showModuleLabel: true)),
    ]);
  }

  // --- 添加任务弹窗 ---
  void _showAddSheet() {
    DateTime taskDate = DateTime.now();
    final realModules = modules.where((m) => m != "全部").toList();
    if (realModules.isEmpty) {
      // 弹出提示气泡
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "请先创建至少一个模块哦！\n点击右上角的“全部”创建模块",
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
      return; // 直接结束函数，不会弹出底部的 BottomSheet
    }

    String content = "";
    DateTime date = taskDate;
    TimeOfDay? time;
    String repeat = "单次";
    String target = (_currentModule == "全部")
        ? realModules.first
        : _currentModule;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) =>
          StatefulBuilder(builder: (context, setST) =>
              Padding(
                padding: EdgeInsets.only(bottom: MediaQuery
                    .of(context)
                    .viewInsets
                    .bottom, left: 25, right: 25, top: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("添加到：$target", style: const TextStyle(
                        color: AppConfig.redMain,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: "我想做...",
                        hintStyle: TextStyle(color: Colors.grey),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                                color: AppConfig.redMain, width: 0.5)),
                        focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                                color: AppConfig.redMain, width: 1.5)),
                      ),
                      onChanged: (v) => content = v,
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        // 1. 日期选择
                        _iconTextChip(
                          Icons.calendar_today,
                          DateFormat('yy-MM-dd').format(date),
                              () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (d != null) setST(() => date = d);
                          },
                        ),
                        const SizedBox(width: 12),
                        // 2. 时间选择 (根据 _timeMode 切换)
                        _iconTextChip(
                          Icons.access_time,
                          time != null
                              ? "${time!.hour.toString().padLeft(
                              2, '0')}:${time!.minute.toString().padLeft(
                              2, '0')}"
                              : "时间",
                              () async {
                            if (_timeMode == "滚动") {
                              // --- 滚轮模式 (Cupertino) ---
                              showCupertinoModalPopup(
                                context: context,
                                builder: (_) =>
                                    Container(
                                      height: 250,
                                      color: Theme
                                          .of(context)
                                          .scaffoldBackgroundColor,
                                      child: Column(
                                        children: [
                                          Container(
                                            color: Colors.grey.withOpacity(0.1),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment
                                                  .end,
                                              children: [
                                                TextButton(onPressed: () =>
                                                    Navigator.pop(context),
                                                    child: const Text("确定")),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: CupertinoDatePicker(
                                              mode: CupertinoDatePickerMode
                                                  .time,
                                              use24hFormat: true, // 开启24h
                                              initialDateTime: DateTime(
                                                  2023, 1, 1, time?.hour ?? 12,
                                                  time?.minute ?? 0),
                                              onDateTimeChanged: (DateTime dt) {
                                                setST(() =>
                                                time = TimeOfDay(hour: dt.hour,
                                                    minute: dt.minute));
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              );
                            } else {
                              // --- 时钟模式 (Material) ---
                              final t = await showTimePicker(
                                context: context,
                                initialTime: time ?? TimeOfDay.now(),
                                builder: (context, child) =>
                                    MediaQuery(
                                      data: MediaQuery.of(context).copyWith(
                                          alwaysUse24HourFormat: true), // 强制24h
                                      child: child!,
                                    ),
                              );
                              if (t != null) setST(() => time = t);
                            }
                          },
                        ),
                        const Spacer(),
                        // 3. 频率
                        DropdownButton<String>(
                          value: repeat,
                          isDense: true,
                          underline: const SizedBox(),
                          items: [
                            "单次",
                            "每天",
                            "工作日",
                            "每周",
                            "每月",
                            "每年"
                          ]
                              .map((e) =>
                              DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setST(() => repeat = v);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppConfig.redMain,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10))),
                        onPressed: () {
                          if (content
                              .trim()
                              .isEmpty) return;
                          setState(() {
                            tasks.add(Task(
                              // 补全缺失的参数
                              id: DateTime
                                  .now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              // 使用时间戳作为唯一ID
                              content: content.trim(),
                              module: target,
                              date: DateFormat('yyyy-MM-dd').format(date),
                              time: time != null ? "${time!
                                  .hour
                                  .toString()
                                  .padLeft(2, '0')}:${time!
                                  .minute
                                  .toString()
                                  .padLeft(2, '0')}" : null,
                              repeat: repeat,
                              completedDates: [],
                              // 新任务默认为未完成
                              createdAt: DateTime.now(), // 记录创建时刻
                            ));
                          });
                          _saveAllData();
                          Navigator.pop(ctx);
                        },
                        child: const Text("存入模块", style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 15),
                  ],
                ),
              )),
    );
  }

// 辅助方法：1.0 风格的图标文字按钮
  Widget _iconTextChip(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppConfig.redMain),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }


  // --- 辅助方法 ---
  Widget _chip(String l, IconData i, VoidCallback o) =>
      GestureDetector(onTap: o,
          child: Container(margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15)),
              child: Row(children: [
                Icon(i, size: 12, color: AppConfig.redMain),
                const SizedBox(width: 4),
                Text(l, style: const TextStyle(fontSize: 12))
              ])));

  List<Task> getFilteredTasks() {
    if (_currentIndex == 0) {
      return tasks.where((t) {
        // 模块过滤
        if (_currentModule != "全部" && t.module != _currentModule)
          return false;
        // 任务页不再拦截 endDate，也不拦截频率，全部返回，交给 UI 去分拣进折叠栏
        return true;
      }).toList();
    }
    // --- 2. 日历页逻辑 (Index 1)：保持原有的精准时间拦截 ---
    DateTime viewDate = _selectedDate;
    String selStr = DateFormat('yyyy-MM-dd').format(viewDate);
    int weekday = viewDate.weekday;
    DateTime pureViewDate = DateTime(
        viewDate.year, viewDate.month, viewDate.day);

    var filtered = tasks.where((t) {
      // 1. 模块过滤
      //if (_currentModule != "全部" && t.module != _currentModule) return false;

      if (t.endDate != null) {
        DateTime end = DateFormat('yyyy-MM-dd').parse(t.endDate!);
        DateTime pureEndDate = DateTime(end.year, end.month, end.day);
        // 如果查看的日期在结项日期之后，就不显示了
        if (pureViewDate.isAfter(pureEndDate)) return false;
      }
      DateTime taskCreateDate = DateFormat('yyyy-MM-dd').parse(t.date);
      DateTime pureCreateDate = DateTime(
          taskCreateDate.year, taskCreateDate.month, taskCreateDate.day);
      if (pureViewDate.isBefore(pureCreateDate)) return false;

      // 3. 频率匹配
      if (t.repeat == "单次") return t.date == selStr;
      if (t.repeat == "每天") return true;
      if (t.repeat == "每周") return taskCreateDate.weekday == weekday;
      if (t.repeat == "工作日") return weekday >= 1 && weekday <= 5;
      if (t.repeat == "每月") return taskCreateDate.day == viewDate.day;
      if (t.repeat == "每年") return taskCreateDate.month == viewDate.month &&
          taskCreateDate.day == viewDate.day;

      return false;
    }).toList();

    return filtered;
  }

  Future<TimeOfDay?> _pickTimeLogic(BuildContext ctx) async {
    if (_timeMode == "时钟")
      return await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
    TimeOfDay? picked;
    await showCupertinoModalPopup(context: ctx,
        builder: (_) =>
            Container(height: 200,
                color: Colors.white,
                child: CupertinoDatePicker(mode: CupertinoDatePickerMode.time,
                    onDateTimeChanged: (dt) =>
                    picked = TimeOfDay.fromDateTime(dt))));
    return picked;
  }

  Widget _buildSetSection(String t, List<Widget> c) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(left: 10, top: 20, bottom: 8),
            child: Text(t, style: const TextStyle(color: AppConfig.redMain,
                fontWeight: FontWeight.bold,
                fontSize: 13))),
        Card(elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15)),
            child: Column(children: c)),
      ]);

  void _showDefaultModulePicker() =>
      showModalBottomSheet(context: context,
          builder: (_) =>
              ListView(shrinkWrap: true,
                  children: modules.map((m) =>
                      ListTile(title: Text(m), onTap: () {
                        setState(() => _defaultModule = m);
                        _saveAllData();
                        Navigator.pop(context);
                      })).toList()));

  void _showTimeModePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (
          BuildContext modalContext) { // 这里的 context 命名为 modalContext 以区分全局 context
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.access_time, color: AppConfig.redMain),
              title: const Text("时钟模式"),
              trailing: _timeMode == "时钟" ? const Icon(
                  Icons.check, color: AppConfig.redMain) : null,
              onTap: () {
                setState(() => _timeMode = "时钟");
                _saveAllData();
                Navigator.pop(modalContext); // 使用当前的 modalContext
              },
            ),
            ListTile(
              leading: const Icon(Icons.unfold_more, color: AppConfig.redMain),
              title: const Text("滚动模式"),
              trailing: _timeMode == "滚动" ? const Icon(
                  Icons.check, color: AppConfig.redMain) : null,
              onTap: () {
                setState(() => _timeMode = "滚动");
                _saveAllData();
                Navigator.pop(modalContext);
              },
            ),
            const SizedBox(height: 20), // 留出一点底部空隙
          ],);
      },);
  }

  void _showNewModuleDialog() {
    String n = "";
    showDialog(
      context: context,
      builder: (c) =>
          AlertDialog(
            title: const Text("新建模块"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  autofocus: true,
                  onChanged: (v) => n = v,
                  decoration: const InputDecoration(
                    hintText: "请输入模块名称",
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: AppConfig.redMain),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "最多允许 10 个字",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text("取消", style: TextStyle(color: Colors.grey)),
              ),
              TextButton(
                onPressed: () {
                  String trimmedName = n.trim();
                  if (trimmedName.isEmpty) return;

                  if (trimmedName.length > 10) {
                    // 如果超过10个字，弹出提示气泡，不执行创建
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("模块名称太长啦，不能超过 10 个字哦！"),
                        duration: Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }

                  // 逻辑核心：创建并跳转
                  setState(() {
                    modules.add(trimmedName);
                    moduleTimes[trimmedName] =
                        DateFormat('yyyy-MM-dd').format(DateTime.now());

                    // 1. 自动切换到该新模块
                    _currentModule = trimmedName;
                    // 2. 自动跳转到“任务”主页列表 (index 0)
                    _currentIndex = 0;
                  });

                  _saveAllData();
                  Navigator.pop(c);
                },
                child: const Text("添加", style: TextStyle(
                    color: AppConfig.redMain, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
    );
  }
}