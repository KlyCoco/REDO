import tkinter as tk
from 标题栏0 import apply_shadow, create_red_titlebar


class DeleteModule(tk.Toplevel):
    def __init__(self, master,module_name,delete_callback):

        super().__init__(master)

        self.module_name = module_name
        self.delete_callback = delete_callback

        self.geometry("250x150+600+300")
        self.configure(bg="#F5F5F5")
        self.transient(master)  # 设置为模态窗口
        self.grab_set()  # 捕获焦点
        # 阴影
        apply_shadow(self)
        # 统一标题栏
        create_red_titlebar(self, f"删除{module_name}")

        # 文字
        tk.Label(
            self,
            text=f"确认该删除模块:\n【{module_name}】?",
            bg="#F5F5F5",
            fg="black",
            font=("微软雅黑", 12, "bold")
        ).pack(pady=10)

        #按钮容器
        btn_frame = tk.Frame(self, bg="#F5F5F5")
        btn_frame.pack(pady=10)

        tk.Button(
            btn_frame,
            text=" 删 除 ",
            bg="#D32F2F",
            fg="white",
            relief="flat",
            command=self.confirm_delete
        ).pack(side="left",padx=10)

        tk.Button(
            btn_frame,
            text=" 取 消 ",
            bg="gray",
            fg="white",
            relief="flat",
            command=self.go_back
        ).pack(side="left",padx=10)

    def go_back(self):
        # 关闭窗口
        self.destroy()

    def confirm_delete(self):
        self.delete_callback(self.module_name)
        self.destroy()

def delete_module(master,module_name,callback):
    DeleteModule(master,module_name,callback)