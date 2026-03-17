import json # 用于存储和保存
import os # 用于检索，查看文件，设置目录
import uuid # 用于生成唯一id

DATA_FILE = "task_data.json"

# 读取数据，返回字典格式
def load_data():
    if not os.path.exists(DATA_FILE): # 若数据为空，则提供一个空数据，with不执行
        return {}
    with open(DATA_FILE, "r", encoding="utf-8") as f:
        # 将打开的文件赋值给f，即数据不为空，提供原有数据，便于界面显示，with特色可以保证无论有没有正确执行，文件都会被关闭
        return json.load(f) # 将json形式的数据返回成python字典形式

# 保存数据到文件
def save_data(data):
    with open(DATA_FILE, "w", encoding="utf-8") as f: # 每次清空原文件，重写一遍
        json.dump(data, f, ensure_ascii=False, indent=4) # 将数据序列化后写入，e_a保证中文可读性，i使排版美观，提高可读性

# 添加模块名，返回True表示成功，False表示已经存在
def add_module(data, module_name):
    if module_name not in data:
        data[module_name] = [] # 通过列表存储任务，再放进字典作为值与模块名对应，{data} = { {"模块名 1": [任务 1, 任务 2, ...]}, {"模块名 2": [任务 A, 任务 B, ...]} }
        save_data(data)
        return True
    return False

# 删除模块，返回True表示成功，False表示模块不存在
def delete_module(data, module_name):
    if module_name in data:
        del data[module_name]
        save_data(data)
        return True
    return False

# 添加任务，生存唯一id存入任务字典
def add_task(data, module_name, task_info):
    if module_name in data:
        if "id" not in task_info:
            task_info["id"] = str(uuid.uuid4()) # 生成唯一id
        data[module_name].append(task_info) # 赋值给task_info的id键
        save_data(data)
        return True
    return False

# 删除任务
def delete_task(data, module_name, task_id):
    if module_name in data:
        tasks = data[module_name]
        for i, task in enumerate(tasks): # 接受tasks，并转换成包含索引和元素的元组，i是索引
            if task.get("id") == task_id: # 检索出id对应的任务，进行删除
                del tasks[i]
                save_data(data)
                return True
    return False