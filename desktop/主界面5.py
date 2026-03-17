import tkinter as tk
from 标题栏 import apply_shadow, create_red_titlebar

import 存

data = 存.load_data()

from datetime import datetime #标准库
#获取系统本地日期
def get_today_local():
    """返回当前系统时间下的本地日期，格式为 YYYY-MM-DD。"""
    now_local = datetime.now() #获取当前系统时间
    return now_local.strftime("%Y-%m-%d") #strftime, str表示string，把时间格式化为人类可以理解的形式
                                          #YYYY：%Y，YY：%y，MM：%m， DD：%d，分钟：%M。%D=%m/%d/%y（%D被规定为/类型，使用strftime要用-分隔）

# ==========================================================
# 主窗口（统一用 create_red_titlebar + apply_shadow）
# ==========================================================
a1 = tk.Tk()
apply_shadow(a1)
create_red_titlebar(a1, "REDO 锐度")

a1.geometry("875x600+250+150")
a1.minsize(500, 400)
a1.config(bg="white")


# ==========================================================
# 主区域：左侧菜单栏 + 右侧内容区
# ==========================================================
main_area = tk.Frame(a1, bg="white") #创建一个frame，框架，不同框架下课分开进行布局管理（pack，grid，place），使之不会互相干扰
main_area.pack(fill="both", expand=True)
#fill是填充，x水平y垂直，both包括xy；expand是组件空间延申，True即允许内部空间随外部变化而变化。

left_menu_container = tk.Frame(main_area, width=200, bg="#F5F5F5")
left_menu_container.pack(side="left", fill="y")
left_menu_container.pack_propagate(False) # 阻止内部组件挤压容器宽度，禁止容器大小变化

"""创建滚动条"""
canvas = tk.Canvas(left_menu_container, bg="#F5F5F5", highlightthickness=0)
v_scrollbar = tk.Scrollbar(left_menu_container, orient="vertical", command=canvas.yview)
#orient规定滚动条方向，command绑定canvas垂直视图，y垂直

v_scrollbar.pack(side="right", fill="y")
canvas.pack(side="left", fill="both", expand=True)
canvas.configure(yscrollcommand=v_scrollbar.set) #完成双向连接，将视图变化与滚动条位置绑定

left_menu_inner = tk.Frame(canvas, bg="#F5F5F5") #创建实际的菜单容器，包含菜单的所有按钮、内容
canvas_window_id=canvas.create_window((0, 0), window=left_menu_inner, anchor="nw", width=200)
#将frame嵌入canvas中，canvas_window允许嵌入tkinter的任何部件，00表示嵌入位置，nw保证内容从坐上开始，window=后面接嵌入内容
#从此时开始，将嵌入的left_menu_inner视作canvas特殊处理对象item

def on_left_menu_configure(event): #定义一个事件处理函数，这个函数将在left_menu变化时被调用
    canvas.itemconfig(canvas_window_id, width=canvas.winfo_width())
    #修改item，id是item在canvas里面的唯一id，canvas.winfo_width()用于查询当前canvas部件的宽度，用width使宽度统一
    canvas.configure(scrollregion=canvas.bbox("all"))
    #canvas.bbox("all")获取left_menu的所有内容，主要是总边界框，scrollregion表示超出这个高度再开始滚动

left_menu_inner.bind("<Configure>", lambda e: on_left_menu_configure(e))
# 触发Configure高度变化事件，用于执行canvas.configure(scrollregion=canvas.bbox("all"))
canvas.bind("<Configure>", lambda e: on_left_menu_configure(e))
# 触发Configure高度变化事件，用于执行canvas.itemconfig(canvas_window_id, width=canvas.winfo_width())
# lambda用于满足tkinter回调函数要求，表示将e这个事件传递给on_left_menu_configure

left_menu = left_menu_inner #别名，简洁


content_area = tk.Frame(main_area, bg="white")
content_area.pack(side="right", fill="both", expand=True)
#创建字典，用于存储
module_frames = {} #用于存储程序中所有不同的主视图区域（任务卡片区域），即绑定模块名称与任务
module_buttons = {} #用于存储模块名称与对应模块按钮

# ==========================================================
# 高亮模块按钮
# ==========================================================
def highlight_module_button(name):
    for btn_name, btn in module_buttons.items(): #items()表示每次抽取字典中的一组键值对来比较，会全部抽取完
    # btn_name用于比较，btn用于进行以下操作
        if btn_name == name:
            btn.config(bg="white", fg="#D32F2F")
        else:
            btn.config(bg="#F5F5F5", fg="black")

# ==========================================================
# 切换模块
# ==========================================================
current_module = None # 初始化，提前创建一个重要变量，后续再进行赋值，可提醒读代码的人这个变量比较重要，同时避免未定义先使用导致的报错
def show_module(name):
    global current_module
    current_module = name  # 保存对这个变量的更改

    module_frames[name].tkraise() # 将对应模块界面提升到最顶层
    highlight_module_button(name)

    # 把圆形添加按钮放到最上层
    try:# raise底层提权，把按钮的层级提升
        a1.tk.call('raise', add_task_btn._w)
    except Exception:
        # 兜底：如果上面失败（极少见），就用lift把按钮提到最顶层，不如raise稳定
        add_task_btn.lift()

from 删除模块提示 import delete_module
def execute_module_deletion(module_name):
    """执行删除任务的存储和UI操作"""
    global current_module

    if module_name in data:
        #存储层删除
        存.delete_module(data, module_name)
        #界面层删除
        module_buttons[module_name].parent_frame.destroy()  # 销毁按钮母容器
        module_frames[module_name].destroy()  # 销毁右侧内容区
        del module_buttons[module_name]
        del module_frames[module_name]
        #切换模块
        if module_name == current_module:
            if module_frames:
                # 切换到第一个模块
                first_module = next(iter(module_frames))
                show_module(first_module)
                current_module = first_module
            else:#全部被删光
                current_module = None
        print(f"模块 '{module_name}' 已成功删除。")

def delete_module_handler(module_name):
    """打开删除确认提示框"""
    delete_module(a1, module_name, execute_module_deletion)

# ==========================================================
# 添加模块（左侧按钮 + 右侧页面）
# ==========================================================
def add_module(name):
    #用frame包装按钮和图标
    parent_frame = tk.Frame(left_menu, bg="#F5F5F5", height=35)
    parent_frame.pack(fill="x", pady=1)
    parent_frame.pack_propagate(False)

    # 删除按钮
    del_btn = tk.Button(
        parent_frame, text="X",
        bg="#F5F5F5",
        fg="gray", font=("微软雅黑", 10), relief="flat", bd=0,#bd是边框宽度，为0即无边框
        command=lambda n=name: delete_module_handler(n) # 用lambda传递name给delete这个自定义函数，并且调用delete这个函数
    )
    del_btn.pack(side="right", padx=5) # 与左右两边的东西间隔5个像素

    # 左侧按钮
    btn = tk.Button(
        parent_frame, text=name,
        bg="#F5F5F5", fg="black",
        font=("微软雅黑", 12),
        relief="flat", anchor="w", padx=20,
        command=lambda n=name: show_module(n))
    btn.pack(fill="x", expand=True)
    module_buttons[name] = btn # 把新创建的模块名字与相应按钮对应为键值对，存储起来
    module_buttons[name].parent_frame = parent_frame # 动态添加定义一个容器，便于后续删除

    # 右侧页面（独立 frame）
    frame = tk.Frame(content_area, bg="white")
    frame.place(relwidth=1, relheight=1)
    module_frames[name] = frame

    #滚动区域：canvas + scrollbar
    #创建canvas
    canvas=tk.Canvas(frame, bg="white",highlightthickness=0)
    v_scrollbar = tk.Scrollbar(frame, orient="vertical", command=canvas.yview)
    #放置Scrollbar 和 Canvas
    v_scrollbar.pack(side="right", fill="y")
    canvas.pack(side="left", fill="both", expand=True)
    canvas.configure(yscrollcommand=v_scrollbar.set)
    #创建内部 Frame 来容纳任务卡片
    inner_frame = tk.Frame(canvas, bg="white")
    canvas.create_window((0, 0), window=inner_frame, anchor="nw")
    #配置滚动区域的函数
    def on_frame_configure(event):
        #每次 inner_frame 内容变化时，更新 Canvas 的滚动区域
        canvas.configure(scrollregion=canvas.bbox("all"))

    inner_frame.bind("<Configure>", on_frame_configure)

    #鼠标绑定
    def bind_mouse_wheel(event):
        """处理鼠标滚轮事件，实现滚动"""
        # Tkinter/Windows 使用 delta 来表示滚动的量
        if event.num == 5 or event.delta == -120:  # 向下滚动，两个都是表示鼠标向下滚动的标准值，不过适用系统不同
            canvas.yview_scroll(1, "unit") # 向下滚动一个单位，canvas视图向上滚动一单位，unit表示单位，相当于一行文本的高度
        elif event.num == 4 or event.delta == 120:  # 向上滚动
            canvas.yview_scroll(-1, "unit")

    # 【绑定到 Canvas 本身】
    canvas.bind('<MouseWheel>', bind_mouse_wheel) # Windows和macos系统鼠标滚动绑定
    canvas.bind('<Button-4>', bind_mouse_wheel) # 鼠标滚轮向上滚动时被当作鼠标按钮4击发，主要用于Linux和X11系统
    canvas.bind('<Button-5>', bind_mouse_wheel) # 鼠标滚轮向下滚动时被当作鼠标按钮5击发，主要用于Linux和X11系统

    # 【绑定到 inner_frame】：确保在任务卡片之间的空白处也能滚动
    inner_frame.bind('<MouseWheel>', bind_mouse_wheel)
    inner_frame.bind('<Button-4>', bind_mouse_wheel)
    inner_frame.bind('<Button-5>', bind_mouse_wheel)

    # 记录 inner_frame，以便后续 add_task 使用
    frame.inner_frame = inner_frame

    if name not in data:
        存.add_module(data, name)

    #切换到新模块
    show_module(name)

    # 任务卡片
    if name in data:
        # 使用 list() 复制，避免在迭代时修改列表
        for task_info in list(data[name]): # 创建短时只读备份，防止用户在数据加载（迭代循环）时进行操作，导致循环崩溃，确保循环的完整性和程序的稳定性
            task = add_task(inner_frame, task_info)  # 传入 inner_frame

    return frame

# ==========================================================
# 固定的圆形添加任务按钮（放在 main_area，不在 content_area）
# ==========================================================
from 新建任务1 import open_create_task
def create_fixed_add_button():
    c = tk.Canvas(content_area, width=50, height=50, bg="white", highlightthickness=0)

    #使用绝对定位到右下角
    c.place(relx=1.0, rely=1.0, anchor="se",x=-20,y=-10)

    r = 20
    c.create_oval(5, 5, 5+2*r, 5+2*r, fill="#D32F2F", outline="") # 前面四个是绘画坐标，圆在矩形画布内5像素的位置，outline是边框颜色，空缺则无边框
    c.create_line(25, 13, 25, 38, width=3, fill="white")
    c.create_line(13, 25, 38, 25, width=3, fill="white")

    def on_click(event):
        # 当前模块的 frame
        frame_parent = module_frames[current_module]
        inner_frame = frame_parent.inner_frame #使用保存的 inner_frame

        # 把add_task封装成正确的回调
        def callback(task_name, task_date):
            if not task_date:
                final_date = get_today_local()  # 调用获取今日日期的函数
            else:
                final_date = task_date
            task_info = {"name": task_name, "date": final_date}  # 使用最终日期
            add_task(inner_frame, task_info)

            # 调用存储模块新增任务
            if 存.add_task(data, current_module, task_info):
                print("新增任务成功，刷新界面")
                sort_tasks_in_module(current_module)
            else:
                print("任务添加失败，模块不存在")

        open_create_task(a1,callback)

    c.bind("<Button-1>", on_click) # button-1指鼠标左键点击
    return c

# ★★★ 关键：提前创建按钮（让 show_module 能找到） ★★★
add_task_btn = create_fixed_add_button()

from 删除任务提示 import delete_task
def delete_task_handler(task_block, current_module, task_info):
    """打开删除确认提示框"""
    def execute_deletion():
        # 从 task_info 字典中取出 ID 字符串
        task_id_to_delete = task_info.get("id")

        if task_id_to_delete:  # 确保 ID 存在
            # 删除内存中的数据 (现在传入的是正确的 ID 字符串)
            存.delete_task(data, current_module, task_id_to_delete)
        task_block.destroy()

    delete_task(a1, task_info['name'], execute_deletion)

from 任务方块 import TaskBlock
def add_task(to_frame, task_info):
    if 'completed' not in task_info: # 读取卡片完成状态
        task_info['completed'] = False # 给有“completed”标识的数据增加键值对{'completed': False}

    def task_delete_command():
        delete_task_handler(task, current_module, task_info)

    task_update_status_command = lambda module,info,status : update_task_status(module, info, status)
    # 通过lambda传递module,info,status给update_task_status，此时这三个变量还没有明确定义，也无法立刻使用，所以不能直接调用，但是可以用lambda提前回调，等真正有了定义再去调用

    def delayed_sort_command():
        # 使用 a1.after 调度排序函数，延迟 500 毫秒
        # lambda: sort_tasks_in_module(current_module) 是实际执行的排序操作
        a1.after(500, lambda: sort_tasks_in_module(current_module))

    task_sort_command = delayed_sort_command  # 将 TaskBlock 的回调指向延迟函数

    task = TaskBlock(to_frame, task_info=task_info, module_name=current_module,
                     app_data=data, delete_task_callback=task_delete_command,
                     update_completion_status_callback=task_update_status_command,
                     sort_tasks_callback=task_sort_command)
    task.toggle_completion(task_info['completed'])  # 调用一次，设置初始的删除线
    #task.is_completed.set(task_info['completed'])
    #task.toggle_completion()
    task.pack(fill="x", padx=20, pady=10)
    return task

def update_task_status(module_name,task_info, is_completed):
    """持久化任务的完成状态"""
    #更新存储中的data结构
    task_info['completed'] = is_completed
    #写入文件
    存.save_data(data)

def sort_tasks_in_module(module_name):
    """
    根据任务的完成状态对当前模块的任务进行排序：
    未完成 (False) 优先于 已完成 (True)
    """
    #获取 inner_frame (卡片的父容器)
    if module_name not in module_frames:
        return
    frame_parent = module_frames[module_name]
    inner_frame = frame_parent.inner_frame

    # 获取 inner_frame 中所有的子组件
    all_widgets = inner_frame.winfo_children()

    task_blocks = [
        w for w in all_widgets # 列表推导式遍历，依次筛查每一个子控件w
        if hasattr(w, 'is_completed')] # 选出具有is_completed特性的子控件，而只有任务卡片具有此属性
    #使用 sorted() 对 TaskBlock 列表进行排序
    # 关键：我们按 is_completed.get() 排序，False < True，所以未完成的排在前面
    sorted_tasks = sorted(
        task_blocks,
        key=lambda tb: tb.is_completed.get()) # tb是Tkinter 的 BooleanVar，使用get会获取一个布尔值，布尔值又可转化为0、1，因此默认升序排列，可以做到
    # 重新 pack 排序后的卡片
    for task_block in sorted_tasks:
        # 使用 lift() 提升组件到 pack 列表的末尾，并保持 pack 属性
        task_block.lift()
        # 或者更简单粗暴的方式：
        # task_block.pack_forget()
        # task_block.pack(fill="x", padx=20, pady=10) # 重新 pack
        # 我们使用 lift() 和 raise_above_all 组合（更适用于复杂的 pack/grid 布局）
        # 简单来说，只需要重新 pack 即可：
        task_block.pack_forget()
        task_block.pack(fill="x", padx=20, pady=10)
    # 确保 inner_frame 重新配置，更新滚动条
    inner_frame.event_generate('<Configure>') # e_gen用于模拟事件发生，<c>则是标准事件类型。这一行用于强制触发事件，使滚动条得以与内容匹配

# ==========================================================
# 导入并绑定外部窗口（你的文件名保持不变）
# ==========================================================
from 日历2 import open_calendar_window
from 新建模块 import open_create

# ==========================================================
# 标题栏右上角按钮（用 create_red_titlebar 已有的标题栏 widget）
# 我们从主窗口 children 中取出标题栏 Frame（create_red_titlebar 创建后是第一个 child）
# ==========================================================
# 找到刚才 create_red_titlebar 创建的标题栏（pack 到顶端），它应该是第一个 child
# 我们用 safer 方法检测 children 中的第一个 frame 是标题栏（背景色判断）
_titlebar_widget = None # 用于存放找到的标题栏控件
for child_name, child in a1.children.items(): # a1.children包含a1的所有顶层子控件，遍历查找
    w = a1.children[child_name]
    try:
        if isinstance(w, tk.Frame) and w.cget("bg") == "#D32F2F": #i用于选出是frame的子控件，cget用于选出背景是背景是红色的子控件
        # 找到背景色是红色的，即标题栏
            _titlebar_widget = w
            break
    except Exception:
        continue

title_bar = _titlebar_widget if _titlebar_widget is not None else a1


def top_btn(parent, text, cmd=None):
    normal_bg = "#D32F2F"
    hover_bg = "white"
    normal_fg = "white"
    hover_fg = "#D32F2F"

    btn = tk.Button(
        parent, text=text, bg=normal_bg, fg=normal_fg,
        font=("微软雅黑", 12),
        relief="flat", bd=0, highlightthickness=0,
        activebackground=hover_bg, activeforeground=hover_fg,
        command=cmd # 与变量cmd绑定，cmd在后续按钮创建中被赋值为按钮对应自定义函数，便于调用
    )

    def on_enter(e): btn.config(bg=hover_bg, fg=hover_fg)
    def on_leave(e): btn.config(bg=normal_bg, fg=normal_fg)

    btn.bind("<Enter>", on_enter) # 鼠标悬停效果
    btn.bind("<Leave>", on_leave)
    return btn


# 绑定标题栏按钮（右侧）
def open_calendar():
    open_calendar_window(a1,data)


def create_module_popup():
    # 传入 add_module 函数作为回调，让子窗口把新模块名传回主界面
    open_create(a1, add_module, data)

from 团队模式 import team
def open_team_mode():
    team(a1)  # 你可以在团队模式模块内实现窗口类

# 创建并 pack 三个按钮（注意：关闭按钮已经由 create_red_titlebar 做过，不重复）
calendar_btn = top_btn(title_bar, "📅日历", open_calendar)
calendar_btn.pack(side="right", padx=10)

team_btn = top_btn(title_bar, "👥团队模式", open_team_mode)
team_btn.pack(side="right", padx=10)

add_btn = top_btn(title_bar, "+新模块", create_module_popup)
add_btn.pack(side="right", padx=10)


# ==========================================================
# 初始化：添加示例模块与示例任务
# ==========================================================
#遍历 data 字典，为每个模块创建 UI
for module_name in data.keys():
    add_module(module_name)

left_menu_inner.update_idletasks() # 强制所有按钮进行布局计算，完成布局
on_left_menu_configure(None) # 调用函数更新滚动区域，手动设置canvas，使之与滚动区域大小适应

#确保至少有一个模块被选中展示
if "今日任务" in module_frames:#优先显示
    show_module("今日任务")
elif module_frames:
    first_module = next(iter(module_frames))
    show_module(first_module)
# 如果 data 为空，module_frames 也是空的，应用会显示一个空白页面。

# 定义强制同步 Canvas 内部窗口的宽度和滚动区域
def force_resize(canvas_obj, window_id):
    canvas_obj.update_idletasks()  # 强制更新 UI
    canvas_obj.itemconfig(window_id, width=canvas_obj.winfo_width()) # 设置内部 Frame 的宽度等于 Canvas 的当前宽度
    canvas_obj.configure(scrollregion=canvas_obj.bbox("all")) # 重新计算滚动区域

# 强制执行一次同步
force_resize(canvas, canvas_window_id)

a1.mainloop()