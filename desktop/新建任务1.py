import tkinter as tk
from tkcalendar import Calendar
from 标题栏0 import apply_shadow, create_red_titlebar

class CreateTask(tk.Toplevel):
    def __init__(self, master,on_create_task):

        super().__init__(master)
        self.on_create_task = on_create_task

        #存储用户选择的日期
        self.selected_date = None

        self.geometry("300x240+550+300")
        self.configure(bg="#F5F5F5")

        apply_shadow(self)
        create_red_titlebar(self, "创建新任务")
        # 文字
        tk.Label(self, text="任务名称", bg="#F5F5F5", fg="#D32F2F", font=("微软雅黑", 12, "bold")).pack(pady=5)

        # 输入框
        self.entry = tk.Entry(self, width=20)
        self.entry.pack(pady=10)
        self.entry.focus_set()

        #日期显示
        date_frame = tk.Frame(self, bg="#F5F5F5")
        date_frame.pack(pady=10)

        tk.Label(date_frame, text="日期：", bg="#F5F5F5", font=("微软雅黑", 12)).pack(side="left")
        self.date_label_text = tk.StringVar(value="请选择日期")
        self.date_label = tk.Label(
            date_frame,textvariable=self.date_label_text,bg="#F5F5F5",fg="gray",font=("微软雅黑", 12, "underline")
        )
        self.date_label.pack(side="left")

        self.date_label.bind("<Button-1>", lambda e: self.choose_time())

        # 创建按钮
        tk.Button(self, text=" 创 建 ", bg="#D32F2F", fg="white", relief="flat", command=self.create_task).pack(pady=10)

    def choose_time(self):
        """
        选择日期的方法，将会在此方法中创建日历，并作为弹出窗口
        """
        date_window = tk.Toplevel(self)
        date_window.geometry("400x340+500+270")
        date_window.configure(bg="#F5F5F5")
        apply_shadow(date_window)
        create_red_titlebar(date_window, "选择任务日期")

        # 创建日历控件
        cal = Calendar(date_window, selectmode="day", date_pattern="yyyy-mm-dd", font=("微软雅黑", 11))
        cal.pack(pady=10)

        # 确定按钮
        tk.Button(date_window, text="选择", bg="#D32F2F", fg="white", relief="flat",
                  command=lambda: self.set_date(cal.get_date(), date_window)).pack(pady=10)

    def set_date(self, date, window):
        """设置选中的日期，并关闭日期选择窗口"""
        self.selected_date = date
        #更新label显示选中的日期
        self.date_label_text.set(date)
        #更新label的颜色
        self.date_label.config(fg="#333333", font=("微软雅黑", 12))

        window.destroy()  # 关闭日期选择窗口

    def create_task(self):
        name = self.entry.get().strip()
        # 如果没有任务名称，直接返回
        if not name:
            return
        # 如果没有选择日期，设置为 "未选择日期"
        date = self.selected_date
        # 调用主界面的添加任务函数
        self.on_create_task(name, date)
        # 关闭创建任务窗口
        self.destroy()

def open_create_task(master, callback):
    """打开创建任务窗口"""
    CreateTask(master, callback)