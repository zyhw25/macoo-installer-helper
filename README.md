# Macoo 安装助手

Macoo 安装助手是一个轻量级 macOS 工具，用来帮助普通用户处理“App 已损坏、打不开、无法验证开发者”等安装启动问题。

## 功能

- 拖入打不开的 `.app`，自动移除隔离属性并尝试打开。
- 提供独立的“任何来源”开关区域，用于当前 macOS Gatekeeper 设置流程。
- 支持中文和英文，按系统语言自动显示。
- 不要求安装到 `/Applications`，可以直接双击运行。

## 兼容性

- 最低系统版本：macOS 11.0
- 处理器架构：Universal 2，支持 Intel (`x86_64`) 和 Apple Silicon (`arm64`)

## 构建

```bash
scripts/build_app.sh
```

构建完成后，应用会输出到：

```text
dist/Macoo安装助手.app
```

## 验证

```bash
swift run MacooInstallerHelperCoreTestRunner
lipo -archs "dist/Macoo安装助手.app/Contents/MacOS/MacooInstallerHelper"
codesign --verify --deep --strict --verbose=2 "dist/Macoo安装助手.app"
```
