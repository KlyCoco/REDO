from 标题栏0 import apply_shadow, create_red_titlebar

# 日历2.py
import tkinter as tk
from tkcalendar import Calendar
# ... 确保你导入了你的存储模块

# ★★★ 新增：数据转换函数
def convert_data_for_calendar(module_data):
    """将按模块分类的数据转换为按日期分类的字典"""
    calendar_data = {}
    # module_data 格式: {"模块A": [任务1, 任务2], ...}
    for module_name, tasks in module_data.items():
        for task in tasks:
            date_str = task.get("date")
            task_name = task.get("name")

            if date_str:
                if date_str not in calendar_data:
                    calendar_data[date_str] = []
                calendar_data[date_str].append(f"[{module_name}] {task_name}")
    return calendar_data

class CalendarWindow(tk.Toplevel):
    def __init__(self, master, module_data=None): # master表示当前窗口的母窗口，即a1
        super().__init__(master) # 保证子类继承母类的所有功能，将子类self初始化为一个tkinter窗口对象
        self.geometry("400x400+500+200")
        self.configure(bg="#F5F5F5")

        # 🔥 应用阴影
        apply_shadow(self)

        # 🔥 应用统一的标题栏
        create_red_titlebar(self, "日历 - REDO")

        # 任务数据
        self.calender_data = convert_data_for_calendar(module_data)

        # 文字
        tk.Label(
            self, text="选择日期查看任务",
            bg="#F5F5F5", fg="#D32F2F",
            font=("微软雅黑", 14, "bold")
        ).pack(pady=10)

        # 日历控件
        self.cal = Calendar(
            self, selectmode="day",
            date_pattern="yyyy-mm-dd", # tkcalendar库中的日期模式选择，与datetime库不同
            font=("微软雅黑", 11)
        )
        self.cal.pack(pady=10)

        tk.Button(
            self,
            text="查看任务",
            bg="#D32F2F", fg="white",
            relief="flat",
            command=self.open_day_tasks
        ).pack(pady=10)

    def open_day_tasks(self):
        date = self.cal.get_date()
        DayTaskWindow(self, date, self.calender_data.get(date, []))


class DayTaskWindow(tk.Toplevel):
    def __init__(self, master, date_str, tasks):
        super().__init__(master)
        self.geometry("350x300+525+250")
        self.configure(bg="#F5F5F5")

        apply_shadow(self)
        create_red_titlebar(self, f"{date_str} 的任务")

        box = tk.Frame(self, bg="#F5F5F5")
        box.pack(fill="both", expand=True, padx=10)

        if tasks:
            for t in tasks:
                tk.Label(
                    box, text="• " + t,
                    bg="#F5F5F5", fg="black",
                    font=("微软雅黑", 11)
                ).pack(anchor="w")
        else:
            tk.Label(box, text="今天没有任务", bg="#F5F5F5", fg="gray").pack(pady=20)


def open_calendar_window(master,data):
    CalendarWindow(master, data)