#!/bin/bash

set -e

echo "=========================================="
echo "          B4 模块功能演示脚本"
echo "=========================================="

cd "$(dirname "$0")"/..

echo ""
echo "[演示1] 接收初始messages，生成包含tool_calls的AIMessage"
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_no_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/no_tool_real

echo ""
echo "[演示2] 接收已包含ToolMessage的messages，生成最终回答的AIMessage"
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_with_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/with_tool_real

echo ""
echo "[演示3] 工具调用失败后的模型回答"
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_with_error_tool.json --tools_schema data/messages/tools_schema_basic.json --mode prompt_json --outdir outputs/error_tool_real

echo ""
echo "[演示4] Mock模式"
python code/b4_local_agent_llm.py --model_config configs/model.yaml --messages data/messages/messages_no_tool.json --tools_schema data/messages/tools_schema_basic.json --mode mock --outdir outputs/no_tool_mock

echo ""
echo "=========================================="
echo "          B4 模块功能演示完成！"
echo "=========================================="