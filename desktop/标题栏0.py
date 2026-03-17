import tkinter as tk

# -----------------------------
# 阴影窗口
# -----------------------------
def apply_shadow(win, shadow_size=5, shadow_color="#000000", alpha=0.25):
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


# -----------------------------
# 红色标题栏（可重复用于所有窗口）
# -----------------------------
def create_red_titlebar(win, title_text="REDO"):
    win.overrideredirect(True)

    title_bar = tk.Frame(win, bg="#D32F2F", height=60)
    title_bar.pack(fill="x")

    # --- 拖动窗口 ---
    def start_move(e):
        win.x = e.x
        win.y = e.y

    def do_move(e):
        win.geometry(f"+{e.x_root - win.x}+{e.y_root - win.y}")

    title_bar.bind("<Button-1>", start_move)
    title_bar.bind("<B1-Motion>", do_move)

    # --- 标题 ---
    label = tk.Label(
        title_bar, text=title_text, bg="#D32F2F",
        fg="white", font=("微软雅黑", 14, "bold")
    )
    label.pack(side="left", padx=15)

    # --- 标题栏按钮函数 ---
    def top_btn(text, cmd=None):
        btn = tk.Button(
            title_bar, text=text,
            bg="#D32F2F", fg="white",
            relief="flat", bd=0,
            font=("微软雅黑", 12),
            activebackground="white",
            activeforeground="#D32F2F",
            command=cmd
        )

        def on_enter(e): btn.config(bg="white", fg="#D32F2F")
        def on_leave(e): btn.config(bg="#D32F2F", fg="white")

        btn.bind("<Enter>", on_enter)
        btn.bind("<Leave>", on_leave)
        return btn

    # 关闭按钮
    close_btn = top_btn("✕", win.destroy)
    close_btn.pack(side="right", padx=10)

    return title_bar