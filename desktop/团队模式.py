import tkinter as tk
from 标题栏0 import apply_shadow, create_red_titlebar


class Team(tk.Toplevel):
    def __init__(self, master):
        super().__init__(master)

        self.geometry("250x150+600+300")
        self.configure(bg="#F5F5F5")

        # 阴影
        apply_shadow(self)
        # 统一标题栏
        create_red_titlebar(self, "团队模式")

        # 文字
        tk.Label(
            self,
            text="敬请期待",
            bg="#F5F5F5",
            fg="black",
            font=("微软雅黑", 15, "bold")
        ).pack(pady=10)

        # 返回按钮
        tk.Button(
            self,
            text=" 返 回 ",
            bg="#D32F2F",
            fg="white",
            relief="flat",
            command=self.go_back
        ).pack(pady=10)

    # ------------------------
    # 点击「返回」按钮的函数
    # ------------------------
    def go_back(self):
        # 关闭窗口
        self.destroy()


def team(master):
    Team(master)