import tkinter as tk
from 标题栏0 import apply_shadow, create_red_titlebar


class CreateWindow(tk.Toplevel):
    def __init__(self, master, on_create_callback,app_data):
        super().__init__(master)

        self.on_create_callback = on_create_callback
        self.app_data = app_data

        self.geometry("300x180+550+300")
        self.configure(bg="#F5F5F5")

        apply_shadow(self)

        create_red_titlebar(self, "创建新模块")

        # 文字
        tk.Label(
            self,
            text="模块名称",
            bg="#F5F5F5",
            fg="#D32F2F",
            font=("微软雅黑", 12, "bold")
        ).pack(pady=5)

        # 输入框
        self.entry = tk.Entry(self, width=20)
        self.entry.pack(pady=10)
        self.entry.focus_set()

        # 创建按钮
        tk.Button(
            self,
            text=" 创 建 ",
            bg="#D32F2F",
            fg="white",
            relief="flat",
            command=self.create_module
        ).pack(pady=10)

    # ------------------------
    # 点击「创建」按钮的函数
    # ------------------------
    def create_module(self):
        name = self.entry.get().strip()
        if not name or name in self.app_data:# 检查模块名是否重复（可选）
            return  # 不执行空名称
        # 调用主界面的添加模块函数
        self.on_create_callback(name)
        # 关闭窗口
        self.destroy()


def open_create(master, callback,data):
    CreateWindow(master, callback, data)