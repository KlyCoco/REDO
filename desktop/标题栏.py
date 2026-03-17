import tkinter as tk

# ==========================================================
# 阴影效果
# ==========================================================
def apply_shadow(win, shadow_size=8, shadow_color="#000000", alpha=0.25):
    shadow = tk.Toplevel(win)
    shadow.overrideredirect(True)
    shadow.attributes("-alpha", alpha)
    shadow.attributes("-disabled", True)
    shadow.configure(bg=shadow_color)

    win.shadow = shadow
    win.shadow_size = shadow_size

    def update_shadow(event=None):
        x = win.winfo_x() - shadow_size
        y = win.winfo_y() - shadow_size
        w = win.winfo_width() + shadow_size * 2
        h = win.winfo_height() + shadow_size * 2
        shadow.geometry(f"{w}x{h}+{x}+{y}")
        shadow.lower(win)

    win.bind("<Configure>", update_shadow)
    win.update_idletasks()
    update_shadow()


# ==========================================================
# 红色标题栏（可重复用于所有窗口）
# ==========================================================
def create_red_titlebar(win, title_text="REDO"):
    win.overrideredirect(True)

    # 标题栏
    title_bar = tk.Frame(win, bg="#D32F2F", height=60)
    title_bar.pack(fill="x")

    # -----------------------
    # 拖动窗口
    # -----------------------
    def start_move(e):
        win.x = e.x
        win.y = e.y

    def do_move(e):
        win.geometry(f"+{e.x_root - win.x}+{e.y_root - win.y}")

    title_bar.bind("<Button-1>", start_move)
    title_bar.bind("<B1-Motion>", do_move)

    # -----------------------
    # 标题文字
    # -----------------------
    label = tk.Label(
        title_bar, text=title_text, bg="#D32F2F", fg="white",
        font=("微软雅黑", 14, "bold")
    )
    label.pack(side="left", padx=15)

    # =======================================================
    # 所有标题栏按钮的统一创建函数
    # =======================================================
    def top_btn(text, cmd=None, width=4):
        btn = tk.Button(
            title_bar, text=text, width=width,
            bg="#D32F2F", fg="white",
            relief="flat", bd=0,
            font=("微软雅黑", 12),
            activebackground="white", activeforeground="#D32F2F",
            command=cmd
        )

        def on_enter(e):
            btn.config(bg="white", fg="#D32F2F")

        def on_leave(e):
            btn.config(bg="#D32F2F", fg="white")

        btn.bind("<Enter>", on_enter)
        btn.bind("<Leave>", on_leave)
        return btn




    # =======================================================
    # 3. 关闭按钮
    # =======================================================
    close_btn = top_btn("✕", win.destroy, width=4)
    close_btn.pack(side="right", padx=10)


    # =======================================================
    # 2. 最大化 / 还原 按钮
    # =======================================================
    win.is_maximized = False
    win.normal_geometry = None

    def toggle_max_restore():
        if win.is_maximized:
            # 还原
            win.geometry(win.normal_geometry)
            win.is_maximized = False
        else:
            # 最大化
            win.normal_geometry = win.geometry()
            sw = win.winfo_screenwidth()
            sh = win.winfo_screenheight()
            win.geometry(f"{sw}x{sh}+0+0")
            win.is_maximized = True

    max_btn = top_btn("□", toggle_max_restore, width=4)
    max_btn.pack(side="right", padx=5)

    # =======================================================
    # 1. 最小化按钮
    # =======================================================
    def minimize():
        # 必须在最小化前恢复原生窗口装饰，以确保任务栏图标出现
        win.overrideredirect(False)
        # 最小化窗口
        win.iconify()

    min_btn = top_btn("一", minimize, width=4)
    min_btn.pack(side="right", padx=5)

    def restore(event):
        # 仅当窗口从最小化状态恢复时才执行操作
        if win.wm_state() == 'normal':
            # 1. 重新应用自定义标题栏（隐藏原生边框和任务栏图标）
            win.overrideredirect(True)

            # 2. 确保阴影窗口也恢复并置于主窗口下方
            if hasattr(win, 'shadow'):
                win.shadow.deiconify()
                win.shadow.lower(win)

            # 3. 确保窗口激活并置于前台
            win.lift()

    # 将 restore 函数绑定到窗口从最小化恢复的事件
    win.bind("<Map>", restore)

    return title_bar