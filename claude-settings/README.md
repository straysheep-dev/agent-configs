# Claude Settings

[**Documentation**](https://code.claude.com/docs/en/overview)

| Setting | Notes |
| --- | --- |
| `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | Having this setting at all in the config (even set to 0) breaks **remote control**. |
| `blockReadsOutsideWorkingDirectories` | Setting this to `true` will constantly ask you for approval due to the use of variables in shell commands. This highlights why auto-mode is dangerous outside of ephemeral / disposable VM's. |
