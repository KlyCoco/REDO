import tkinter as tk

FIXED_TASK_WIDTH = 600
FIXED_CARD_WIDTH = 420
ANCHOR_WIDTH_CHARS = 81

class TaskBlock(tk.Frame):
    def __init__(self, master, task_info, module_name, app_data, delete_task_callback,
                 update_completion_status_callback, sort_tasks_callback):
        super().__init__(master)#,width=FIXED_TASK_WIDTH)

        self.task_info = task_info
        self.module_name = module_name # 用于实例化，记住自己是那个模块之类的
        self.app_data = app_data

        self.text = task_info["name"] # 提取出来，作为快捷变量，便于后续调用
        self.date = task_info.get("date")
        #self.task_id = task_info.get("id")

        def get_task_id(self):
            """从引用的字典中获取最新的ID"""
            return self.task_info.get("id")

        self.delete_task_callback = delete_task_callback
        self.sort_tasks_callback = sort_tasks_callback
        self.update_completion_status_callback = update_completion_status_callback

        self.is_done = False   # 未来可扩展：完成状态
        self.is_completed = tk.BooleanVar(value=task_info.get('completed', False)) # BooleanVar，响应式变量，会随数据自动更新，进而影响展示出来的任务状态

        # 配置 TaskBlock 外部样式
        self.config(bg="#F5F5F5", highlightbackground="#C0C0C0", highlightthickness=1)

        # -------------------------------------------------------------------
        # 【核心：Grid 锚点解决方案】
        # 目的：使用 Grid 布局的特性，强制 TaskBlock 宽度 >= 400px，同时允许内容 Frame 正常 pack。

        # 1. 根 Frame (self) 启用 Grid 布局
        self.grid_rowconfigure(0, weight=1) # 针对第一行
        self.grid_columnconfigure(0, weight=1) # 针对第一列，设置权重为1，使之可以去占据母容器中的剩余空间，而不是只包裹内部内容

        # 2. 【不可见的宽度锚点 Label】
        # 使用 Label 强制 Column 0 达到所需的最小宽度 (55 个字符)
        width_anchor = tk.Label(self, width=ANCHOR_WIDTH_CHARS, bg="#F5F5F5", anchor="w")
        width_anchor.grid(row=0, column=0, sticky="w") # row=0，第一列，colunm=0，第一行，可以把grid想作表格

        # 3. 【内容 Frame】
        # 这个 Frame 包含所有可见内容，并在内部使用稳定的 pack 布局。
        content_frame = tk.Frame(self, bg="#F5F5F5")

        # 使用 sticky="nsew" 让内容 Frame 覆盖锚点，并填满 TaskBlock 的整个空间。
        content_frame.grid(row=0, column=0, sticky="nsew")

        # -------------------------------------------------------------------

        # --- 内容：在 content_frame 内部使用 pack ---

        # 1. 显示任务内容 (Task Label)
        self.task_label = tk.Label(
            content_frame,
            text=self.text, font=("微软雅黑", 12),
            bg="#F5F5F5", anchor="w", justify="left",
            wraplength=FIXED_CARD_WIDTH
        )
        self.task_label.pack(fill="x", padx=10, pady=10)

        # 2. 如果有日期，显示日期 (Date Label)
        if self.date:
            self.date_label = tk.Label(
                content_frame,
                text=f"日期: {self.date}",
                font=("微软雅黑", 10), fg="gray",
                bg="#F5F5F5", anchor="ne")
            self.date_label.pack(fill="x", padx=10, pady=5)

        # 3. --- 底部按钮区域 Frame ---
        btn_bar = tk.Frame(content_frame, bg="#F5F5F5")
        btn_bar.pack(fill="x", pady=(5, 10), padx=10)

        # 4. 按钮 (修复顺序和父容器，避免按钮消失)

        # 删除按钮 (最右侧)
        del_btn = tk.Button(
            btn_bar, text="X", bg="#F5F5F5", fg="gray",
            font=("微软雅黑", 10), relief="flat", bd=0,
            command=self.delete_task_callback)
        del_btn.pack(side="right")
        self.del_btn = del_btn

        # 完成按钮 (删除按钮左侧，有间隔)
        self.done_btn = tk.Button(
            btn_bar, text="✓ 完成",
            bg="#F5F5F5", fg="#D32F2F",
            relief="flat", bd=0,
            font=("微软雅黑", 10),
            command=self.mark_done)
        self.done_btn.pack(side="right", padx=(0, 10))

    def toggle_completion(self, is_completed):
        """当复选框状态变化时调用"""
        # 更新内部状态
        self.is_completed.set(is_completed)  # 将新的True或False写入响应式变量BooleanVar，用于更新状态，触发视觉效果。如果不使用set()，会导致BooleanVar的特殊意义丢失，失去响应功能
        # 更新数据 (回调到主界面，进行持久化)
        #self.update_completion_status_callback(self.module_name,self.task_info,is_completed)
        # 触发排序
        #self.sort_tasks_callback()
        # 视觉反馈
        if is_completed:
            self.task_label.config(fg="gray", font=("微软雅黑", 12, "overstrike"))
            # 禁用 mark_done 按钮
            self.done_btn.config(text="已完成", state="disabled", fg="gray")
        else:
            # 非完成状态
            self.task_label.config(fg="black", font=("微软雅黑", 12))
            self.done_btn.config(text="✓ 完成", state="normal", fg="#D32F2F")
        self.update_idletasks() # idle tasks空闲任务，强制使程序进行更新，不要把一些任务全部堆着等会儿再做

    # ---------------------
    # 已完成后的效果
    # ---------------------
    def mark_done(self):
        """当红色 '完成' 按钮被点击时调用"""
        # 获取当前状态并取反 (实现完成/取消的切换)
        current_status = self.is_completed.get()
        new_status = not current_status

        # 更新内部状态 (必须要有，否则排序时获取不到新状态)
        self.is_completed.set(new_status)
        self.update_completion_status_callback(self.module_name,self.task_info,new_status)
        self.sort_tasks_callback()
        # 调用核心逻辑，执行数据持久化、排序和所有视觉更新
        self.toggle_completion(new_status)