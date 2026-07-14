# B4模块 README

> 说明：本模块为 B4 模块，负责使用 mock 或本地 LLM 生成标准 AIMessage，不执行工具。

---

## 1. 模块概述

### 1.1 模块名称

`B4 - LLM 消息生成模块`

### 1.2 模块说明

本模块是 AI Agent 系统中的核心决策模块，负责根据对话历史和工具定义生成 AI 响应（AIMessage）。主要功能包括：

1. **工具调用决策**：根据用户意图和工具定义，决定是否调用工具以及调用哪些工具
2. **最终回答生成**：在收到工具执行结果后，生成总结回答
3. **错误处理**：处理工具调用失败的情况，重新决策或给出错误提示

```text
输入：对话消息列表（含用户消息、工具结果）+ 工具定义
输出：标准 AIMessage（含工具调用或最终回答）

本模块是 Agent 系统的"大脑"，决定下一步行动：
- 初始对话 → 生成工具调用
- 收到工具结果 → 生成最终回答
- 工具调用失败 → 重新调用或报错
```

### 1.3 完成情况概览

| 类型 | 完成情况 |
|---|---|
| 基础要求 | ✅ 全部完成 |
| 进阶要求 | ✅ 全部完成（native_tool、Plan-and-Execute、多模型切换、外部API） |
| 可独立运行的演示 | ✅ 提供独立演示命令 |
| 与团队系统集成情况 | ✅ 通过 B1 调用 |

---

## 2. 环境、模型与数据依赖

### 2.1 运行环境

| 项目 | 要求 |
|---|---|
| Python 版本 | `3.10+` |
| 必要依赖 | `transformers`, `torch`, `pyyaml`, `openai`（可选） |
| 是否需要模型 | `需要`（本地模型或 API） |
| 是否需要 GPU | `建议`（加速本地模型推理） |
| 是否需要外部数据集 | `不需要` |

### 2.2 模型依赖

| 模型 | 来源 | 项目内相对路径 | 用途 |
|---|---|---|---|
| `Qwen3.5-4B` | 本地下载 | `/home/lw/my_agent/Qwen3.5-4B` | 核心推理模型 |

### 2.3 数据集或样例数据依赖

| 数据或文件 | 来源 | 项目内相对路径 | 用途 |
|---|---|---|---|
| `messages_no_tool.json` | 项目自带 | `data/messages/messages_no_tool.json` | 初始消息样例 |
| `messages_with_tool.json` | 项目自带 | `data/messages/messages_with_tool.json` | 含工具结果消息样例 |
| `messages_with_error_tool.json` | 项目自带 | `data/messages/messages_with_error_tool.json` | 工具调用失败消息样例 |
| `tools_schema_basic.json` | 项目自带 | `data/messages/tools_schema_basic.json` | 工具定义样例 |

### 2.4 安装步骤

```bash
cd /home/lw/my_agent/agent
source /home/lw/miniconda3/etc/profile.d/conda.sh && conda activate lw_env
pip install transformers torch pyyaml openai
```

---

## 3. 文件结构与接口边界

### 3.1 文件结构

```text
agent/
├── code/
│   └── b4_local_agent_llm.py        # B4 核心代码：消息生成、模型调用、输出解析
├── configs/
│   └── model.yaml                    # 模型配置文件（本地模型 + 外部 API）
├── data/messages/
│   ├── messages_no_tool.json         # 初始消息输入样例
│   ├── messages_with_tool.json       # 含工具结果消息输入样例
│   ├── messages_with_error_tool.json # 工具调用失败消息输入样例
│   └── tools_schema_basic.json       # 工具定义
├── outputs/B4_llm/                   # 输出目录
│   └── <case>/
│       ├── ai_message.json           # 规范化 AIMessage 输出
│       ├── raw_model_output.json     # 原始模型输出
│       └── llm_run_log.jsonl         # 运行日志
```

### 3.2 接口边界

| 类型 | 来源 / 去向 | 数据格式 | 说明 |
|---|---|---|---|
| 输入 | B1 模块或独立运行 | `list[dict]`（消息列表） | 包含用户消息、工具结果等 |
| 输入 | B1 模块或独立运行 | `list[dict]`（工具定义） | OpenAI 格式的工具说明 |
| 输入 | 命令行参数 | `str`（配置路径） | 模型配置文件路径 |
| 输出 | 保存到文件或返回给 B1 | `dict`（AIMessage） | 包含 content 和 tool_calls |
| 输出 | 保存到文件 | `dict`（原始输出） | 包含模型原始文本、解析状态等 |

---

## 4. 基础要求实现与演示

### 4.1 基础功能说明

基础版本实现了以下核心功能：

1. **mock 模式**：不调用真实模型，直接返回预设的工具调用或总结，用于调试
2. **prompt_json 模式**：调用真实本地模型，通过提示词引导模型输出工具调用
3. **支持单轮多工具调用**：模型可在一次响应中调用多个工具
4. **支持工具执行结果处理**：收到工具结果后生成最终回答
5. **支持工具调用失败处理**：处理工具调用失败的情况

### 4.2 基础功能实现路径

| 文件 / 函数 / 脚本 | 作用 |
|---|---|
| `generate_ai_message()` | 主入口函数，根据模式分发到不同处理逻辑 |
| `_mock_generate()` | mock 模式：返回预设的工具调用或总结 |
| `_prompt_json_generate()` | prompt_json 模式：调用真实模型生成响应 |
| `_parse_model_output()` | 解析模型输出，支持 JSON、XML、纯文本等格式 |
| `_build_prompt_messages()` | 构建提示词，注入工具调用格式指令 |

**核心流程**：

```text
输入消息 + 工具定义
        │
        ▼
构建提示词（注入工具调用格式）
        │
        ▼
调用模型生成输出
        │
        ▼
解析模型输出（JSON / XML / 纯文本）
        │
        ▼
返回标准 AIMessage
```

### 4.3 基础功能输入格式与样例

| 字段 / 输入文件 | 类型 / 格式 | 是否必需 | 说明 |
|---|---|---|---|
| `--model_config` | `str` | 是 | 模型配置文件路径 |
| `--messages` | `str` | 是 | 消息输入文件路径（JSON格式） |
| `--tools_schema` | `str` | 是 | 工具定义文件路径（JSON格式） |
| `--mode` | `str` | 是 | 运行模式：mock / prompt_json / plan_execute |
| `--outdir` | `str` | 是 | 输出目录路径 |

**样例输入**：

| 样例文件 | 用途 |
|---|---|
| `data/messages/messages_no_tool.json` | 验证初始消息场景：生成工具调用 |
| `data/messages/messages_with_tool.json` | 验证工具结果场景：生成最终回答 |
| `data/messages/messages_with_error_tool.json` | 验证错误处理场景：处理工具调用失败 |

### 4.4 基础功能演示命令

```bash
cd /home/lw/my_agent/agent
source /home/lw/miniconda3/etc/profile.d/conda.sh && conda activate lw_env

# B4单独演示1：接收初始messages，生成包含tool_calls的AIMessage
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_no_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/B4_llm/no_tool_real

# B4单独演示2：接收已包含ToolMessage的messages，生成最终回答的AIMessage
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_with_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/B4_llm/with_tool_real

# B4单独演示3：工具调用失败后的模型回答
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_with_error_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/B4_llm/error_tool_real
```

**观察点**：

- 每条命令运行后，输出目录下会生成 `ai_message.json`、`raw_model_output.json`、`llm_run_log.jsonl`
- `no_tool_real` 场景应生成工具调用（`tool_calls` 不为空）
- `with_tool_real` 场景应生成最终回答（`content` 不为空，`tool_calls` 为空）
- `error_tool_real` 场景应重新调用工具或给出错误提示

### 4.5 基础功能输出格式

| 输出文件 / 返回字段 | 格式 | 说明 |
|---|---|---|
| `ai_message.json` | `JSON` | 规范化的 AIMessage，包含 `role`、`content`、`tool_calls` |
| `raw_model_output.json` | `JSON` | 原始模型输出、解析候选、模式、状态等 |
| `llm_run_log.jsonl` | `JSONL` | 运行日志，包含时间戳、状态、输出路径等 |

**`ai_message.json` 格式示例**：

```json
{
  "role": "assistant",
  "content": "",
  "tool_calls": [
    {
      "id": "call_001",
      "name": "file_reader",
      "args": {"path": "docs/agent_intro.txt"}
    }
  ]
}
```
### 4.6 基础功能结果截图

基础功能独立运行截图与关键输出文件截图。

生成文件目录截图：
![生成文件目录截图](docs/images/screenshot_20260714_133417.png)
error_tool_real截图：
![error_tool_real截图](docs/images/screenshot_20260714_134537.png)
with_tool_real截图：
![with_tool_real截图](docs/images/screenshot_20260714_135138.png)
no_tool_real截图：
![no_tool_real截图](docs/images/screenshot_20260714_135427.png)
with_tool_plan截图：
![with_tool_plan截图](docs/images/screenshot_20260714_135139.png)
no_tool_plan截图：
![no_tool_plan截图](docs/images/screenshot_20260714_135647.png)
error_tool_native截图：
![error_tool_native截图](docs/images/screenshot_20260714_135793.png)
with_tool_native截图：
![with_tool_native截图](docs/images/screenshot_20260714_136024.png)
no_tool_native截图：
![no_tool_native截图](docs/images/screenshot_20260714_136351.png)
model_qwen3.5_4b截图：
![model_qwen3.5_4b截图](docs/images/screenshot_20260714_136357.png)

---

## 5. 进阶要求实现与演示

### 5.1 选择的进阶要求

| 进阶要求 | 是否完成 | 对应文件 / 函数 | 简要说明 |
|---|---|---|---|
| `native_tool 原生工具调用` | ✅ 是 | `_prompt_json_generate()` | 通过模型原生参数传递工具定义，而非提示词注入 |
| `Plan-and-Execute 规划执行模式` | ✅ 是 | `_plan_execute_generate()` | 先生成工具执行计划，再执行工具 |
| `多模型切换` | ✅ 是 | `_get_model_config_by_name()` | 支持配置多个模型，通过参数切换 |
| `外部 API 支持（DeepSeek）` | ✅ 是 | `_openai_generate()` | 支持调用外部 API，如 DeepSeek |

### 5.2 进阶功能 1：`native_tool 原生工具调用`

#### 功能说明

基础版本通过在提示词中注入格式指令引导模型输出工具调用，而 `native_tool` 模式通过模型原生参数传递工具定义。这种方式：
- 减少提示词长度，节省 token
- 提高模型输出格式的正确性
- 利用模型内置的工具调用能力

#### 实现路径

| 文件 / 函数 / 脚本 | 作用 |
|---|---|
| `_prompt_json_generate()` | 根据配置选择工具调用方式 |
| `_parse_qwen_xml_tool_call()` | 解析 Qwen 模型的 XML 格式工具调用 |

**流程**：

```text
配置：tool_calling.mode = "native_tool"
        │
        ▼
构建消息（不注入格式指令）
        │
        ▼
转换工具定义（OpenAI 格式 → Qwen 格式）
        │
        ▼
通过 tokenizer.apply_chat_template(tools=qwen_tools) 传递工具
        │
        ▼
模型输出 XML 格式工具调用
        │
        ▼
解析 XML → 标准 AIMessage
```

#### 输入格式与样例

| 字段 / 输入文件 / 配置项 | 类型 / 格式 | 是否必需 | 说明 |
|---|---|---|---|
| `model.yaml` | `YAML` | 是 | `tool_calling.mode = native_tool` |

#### 演示命令

```bash
# 修改配置文件为 native_tool 模式后运行
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_no_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/B4_llm/no_tool_native
```

#### 输出格式

| 输出文件 / 返回字段 | 格式 | 说明 |
|---|---|---|
| `ai_message.json` | `JSON` | 同基础功能，工具调用参数正确提取 |

### 5.3 进阶功能 2：`Plan-and-Execute 规划执行模式`

#### 功能说明

传统模式下模型直接决定调用什么工具，而 `plan_execute` 模式先分析任务、制定执行计划，再执行工具。这种方式特别适合复杂任务：
- 多步骤任务：先规划再执行
- 需要探索的任务：先制定路线图
- 减少错误：先思考再行动

#### 实现路径

| 文件 / 函数 / 脚本 | 作用 |
|---|---|
| `_plan_execute_generate()` | 核心规划执行逻辑 |
| `_parse_model_output()` | 解析规划结果 |

**流程**：

```text
初始消息（无工具结果）
        │
        ▼
追加规划指令："请制定执行计划..."
        │
        ▼
模型生成工具调用计划（JSON/XML）
        │
        ▼
返回计划（phase="planning"）
        │
        ▼
执行器按计划执行工具
        │
        ▼
收到工具结果后，直接总结（phase="summarize"）
```

#### 输入格式与样例

| 字段 / 输入文件 / 配置项 | 类型 / 格式 | 是否必需 | 说明 |
|---|---|---|---|
| `--mode` | `str` | 是 | `plan_execute` |

#### 演示命令

```bash
# 规划阶段：生成工具执行计划
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_no_tool.json --tools_schema data/messages/tools_schema_basic.json --mode plan_execute --outdir outputs/B4_llm/no_tool_plan

# 总结阶段：收到工具结果后生成最终回答
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_with_tool.json --tools_schema data/messages/tools_schema_basic.json --mode plan_execute --outdir outputs/B4_llm/with_tool_plan
```

#### 输出格式

| 输出文件 / 返回字段 | 格式 | 说明 |
|---|---|---|
| `ai_message.json` | `JSON` | 同基础功能 |
| `raw_model_output.json` | `JSON` | 包含 `phase` 字段：`planning` / `summarize` / `planning_fallback` |

### 5.4 进阶功能 3：`多模型切换与外部 API`

#### 功能说明

支持通过配置文件定义多个模型，包括本地模型和外部 API，通过命令行参数切换使用：
- 本地模型：Qwen3.5-4B 等
- 外部 API：DeepSeek 等

#### 实现路径

| 文件 / 函数 / 脚本 | 作用 |
|---|---|
| `_get_model_config_by_name()` | 根据名称获取模型配置 |
| `_load_model_bundle()` | 加载本地模型（带缓存） |
| `_openai_generate()` | 调用外部 API |
| `_resolve_env_vars()` | 解析配置文件中的环境变量 |

**流程**：

```text
命令行 --model_name 参数
        │
        ▼
获取模型配置（从 config.yaml 的 models 中选择）
        │
        ▼
判断 backend：transformers（本地）/ openai（API）
        │
        ├── transformers → _load_model_bundle()
        │
        └── openai → _openai_generate()
```

#### 输入格式与样例

| 字段 / 输入文件 / 配置项 | 类型 / 格式 | 是否必需 | 说明 |
|---|---|---|---|
| `--model_name` | `str` | 否 | 模型名称，默认使用配置文件中的 `model` |
| `DEEPSEEK_API_KEY` | `环境变量` | 是（使用 API 时） | DeepSeek API 密钥 |

#### 演示命令

```bash
# 使用本地模型（默认）
python code/b4_local_agent_llm.py --model_config configs/model.yaml --mode prompt_json --outdir outputs/B4_llm/local_model

# 使用指定本地模型
python code/b4_local_agent_llm.py --model_config configs/model.yaml --mode prompt_json --model_name qwen3.5-4b --outdir outputs/B4_llm/model_qwen

# 使用 DeepSeek API（需设置环境变量）
export DEEPSEEK_API_KEY="your-api-key"
python code/b4_local_agent_llm.py --model_config configs/model.yaml --mode prompt_json --model_name deepseek-chat --outdir outputs/B4_llm/deepseek_test
```

#### 输出格式

| 输出文件 / 返回字段 | 格式 | 说明 |
|---|---|---|
| `ai_message.json` | `JSON` | 同基础功能 |

---

## 6. 与团队系统的集成说明

### 6.1 调用方式

本模块通过 B1 模块调用，B1 作为 Agent 总控，负责循环调用 B4 和工具执行模块：

```text
B1 (Agent 总控)
    │
    ├── 调用 B4.generate_ai_message()
    │       └── 输入：消息列表 + 工具定义
    │       └── 输出：AIMessage（工具调用或最终回答）
    │
    ├── 如果是工具调用 → 调用 B3（工具执行）
    │       └── 输入：AIMessage
    │       └── 输出：ToolMessage
    │
    ├── 将 ToolMessage 追加到消息列表
    │
    └── 循环调用 B4，直到收到最终回答
```

### 6.2 接口约定

**B1 调用 B4 时传入**：
- `model_config`: 配置文件路径
- `messages`: 消息列表（`list[dict]`）
- `tools_schema`: 工具定义（`list[dict]`）
- `mode`: 运行模式
- `model_name`: 模型名称（可选）

**B4 返回给 B1**：
- `ai_message`: 标准 AIMessage（`dict`）
- `status`: 状态（`success` / `error`）
- `token_stats`: Token 使用统计（可选）

### 6.3 配置要求

B4 需要以下配置文件：
- `configs/model.yaml`: 模型配置（本地模型路径、API 密钥等）

---

## 7. 已知问题与后续改进

| 问题 | 当前原因 | 后续改进 |
|---|---|---|
| `transformers 快速路径不可用` | 缺少 flash-linear-attention 和 causal-conv1d 库 | 安装优化库提升推理速度 |
| `API 调用需要手动设置环境变量` | 安全考虑，不将密钥写入配置文件 | 提供 .env 文件支持 |
| `Plan-and-Execute 模式需要外部执行器` | 当前只生成计划，需要 B1 或其他模块执行 | 完善计划执行闭环 |
| `模型加载首次较慢` | 需要从磁盘读取权重 | 优化缓存机制，支持预热 |