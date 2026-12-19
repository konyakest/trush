# trush — Trump bash

> **TRUSH — the best shell. Tremendous errors. Believe me.**

`trush` 是一个用 Bash 写的“特朗普风格”shell 包装器。命令仍然由真正的 bash
执行，退出码、标准输出、`cd`、变量、函数和别名都会保留；当遇到经典的
bash 灾难时，它会在 stderr 上补一段特朗普式的吐槽。

## 演示

下面 `/etc/shadow` 和 `df` 的输出是为了展示而准备的模拟输出，实际内容取决
于你的机器。每个吐槽都对应真实的失败场景。

```console
$ ./trush
TRUSH 1.0.0 — the best shell. Tremendous errors. Believe me.
Type a command, or `exit` / Ctrl-D to leave.
trush> lss
bash: lss: command not found

Who is lss? Nobody knows lss. Very sad.
We have the best commands—tremendous commands—ls is a great command.
But lss? Never heard of it. Fake command. Believe me.

trush> ./deploy.sh
bash: ./deploy.sh: Permission denied

Permission denied? Total disaster. Very unfair.
The fake news shell says no. We have the best permissions,
tremendous permissions, but this one is very dishonest.
We’re going to chmod +x, and we’re going to win.

trush> cat /etc/shadow
cat: /etc/shadow: Permission denied

Nobody has ever seen permissions like this. Sad!
They don’t want you to see it. Very dishonest.
But we’re going to fix it, and it’s going to be beautiful.

trush> cd /nonexistent
bash: cd: /nonexistent: No such file or directory

No such directory. A disaster.
Nobody knows nonexistent. We have the best directories,
tremendous directories, but this one doesn’t exist.
We’re going to make this directory great again.

trush> echo "hello
bash: unexpected EOF while looking for matching `"'

Unclosed quote. Total disaster.
Very dishonest quote. Nobody closes quotes like this.
We will close it, folks, and we’ll win so much
you’ll get tired of winning.

trush> df -h
/dev/sda1  100%

Disk full. A disaster. The fake news media says storage.
We’re going to build a bigger disk—tremendous disk—
and make the files pay for it.
```

## 功能

- 真实执行命令，保留退出码；`stdout` 按原样透传，吐槽只写到 stderr。
- 覆盖六个经典场景：命令不存在、脚本无执行权限、文件无读权限、目录不存在、
  未闭合引号、磁盘已满。
- 额外处理：找不到可执行文件/文件、其他语法错误、`No space left on device`、
  其他非零退出码。
- 命令不存在时，会用编辑距离找一个最接近的常见命令来夸（`lss` → `ls`）。
- 成功但 stderr 有警告：警告照常显示，但不吐槽。被信号终止的命令（如被
  Ctrl-C 中断）也不吐槽。
- 交互式 REPL：readline 行编辑、自己的历史文件、状态保持、Ctrl-C 取消当前
  输入或中断前台命令、Ctrl-D/`exit` 退出并保存历史。
- 也支持 `trush -c '命令'`、`trush 命令 参数...` 和从 stdin 批量读入。
- 不需要 Python、Node 或额外依赖；只需要 Bash 5.0+ 和常规 coreutils。

## 安装

在仓库根目录执行：

```console
$ ./install.sh
Installed trush at /home/you/.local/bin/trush
```

`install.sh` 只是把可执行文件复制到 `${PREFIX:-~/.local}/bin`，不会改动你的
shell 配置。如果该目录不在 `PATH` 中，脚本会打印需要添加的行。

也可以手动安装：

```sh
install -m 0755 trush ~/.local/bin/trush
```

## 用法

```sh
# 交互模式（stdin 是终端且没有命令参数时自动进入）
trush

# 像 bash -c 一样执行一段命令；NAME 是 $0，其余参数是 $1...
trush -c 'df -h'
trush -c 'printf "%s\n" "$1"' NAME hello

# 把后续参数当作命令执行（参数会被安全地引用）
trush ./deploy.sh
trush cat /etc/shadow
trush df -h

# stdin 不是终端时，逐行作为命令执行（不显示提示符/横幅）
printf 'cd /tmp\npwd\n' | trush

trush --help
trush --version
```

`trush -c` 支持管道、重定向和多行命令字符串；这是执行复杂 bash 语法的推荐
方式。位置参数遵循 `bash -c` 的惯例：第一个额外参数成为 `$0`，其余成为
`$1`、`$2`……

退出码是最后执行的命令的退出码（空输入为 0）。命令不存在时退出码是 127，
无执行权限时是 126，语法错误时是 2，与 bash 一致。

### 环境变量

| 变量 | 作用 |
|---|---|
| `TRUSH_HISTORY` | 交互模式的历史文件，默认 `~/.trush_history`；设为 `/dev/null` 可禁用持久化 |
| `NO_COLOR` | 非空时禁用交互横幅的 ANSI 颜色 |
| `TMPDIR` | trush 的临时文件目录（启动时读取一次） |

## 支持的“灾难”

| 分类 | 触发条件 | 吐槽 |
|---|---|---|
| 命令不存在 | exit 127 / `command not found`（也识别内层 `bash -c`） | `Who is X? Nobody knows X. Very sad.` |
| 文件无执行权限 | `Permission denied` 且退出码为 126 | `Permission denied? Total disaster. Very unfair.` |
| 文件无读权限 | 其他 `Permission denied` | `Nobody has ever seen permissions like this. Sad!` |
| 目录不存在 | `cd: ...: No such file or directory` | `No such directory. A disaster.` |
| 文件/可执行文件不存在 | 其他 `No such file or directory` | `No such file. A disaster.` |
| 未闭合引号 | `unexpected EOF while looking for matching`，匹配字符是引号 | `Unclosed quote. Total disaster.` |
| 其他语法错误 | 其他 `syntax error` | `Syntax error. Total disaster.` |
| 磁盘满 | stderr 出现 `No space left on device`，或 `df` 输出中出现 `100%` | `Disk full. A disaster. The fake news media says storage.` |
| 其他失败 | 其他非零退出码 | `Exit code N. Total disaster. Very unfair.` |

`df` 只有在命令行看起来是以 `df` 开头（可带 `sudo`、`command`、`env` 或环境
变量赋值前缀）时才会额外捕获 stdout，用来检测 `100%` 的挂载点。其他命令的
stdout 不会被捕获。

## 交互模式细节

- 历史默认写入 `~/.trush_history`，下次启动时由上下方向键调用。历史中不会
  混入 trush 自己的内部命令。
- 每条输入都是单独的一行；这正是 `echo "hello` 会立刻换来吐槽、而不是
  出现 `>` 续行提示的原因。需要完整的多行 bash 代码时请用
  `trush -c $'...\n...'`。
- 不加载 `~/.bashrc` / `~/.profile`。`trush` 是一个干净的 shell 包装器；
  需要自定义时可以在其中手动 `source` 文件。
- 不提供完整的作业控制：`fg`/`bg` 不可用，`&` 行会按原样透传且不参与吐槽
  （这样后台任务后续写 stderr 时才不会被吞掉）。
- `exit` 或 Ctrl-D 会打印一句告别语；交互模式的历史会在退出时保存。

## 设计说明与限制

- **诊断语言**：为了让错误行和吐槽规则稳定，trush 把消息 locale 强制为
  `C`（英文）。如果你设置了 `LC_ALL`，它会把该值应用到其他 locale 类别
  （时间、数字、排序等），因此 `date` 等命令的本地化格式仍会保留。
- **stderr 回放**：为了在回放前统一格式，命令的 stderr 会先写入临时文件，
  命令结束后再显示并吐槽。stdout 通常实时输出，但 stderr 是命令结束时才
  出现的；对长时间运行且持续往 stderr 写进度/提示的工具（例如构建日志、
  `read -p` 的提示符），体验会不如原生 bash。
- **后台任务**：含未转义后台 `&` 的行不加捕获、不做吐槽；显式重定向
  stderr 的命令也可能绕过分类。
- **退出内建命令**：如果在同一行命令中调用 `exit`（例如 `lss; exit 3`），
  shell 会立即退出，该行此前的 stderr 可能来不及回放。
- 不是登录 shell，也不打算替代 bash 的完整作业控制、补全和启动文件机制。
  它最适合作为一个会吐槽的交互式命令包装器。

## 测试

```console
$ ./tests/run.sh
ok 1 - command not found is roasted
...
16 tests, 0 failed
```

测试是纯 Bash 写的，不依赖 bats。覆盖命令不存在、脚本执行权限、文件读权限、
缺少目录、未闭合引号、`df` 100%、成功命令、stderr 警告、通用失败、退出码、
argv 引用、`-c` 位置参数、批量模式的状态和 `$?`、带引号的 `&` 以及缺失文件。

## 环境要求

- GNU Bash 5.0+（在 Bash 5.1.16 / Linux 上开发与测试）
- `mktemp`、`cat`、`rm`、`stty`（交互模式用于恢复终端设置）和常见的
  coreutils；错误文案的匹配依赖英文诊断
